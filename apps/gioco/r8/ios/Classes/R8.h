#pragma once
#ifdef __cplusplus
extern "C" {
#endif
void* r8_new(const char* dir,int mode);
void r8_free(void* model);
int r8_pair(void* model,const int* a,int na,const int* b,int nb,float* u,float* v,int n);
int r8_vector(void* model,const int* ids,int count,float* out,int n);
float r8_head(void* model,const char* lang,const float* a,const float* b,int n,int index);
float r8_score(void* model,const char* lang,const int* s,int ns,const int* w,int nw,int i);
#ifdef __cplusplus
}
#endif
