// Visore locale. Nessun URL, loop di animazione o GLB esterno al bundle Flutter.
import * as T from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {RoomEnvironment} from 'three/addons/environments/RoomEnvironment.js';

const canvas=document.querySelector('canvas');
let renderer,controls,scene,camera,mesh,environment,observer,frame,neutral;
let closed=false,paused=false,pending=false,firstFrame=true;
const host=window.Visore3D;
function emit(event){
  if(closed)return;
  if(host)host.postMessage(event);
  else if(window.parent!==window)window.parent.postMessage(event,'*');
}
function release(root){
  const textures=new Set();
  root?.traverse(node=>{
    if(!node.isMesh)return;
    node.geometry.dispose();
    for(const material of [node.material].flat()){
      for(const value of Object.values(material))if(value?.isTexture)textures.add(value);
      material.dispose();
    }
  });
  for(const t of textures){t.dispose();t.source?.data?.close?.()}
}
function dispose(){
  if(closed)return;
  closed=true;
  cancelAnimationFrame(frame);
  window.removeEventListener('message',onMessage);
  observer?.disconnect();
  controls?.dispose();
  release(mesh);
  neutral?.dispose();
  environment?.dispose();
  renderer?.dispose();
  renderer?.forceContextLoss();
}
function fail(){emit('error');dispose()}
function draw(){
  if(frame||!mesh||paused||closed||document.hidden)return;
  frame=requestAnimationFrame(()=>{
    frame=0;
    if(closed||paused||document.hidden)return;
    try{
      renderer.render(scene,camera);
      if(firstFrame){firstFrame=false;emit('loaded')}
    }catch{fail()}
  });
}
function size(){
  if(closed)return;
  const w=Math.max(canvas.clientWidth,1),h=Math.max(canvas.clientHeight,1);
  renderer.setPixelRatio(Math.min(2,window.devicePixelRatio||1,1152/Math.max(w,h)));
  renderer.setSize(w,h,false);
  const a=1.13/Math.min(w,h);
  Object.assign(camera,{top:h*a,bottom:-h*a,left:-w*a,right:w*a});
  camera.updateProjectionMatrix();draw();
}
function setup(){
  scene=new T.Scene();
  renderer=new T.WebGLRenderer({canvas,alpha:true,antialias:true,powerPreference:'low-power'});
  renderer.toneMapping=T.ACESFilmicToneMapping;
  renderer.toneMappingExposure=1.12;
  camera=new T.OrthographicCamera(-1,1,1,-1,.1,12);
  camera.position.set(0,0,4);
  controls=new OrbitControls(camera,canvas);
  controls.enablePan=false;
  controls.minZoom=.65;controls.maxZoom=3;
  controls.rotateSpeed=.75;
  controls.addEventListener('change',draw);
  const room=new RoomEnvironment(),gen=new T.PMREMGenerator(renderer);
  environment=gen.fromScene(room,.05,.1,100,{size:128});
  scene.environment=environment.texture;
  room.dispose();gen.dispose();
  const key=new T.DirectionalLight(0xffecd4,1.3);
  key.position.set(3,5,4);
  const rim=new T.DirectionalLight(0xa6caff,1.5);
  rim.position.set(-2,1,-3);
  scene.add(key,rim,new T.HemisphereLight(0xfff7f0,0x645894,.75));
  neutral=new T.MeshStandardMaterial({color:0x93889c,envMapIntensity:.30,roughness:.85,side:T.DoubleSide});
  canvas.addEventListener('webglcontextlost',fail);
  observer=new ResizeObserver(size);observer.observe(canvas);
  document.addEventListener('visibilitychange',draw);
  size();
}
async function load(data){
  if(pending||closed||typeof data!=='string')return;
  pending=true;
  try{
    if(data.length>5000000)throw Error();
    const chars=atob(data),bytes=new Uint8Array(chars.length);
    for(let i=0;i<chars.length;i++)bytes[i]=chars.charCodeAt(i);
    const v=new DataView(bytes.buffer);
    if(v.getUint32(0,true)!==0x46546c67||v.getUint32(8,true)!==bytes.length)throw Error();
    const gltf=JSON.parse(new TextDecoder().decode(bytes.subarray(20,20+v.getUint32(12,true))));
    if([...gltf.buffers,...(gltf.images||[])].some(item=>'uri' in item))throw Error();
    setup();
    const result=await new GLTFLoader().parseAsync(bytes.buffer,'');
    if(closed){release(result.scene);return}
    const model=result.scene;
    const box=new T.Box3().setFromObject(model,true);
    const center=box.getCenter(new T.Vector3());
    // Raggio sui vertici effettivi per non rimpicciolire i soggetti arrotondati.
    let radius=0;
    const point=new T.Vector3();
    model.traverse(node=>{
      if(!node.isMesh)return;
      const pos=node.geometry.getAttribute('position');
      for(let i=0;i<pos.count;i++){
        point.fromBufferAttribute(pos,i).applyMatrix4(node.matrixWorld);
        radius=Math.max(radius,point.distanceTo(center));
      }
    });
    if(!Number.isFinite(radius)||radius<.00001){release(model);throw Error()}
    model.position.sub(center);
    mesh=new T.Group();mesh.add(model);mesh.scale.setScalar(1/radius);
    scene.add(mesh);draw();
  }catch{fail()}
}
function command(cmd){
  if(closed)return;
  if(cmd==='pause'){paused=true;return}
  if(cmd==='resume'){paused=false;draw();return}
  if(!mesh)return;
  switch(cmd){
    case 'reset':controls.reset();break;
    case 'clay':scene.overrideMaterial=neutral;break;
    case 'color':scene.overrideMaterial=null;break;
    case 'front':camera.position.set(0,0,4);break;
    case 'back':camera.position.set(0,0,-4);break;
    case 'top':camera.position.set(0,4,.001);break;
    case 'left':case 'right':
      camera.position.applyAxisAngle(new T.Vector3(0,1,0),Math.PI/4*(cmd==='left'?-1:1));break;
    case 'zoomIn':case 'zoomOut':
      camera.zoom=T.MathUtils.clamp(camera.zoom*(cmd==='zoomIn'?1.25:.8),controls.minZoom,controls.maxZoom);
      camera.updateProjectionMatrix();break;
    default:return;
  }
  controls.update();draw();
}
function onMessage(event){
  if(host||event.source!==window.parent||typeof event.data!=='string')return;
  const s=event.data;
  if(s==='dispose')dispose();
  else if(s.startsWith('load:'))load(s.slice(5));
  else if(s.startsWith('command:'))command(s.slice(8));
}
window.addEventListener('message',onMessage);
window.allusive3d={load,command,dispose};
emit('ready');
