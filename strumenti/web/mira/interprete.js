// Bundle locale solo per la TV. Il telefono non scarica Three né il modello.
import * as T from 'three';
import {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js';
import {MeshoptDecoder} from 'three/examples/jsm/libs/meshopt_decoder.module.js';
import {createMira} from './volto.js';

async function inScena(){
  const el=document.querySelector('#mira-palco');
  const media=matchMedia('(prefers-reduced-motion: reduce)');
  if(!el||media.matches||navigator.connection?.saveData)return;
  const canvas=document.createElement('canvas');
  const gl=canvas.getContext('webgl2',{alpha:true,antialias:true,powerPreference:'low-power'});
  if(!gl)return;
  const r=new T.WebGLRenderer({canvas,context:gl,alpha:true,antialias:true});
  const scena=new T.Scene();
  const camera=new T.OrthographicCamera(-.148,.148,.185,-.185,.01,8);
  const luce=new T.HemisphereLight(0xfffaff,0xe3dcfc,2.25),principale=new T.DirectionalLight(0xffead1,1.73),bordo=new T.DirectionalLight(0x9de1ff,2.1);
  principale.position.set(-2,4,3);
  bordo.position.set(1,1,-1.7);
  scena.add(luce,principale,bordo);
  const modello=(await new GLTFLoader().setMeshoptDecoder(MeshoptDecoder).loadAsync('/party/palco/mira.glb')).scene;
  modello.scale.setScalar(1/1.90385962);
  scena.add(modello);
  const posa=createMira(modello);
  let frame=0, ultimo=-1000, grande, perso=false, prossimo=0;
  let ultimoStato=null;
  const riposo=[5.45,0,0,0,0,0,0,0,0,0,0];
  const sync={frames:[riposo.slice()],fps:1};
  function aggiorna(t){
    frame=0;
    if(document.hidden||media.matches||perso||el.hidden||!document.body.contains(el))return;
    const stato=window.regiaParty.movimento();
    const parla=stato.t>=0 && window.gestiMira[stato.clip];
    const ampio=el.dataset.piano==='scena';
    if(ampio!==grande){
      grande=ampio;
      const w=grande?Math.min(592,Math.ceil(innerWidth*.48)):160;
      r.setSize(w,w*1.25,false);
      camera.zoom=grande?1.12:2.18;
      camera.updateProjectionMatrix();
    }
    const inMoto=parla||t<prossimo;
    if(t-ultimo<(inMoto?37:80) && ultimoStato===stato.clip){frame=requestAnimationFrame(aggiorna);return}
    ultimo=t;ultimoStato=stato.clip;
    const f=sync.frames[0]; f.splice(0,11,...riposo);
    if(parla){
      const x=stato.t*30,j=Math.floor(x)*4;
      if(j+7<parla.length)for(let k=0;k<4;k++){
        f[k]=T.MathUtils.lerp(parla[j+k],parla[j+4+k],x%1)/(k?100:10);
      }
    }
    // Espressioni campionate sullo stesso clock Web Audio delle sillabe.
    const a=parla?stato.t:0,battito=a-(stato.clip?.endsWith('1')?.85:1.32);
    const gioia=/^(inizio|uguali|fine|rimonta|smascherato)/.test(stato.clip);
    const enfasi=Math.sin(Math.min(1,a*1.8)*Math.PI);
    f[4]=Math.exp(-((battito/.059)**2));
    f[5]=enfasi*1.42; f[6]=gioia?.83:.25;f[7]=Math.sin(a*3)*.51;
    f[8]=.024*Math.sin(a*5); f[9]=.05*Math.sin(a*2.7); f[10]=.034*Math.sin(a*3.4);
    posa(sync,0);
    const tY=grande?.349:.418;
    modello.rotation.y=grande?.155+.038*Math.sin(a*2):.035;
    modello.position.y=parla?.002*Math.sin(a*3.3):0;
    camera.position.set(grande?.044:.039,tY,2);
    camera.lookAt(camera.position.x,tY,0);
    r.render(scena,camera);el.classList.add('viva');
    if(inMoto)frame=requestAnimationFrame(aggiorna);
  }
  function sveglia(){
    prossimo=performance.now()+240;
    if(!frame)frame=requestAnimationFrame(aggiorna);
  }
  canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();perso=true;el.classList.remove('viva')});
  canvas.addEventListener('webglcontextrestored',()=>{perso=false;sveglia()});
  media.addEventListener('change',()=>{if(media.matches)el.classList.remove('viva');else sveglia()});
  el.append(canvas);window.addEventListener('mira-posa',sveglia);
  document.addEventListener('visibilitychange',sveglia);sveglia();
}
inScena().catch(()=>document.getElementById('mira-palco')?.classList.remove('viva'));
