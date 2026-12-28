// La WebView nativa non entra nel RepaintBoundary del test. Registriamo il
// visore distribuito con il gioco a 30 Hz, con la stessa superficie trasparente.
const {chromium} = require('playwright');
const fs = require('node:fs/promises');
const path = require('node:path');
process.chdir(path.resolve(__dirname,'../..'));
async function main(){
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM || undefined,
    args:['--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage']});
  try {
    const html=await fs.readFile('assets/modelli3d/visore.html','utf8');
    for(const [id,gesto] of [['0261','scrigno'],['0254','moneta'],['0252','moneta'],['0262','scudo']]){
      const scrigno=id==='0261', lato=scrigno?120:99;
      const out='build/celestial/glb/'+id;
      await fs.mkdir(out,{recursive:true});
      const page=await browser.newPage({viewport:{width:lato,height:lato},deviceScaleFactor:2});
      await page.evaluate(()=>{
        let tempo=0, seq=0, disegno, timers=new Map();
        window.eventi=[];
        window.Visore3D={postMessage:s=>eventi.push(s)};
        performance.now=()=>tempo;
        window.requestAnimationFrame=cb=>{disegno=cb;return ++seq};
        window.setTimeout=(cb,ms)=>{timers.set(++seq,{cb,t:tempo+ms});return seq};
        window.clearTimeout=i=>timers.delete(i);
        window.foto=t=>{
          tempo=t;
          for(const [i,timer] of [...timers])if(timer.t<=t+.001){timers.delete(i);timer.cb()}
          if(!disegno)return null;
          const cb=disegno;disegno=null;cb(t);
          return document.querySelector('canvas').toDataURL('image/png').split(',')[1];
        };
      });
      await page.setContent(html.replace('<canvas>', '<canvas data-alta data-scena="'+(scrigno?'scrigno':'premio')+'" data-gesto="'+gesto+'">'));
      const glb=await fs.readFile('assets/modelli3d/'+id+'.glb');
      const frames=await page.evaluate(async({data,scrigno})=>{
        await window.allusive3d.load(data);
        let last=window.foto(0);
        if(!last||!eventi.includes('loaded'))throw Error(eventi.join(','));
        if(scrigno)window.allusive3d.command('open');
        const result=[];
        for(let i=0;i<36;i++){
          last=window.foto(i*1000/30)||last;
          result.push(last);
        }
        if(eventi.includes('error')||new Set(result).size<14)throw Error('Movimento incompleto');
        return result;
      },{data:glb.toString('base64'),scrigno});
      for(const [i,png] of frames.entries())await fs.writeFile(out+'/'+i+'.png',Buffer.from(png,'base64'));
      console.log(id,new Set(frames).size,'pose');
      await page.close();
    }
  }finally{await browser.close()}
}
main().catch(e=>{console.error(e);process.exitCode=1});
