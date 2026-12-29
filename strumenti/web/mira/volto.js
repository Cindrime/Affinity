// Local coordinates of the assembled head. The untouched neutral pose is a smile.
// All channels are sampled from the media clock, including on seeks and rate changes.
const rig=`
varying vec3 vRest;
varying vec3 vMoved;
uniform vec4 lips; // aperture (mm), rounding, lateral spread, labiodental
uniform vec4 eyes; // blink, brow, cheek, asymmetry
uniform vec3 turn;
vec3 miraPose(vec3 src){
  vec3 p=src*1000.;
  float x=p.x-37.1, y=p.y, z=p.z;
  float ax=abs(x);
  if(z>60. && ax<39.){
    float facing=smoothstep(64.,78.,z);
    if(y<397.){
      float a=lips.x-5.45, roundness=lips.y;
      float region=facing*smoothstep(349.,367.,y)*(1.-smoothstep(384.,393.,y));
      float shape=1.-smoothstep(0.,18.,ax);
      float low=375.38+.027*x*x;
      float high=380.83+.003*x*x;
      float fraction=clamp((y-low)/max(.6,high-low),0.,1.);
      float close=max(0.,-a)/5.45;
      float drop=max(0.,a);
      float lower=1.-smoothstep(low-.2,low+1.93,y);
      float outside=1.-smoothstep(14.,29.,ax);
      float corner=smoothstep(3.,16.,ax)*(1.-smoothstep(15.,26.,ax));
      float purse=roundness*(1.-smoothstep(11.,31.,ax));
      float compress=clamp(1.-x*x/230.,0.,1.);
      p.y+=region*(close*(4.17-5.45*fraction)*compress
          +drop*(.105*shape-(.86*shape+.14*outside)*lower)
          +corner*(eyes.z*1.35-roundness*2.35-.9*close-.10*drop+eyes.w*sign(x))
          +lips.w*compress*(1.9*lower-.25));
      p.x+=region*x*(-.40*purse+.117*lips.z*outside);
      p.z+=region*(3.25*purse-1.6*close*compress*(1.-abs(2.*fraction-1.))
           -2.05*lips.w*lower*shape-.10*drop*lower*outside);
      float jaw=smoothstep(335.,356.,y)*(1.-smoothstep(356.,373.,y))*(1.-smoothstep(12.,37.,ax))*smoothstep(42.,75.,z);
      p.y+=jaw*(1.55*close-.48*drop);
      p.z-=jaw*.16*drop;
    }
    if(y>389. && y<446.){
      float ex=ax-19.0;
      float mask=(1.-smoothstep(10.,15.5,abs(ex)))*smoothstep(62.,74.,z);
      float hi=418.5-.038*ex*ex+.17*ex;
      float lo=405.25+.032*ex*ex+.10*ex;
      float mid=408.5+.019*ex*ex+.13*ex;
      float edge=smoothstep(lo-10.,lo,y)*(1.-smoothstep(hi,hi+6.,y));
      float blink=eyes.x*mask*edge;
      p.y+=blink*(mid-y)*.995;
      p.z+=blink*(1.-.04*(y-mid));
      float brow=(1.-smoothstep(2.,11.,abs(y-425.)))*(1.-smoothstep(8.,16.,abs(ex)));
      p.y+=brow*facing*(eyes.y+sign(x)*eyes.w*.9);
      float cheek=(1.-smoothstep(1.,11.,abs(y-404.)))*mask*eyes.z;
      p.y+=cheek*1.25;p.z+=cheek*.7;
    }
  }
  float neck=smoothstep(339.,395.,y);
  vRest=src*1000.; vMoved=p;
  vec3 pivot=vec3(37.,352.,20.);
  p-=pivot;
  vec3 angles=turn*neck;
  vec3 c=cos(angles),s=sin(angles);
  p.yz=mat2(c.x,s.x,-s.x,c.x)*p.yz;
  p.xz=mat2(c.y,-s.y,s.y,c.y)*p.xz;
  p.xy=mat2(c.z,s.z,-s.z,c.z)*p.xy;
  return (p+pivot)*.001;
}`;
const shade=`
varying vec3 vRest;
varying vec3 vMoved;
uniform vec4 eyes;
uniform vec4 lips;
vec3 miraTint(vec3 rgb) {
  float x=abs(vRest.x-37.1);
  float z=vRest.z;
  if(x<15. && z>76. && vRest.y<382. && vRest.y>374.) {
    float y=vRest.y;
    float dentalCurve=378.32+.009*x*x+.105*max(0.,lips.x-5.45)*(1.-smoothstep(0.,18.,x));
    dentalCurve+=smoothstep(3.,16.,x)*(eyes.z*1.35-lips.y*2.35-.1*max(0.,lips.x-5.45)+eyes.w*sign(vRest.x-37.1));
    float occlusion=1.-smoothstep(dentalCurve-.23,dentalCurve+.16,vMoved.y);
    float interior=smoothstep(375.0+.026*x*x,375.7+.026*x*x,y)*(1.-smoothstep(11.,14.,x));
    float pigment=interior*occlusion*smoothstep(4.,6.,lips.x);
    vec3 gum=mix(vec3(.25,.041,.048),vec3(.055,.007,.012),smoothstep(375.35,377.0,y));
    rgb=mix(rgb,gum,pigment*.998);
  }
  if(eyes.x>.62 && x<34. && z>64. && vRest.y>395. && vRest.y<429.){
    float ex=x-19.;
    float mid=408.5+.019*ex*ex+.13*ex;
    float y=vMoved.y-mid;
    float brush=(1.-smoothstep(.15,.83,abs(y-.15)))*(1.-smoothstep(9.,13.,abs(ex)));
    rgb=mix(rgb,vec3(.033,.009,.017),brush*smoothstep(.62,.95,eyes.x));
  }
  return rgb;
}
`;
export function createMira(scene){
  const values={lips:{value:new Float32Array(4)},eyes:{value:new Float32Array(4)},turn:{value:new Float32Array(3)}};
  let found=false;
  scene.traverse(m=>{
    if(!m.isMesh || !/^Testa/.test(m.material.name))return;
    found=true;
    m.material.onBeforeCompile=shader=>{
      Object.assign(shader.uniforms,values);
      shader.fragmentShader=shade+'\n'+shader.fragmentShader.replace('#include <opaque_fragment>', 'outgoingLight=miraTint(outgoingLight);\n#include <opaque_fragment>');
      shader.vertexShader=rig+'\n'+shader.vertexShader.replace('#include <begin_vertex>', 'vec3 transformed=miraPose(position);');
    };
    m.material.customProgramCacheKey=()=> 'mira-speech-1';
  });
  if(!found)throw Error('Head missing');
  const channels=Object.values(values);
  return (sync,t)=>{
    let f=Math.max(0,Math.min(sync.frames.length-1,t*sync.fps)),i=Math.floor(f),p=f-i;
    const a=sync.frames[i],b=sync.frames[i+1]||a;
    let j=0;
    for(const {value} of channels)for(let k=0;k<value.length;k++,j++)value[k]=a[j]+(b[j]-a[j])*p;
  };
}
