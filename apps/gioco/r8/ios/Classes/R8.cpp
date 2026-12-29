// R8: esecuzione locale delle due torri e dei due encoder con pesi mappati.
#include <algorithm>
#if defined(__aarch64__)
#include <arm_neon.h>
#elif defined(__F16C__)
#include <immintrin.h>
#endif
#include <cmath>
#include <cstring>
#include <fcntl.h>
#include <map>
#include <stdexcept>
#include <string>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#include <vector>
#ifdef __APPLE__
#include <Accelerate/Accelerate.h>
using Half=__fp16;
#else
using Half=_Float16;
extern "C" void scipy_cblas_sgemm64_(int,int,int,long,long,long,float,const float*,long,const float*,long,float,float*,long);
#define cblas_sgemm scipy_cblas_sgemm64_
constexpr int CblasRowMajor=101,CblasNoTrans=111,CblasTrans=112;
#endif
using namespace std;
using V=vector<float>;
using S=string;
static void requireR8(bool b){ if(!b) throw runtime_error("R8"); }
struct Tensor {
 int n,m,k;
 const char *data;
 V read(int i=-1) const {
  requireR8(i>=-1 && i<n);
  int off=i<0?0:i*m;
  V v(i<0?n*m:m);
  if(k==4) memcpy(v.data(),data+4*off,v.size()*4);
  else if(k==2) {
   const Half* h=(const Half*)data+off;
   for(size_t z=0;z<v.size();z++) v[z]=h[z];
  } else {
   const float* scale=(const float*)data;
   const signed char* q=(const signed char*)(data+4*n)+off;
   for(size_t j=0;j<v.size();j+=m){
    float a=scale[(off+j)/m];
    for(int r=0;r<m;r++)v[j+r]=a*q[j+r];
   }
  }
  return v;
 }
};
struct Weights {
 // One serial inference queue per plugin. Reuse the largest conversion buffer.
 mutable V scratch;
 map<S,Tensor> t;
 vector<pair<void*,size_t>> maps;
 void load(const S& path){
  int fd=open(path.c_str(),O_RDONLY);
  requireR8(fd>=0);
  struct stat st{};
  if(fstat(fd,&st)||st.st_size<=0){ close(fd);requireR8(false); }
  auto p=(char*)mmap(nullptr,st.st_size,PROT_READ,MAP_PRIVATE,fd,0);
  close(fd);requireR8(p!=MAP_FAILED);
  maps.emplace_back(p,st.st_size);
  size_t rem=st.st_size;
  while(rem){
   requireR8(rem>=112 && p[95]==0);
   int a[4];memcpy(a,p+96,16);
   int n=a[0],m=a[1],k=a[2];
   requireR8(n>0 && n<=300000 && m>0 && m<=8192 && (k==1||k==2||k==4));
   size_t size=(size_t)n*m*k+(k==1?4*n:0);
   requireR8(size==(size_t)a[3] && size<2000000000);
   size_t step=112+((size+15)&~size_t(15));requireR8(step<=rem);
   t[S(p)]={n,m,k,p+112};
   rem-=step;p+=step;
  }
 }
 ~Weights(){for(auto a:maps)munmap(a.first,a.second);}
 V lin(const S& key,const V& x,bool bias=false) const {
  auto w=t.at(key+".weight");
  requireR8(x.size()%w.m==0);
  int batch=x.size()/w.m;
  V y(batch*w.n);
  const float *weights=nullptr;
  if(w.k==4) weights=reinterpret_cast<const float*>(w.data);
  else if(w.k==2){
   const size_t count=size_t(w.n)*w.m;
   if(scratch.size()<count)scratch.resize(count);
   size_t j=0;
#if defined(__aarch64__)
   auto src=reinterpret_cast<const float16_t*>(w.data);
   for(;j+8<=count;j+=8){
    auto h=vld1q_f16(src+j);
    vst1q_f32(scratch.data()+j,vcvt_f32_f16(vget_low_f16(h)));
    vst1q_f32(scratch.data()+j+4,vcvt_f32_f16(vget_high_f16(h)));
   }
#elif defined(__F16C__)
   for(;j+8<=count;j+=8){
    auto h=_mm_loadu_si128(reinterpret_cast<const __m128i*>(w.data+2*j));
    _mm256_storeu_ps(scratch.data()+j,_mm256_cvtph_ps(h));
   }
#endif
   for(;j<count;j++)scratch[j]=reinterpret_cast<const Half*>(w.data)[j];
   weights=scratch.data();
  }else{
   // Una scala per riga. Riutilizza lo spazio tra strati, senza azzerarlo a ogni parola.
   const size_t count=size_t(w.n)*w.m;
   if(scratch.size()<count)scratch.resize(count);
   const auto scale=reinterpret_cast<const float*>(w.data);
   const auto q=reinterpret_cast<const signed char*>(w.data+4*w.n);
   for(int i=0;i<w.n;i++){
    float a=scale[i];
    const int base=i*w.m;
    for(int j=0;j<w.m;j++)scratch[base+j]=a*q[base+j];
   }
   weights=scratch.data();
  }
  cblas_sgemm(CblasRowMajor,CblasNoTrans,CblasTrans,batch,w.n,w.m,1,x.data(),w.m,weights,w.m,0,y.data(),w.n);
  if(bias){
   auto b=t.at(key+".bias").read();requireR8(b.size()==size_t(w.n));
   for(size_t i=0;i<y.size();i++)y[i]+=b[i%w.n];
  }
  return y;
 }
 V norm(S key,V x,bool rms=false,bool bias=false) const {
  auto w=t.at(key+".weight").read();
  auto b=bias?t.at(key+".bias").read():V(w.size());
  size_t n=w.size();requireR8(x.size()%n==0 && b.size()==n);
  for(size_t i=0;i<x.size();i+=n){
   float mean=0,s=0;
   if(!rms){for(size_t j=0;j<n;j++)mean+=x[i+j];mean/=n;}
   for(size_t j=0;j<n;j++){float z=x[i+j]-mean;s+=z*z;}
   float r=1/sqrtf(s/n+(rms?1e-6f:1e-5f));
   for(size_t j=0;j<n;j++)x[i+j]=(x[i+j]-mean)*r*w[j]+b[j];
  }
  return x;
 }
};
static void add(V& x,const V& y){requireR8(x.size()==y.size());for(size_t i=0;i<x.size();i++)x[i]+=y[i];}
static void gelu(V& x){for(auto& v:x)v*=.5f*(1+erff(v*.70710678118655f));}
static float dot(const float* a,const float* b,int n){float s=0;for(int i=0;i<n;i++)s+=a[i]*b[i];return s;}
static V unit(V x,float k=1){
 float f=k/max(1e-12f,sqrtf(dot(x.data(),x.data(),x.size())));
 for(auto& v:x)v*=f;
 return x;
}
static void softmax(V& x){
 float m=*max_element(x.begin(),x.end()),s=0;
 for(auto& v:x)s+=v=expf(v-m);
 for(auto& v:x)v/=s;
}
static void rope(V& x,int T,int h,int d,float base,int split){
 requireR8(x.size()==size_t(T*h*d));
 for(int j=0;j<d/2;j++){
  float inv=1/powf(base,float(2*j)/d);
  for(int i=0;i<T;i++){
   int pos=i<split?i:i-split;
   float c=cosf(pos*inv),s=sinf(pos*inv);
   for(int a=0;a<h;a++){
    int k=(i*h+a)*d+j;float u=x[k],v=x[k+d/2];
    x[k]=u*c-v*s;x[k+d/2]=v*c+u*s;
   }
  }
 }
}
struct Model:Weights {
 bool big;
 int dim;
 S last;
 V sol;
 Model(const S& base,bool qwen,bool quant=false):big(qwen),dim(qwen?1024:384){
  load(base+(big?"/d.r8":"/e.r8"));
  if(quant && big)load(base+"/q.r8");
 }
 // Share weight reads only. Positions and attention restart at the split.
 V encode(const int* ids,int T,int split=0,V* second=nullptr){
  requireR8(split>=0 && split<=32 && T>split && T-split<=32 && (!split || second));
  V x;
  auto emb=t.at(big?"embed_tokens.weight":"embeddings.tok_embeddings.weight");
  requireR8(emb.m==dim);
  for(int i=0;i<T;i++){
   requireR8(ids[i]>=0);
   V v=emb.read(ids[i]);x.insert(x.end(),v.begin(),v.end());
  }
  if(!big)x=norm("embeddings.norm",x);
  int H=big?16:6,K=big?8:6,d=big?128:64;
  for(int l=0;l<(big?28:13);l++){
   S a="layers."+to_string(l)+".";
   V q,k,v;
   if(big){
    auto y=norm(a+"input_layernorm",x,true);
    S p=a+"self_attn.";
    q=norm(p+"q_norm",lin(p+"q_proj",y),true);
    k=norm(p+"k_norm",lin(p+"k_proj",y),true);
    v=lin(p+"v_proj",y);
   }else{
    auto y=lin(a+"attn.Wqkv",l?norm(a+"attn_norm",x):x);
    requireR8(y.size()==size_t(3*T*dim));
    for(int i=0;i<T;i++){
     auto u=y.begin()+3*i*dim;
     q.insert(q.end(),u,u+dim);k.insert(k.end(),u+dim,u+2*dim);v.insert(v.end(),u+2*dim,u+3*dim);
    }
   }
   requireR8(k.size()==v.size());
   rope(q,T,H,d,big?1e6f:160000.f,split);rope(k,T,K,d,big?1e6f:160000.f,split);
   V z(T*H*d);
   for(int i=0;i<T;i++)for(int h=0;h<H;h++){
    int j=(i*H+h)*d,kh=h*K/H;
    int start=i<split?0:split;
    int end=big?i+1:(i<split?split:T);
    V weights(end-start);
    for(int b=0;b<int(weights.size());b++)
     weights[b]=dot(&q[j],&k[((start+b)*K+kh)*d],d)/sqrtf(d);
    softmax(weights);
    for(int b=0;b<int(weights.size());b++)for(int r=0;r<d;r++)z[j+r]+=weights[b]*v[((start+b)*K+kh)*d+r];
   }
   add(x,lin(a+(big?"self_attn.o_proj":"attn.Wo"),z));
   if(big){
    auto y=norm(a+"post_attention_layernorm",x,true);
    auto gate=lin(a+"mlp.gate_proj",y),up=lin(a+"mlp.up_proj",y);
    requireR8(gate.size()==up.size());
    for(size_t i=0;i<up.size();i++)up[i]*=gate[i]/(1+expf(-gate[i]));
    add(x,lin(a+"mlp.down_proj",up));
   }else{
    auto y=lin(a+"mlp.Wi",norm(a+"mlp_norm",x));
    V g(T*1152);requireR8(y.size()==2*g.size());
    for(int i=0;i<T;i++)copy_n(y.begin()+2304*i,1152,g.begin()+1152*i);
    gelu(g);
    for(size_t i=0;i<g.size();i++)g[i]*=y[2304*(i/1152)+1152+i%1152];
    add(x,lin(a+"mlp.Wo",g));
   }
  }
  x=norm(big?"norm":"final_norm",x,big);
  if(split){
   *second=pool(V(x.begin()+split*dim,x.end()),T-split);
   x.resize(split*dim);
   T=split;
  }
  return pool(x,T);
 }
 V pool(const V& x,int T){
  requireR8(x.size()==size_t(T*dim));
  V pooled(dim);
  if(big)copy_n(x.end()-dim,dim,pooled.begin());
  else for(size_t i=0;i<x.size();i++) pooled[i%dim]+=x[i]/T;
  auto mu=t.at("mu").read();pooled=unit(pooled);requireR8(mu.size()==pooled.size());
  for(int i=0;i<dim;i++)pooled[i]-=mu[i];
  auto w=t.at("rot");requireR8(w.m==dim);
  auto mat=w.read();V r(w.n);
  for(int j=0;j<w.n;j++)r[j]=dot(mat.data()+dim*j,pooled.data(),dim);
  return unit(r,sqrtf(w.n));
 }
 V tower(S a,const V& x){
  auto z=lin(a+"i",x,true);
  for(int j=0;j<2;j++){
   auto b=a+"b."+to_string(j)+".";
   auto y=lin(b+"1",norm(b+"0",z,false,true),true);
   gelu(y);add(z,lin(b+"4",y,true));
  }
  return lin(a+"o.1",norm(a+"o.0",z,false,true),true);
 }
 float score(const S& l,const int* s,int ns,const int* w,int nw,int index){
  requireR8(ns>=1 && ns<=32);
  S key((const char*)s,ns*4);
  if(last!=key){sol=encode(s,ns);last=key;}
  V guess=encode(w,nw);
  return head(l,sol,guess,index);
 }
 float head(const S& l,const V& sol,const V& guess,int index){
  requireR8(sol.size()==size_t(big?768:384) && sol.size()==guess.size());
  auto u=unit(tower("head.s.",sol));
  auto v=tower("head.p.",guess);
  auto lib=t.at("head.lib."+l+".weight");
  if(index>=0 && index<lib.n)add(v,lin("head.su",lib.read(index)));
  v=unit(v);
  auto a=lin("head.a",u,true),b=lin("head.c",v,true);
  requireR8(a.size()==1024 && b.size()==1024 && u.size()==1024 && v.size()==1024);
  V y(64);
  for(int i=0;i<64;i++)y[i]=16*dot(&a[i*16],&b[i*16],16);
  requireR8(sol.size()==guess.size());
  y.push_back(4*dot(unit(sol).data(),unit(guess).data(),sol.size()));
  y.push_back(4*dot(u.data(),v.data(),1024));
  for(auto f:{lin("head.fw",v,true),lin("head.fs",u,true)})y.insert(y.end(),f.begin(),f.end());
  y=norm("head.m.0",y,false,true);
  for(auto n:{"head.m.1","head.m.3"}){y=lin(n,y,true);gelu(y);}
  y=lin("head.m.5",y,true);softmax(y);
  requireR8(y.size()==21);
  float out=0;
  for(int j=0;j<int(y.size());j++)out+=y[j]*(j*5);
  return out;
 }
};
extern "C" void* r8_new(const char* dir,int mode){
 try{return new Model(dir,mode!=0,mode==2);}catch(...){return nullptr;}
}
extern "C" void r8_free(void* model){delete static_cast<Model*>(model);}
extern "C" float r8_score(void* model,const char* lang,const int* s,int ns,const int* w,int nw,int i){
 try{requireR8(model && lang && s && w);return static_cast<Model*>(model)->score(lang,s,ns,w,nw,i);}
 catch(...){return -1;}
}
extern "C" int r8_vector(void* model,const int* ids,int count,float* out,int n){
 try {
  requireR8(model && ids && out);
  auto v=static_cast<Model*>(model)->encode(ids,count);
  requireR8(v.size()==size_t(n));
  copy(v.begin(),v.end(),out);
  return n;
 }catch(...){return -1;}
}
extern "C" float r8_head(void* model,const char* lang,const float* a,const float* b,int n,int index){
 try{
  requireR8(model && lang && a && b && (n==384||n==768));
  return static_cast<Model*>(model)->head(lang,V(a,a+n),V(b,b+n),index);
 }catch(...){return -1;}
}
extern "C" int r8_pair(void* model,const int* a,int na,const int* b,int nb,float* u,float* v,int n){
 try{
  requireR8(model && a && b && u && v && na>0 && na<=32 && nb>0 && nb<=32);
  int ids[64];
  copy_n(a,na,ids);copy_n(b,nb,ids+na);
  V right;
  auto left=static_cast<Model*>(model)->encode(ids,na+nb,na,&right);
  requireR8(left.size()==size_t(n) && right.size()==size_t(n));
  copy_n(left.data(),n,u);copy_n(right.data(),n,v);
  return n;
 }catch(...){return -1;}
}
