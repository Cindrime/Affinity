// Monta le dieci pagine a partire dagli scatti di Flutter a risoluzione piena.
const {chromium} = require('playwright');
const path = require('node:path');
const fs = require('node:fs/promises');
const testi = require('./titoli_celestial.json');
const ordine = [1,2,10,6,7,3,4,5,8,9];
const nomi = ['indizi','record','costellazioni','detective','avventura','duello','squadre','battaglia','party','daily'];
const nuovi = {
  it: ['Mi vedi nel cielo.|Chi sono?', 'Batti il tuo|record', 'Duello 1 contro 1|Chi indovina prima?'],
  'de-DE': ['Du siehst mich nachts.|Was bin ich?', 'Brich deinen|Rekord', 'Duell 1 gegen 1|Wer rät schneller?'],
  'fr-FR': ['On me voit la nuit.|Qui suis-je ?', 'Bats ton|record', 'Duel 1 contre 1|Qui trouvera en premier ?'],
  'en-US': ['You see me at night.|What am I?', 'Beat your|best streak', '1v1 duel|Who’ll guess it first?'],
  'es-ES': ['Me ves de noche.|¿Qué soy?', 'Supera tu|récord', 'Duelo 1 contra 1|¿Quién acierta antes?'],
  'pt-BR': ['Você me vê à noite.|O que eu sou?', 'Supere seu|recorde', 'Duelo 1 contra 1|Quem acerta primeiro?'],
};
async function crea(){
  const root=path.resolve(__dirname,'../..');
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM || undefined});
  try {
    const page=await browser.newPage({viewport:{width:1320,height:2868},deviceScaleFactor:1});
    await page.route('**/*',route=>{
      const u=new URL(route.request().url());
      if(u.origin!=='http://localhost'||!/^\/(tool\/store\/celestial\.html|assets\/(grafica|caratteri)\/[a-zA-Z0-9_/.]+|build\/celestial\/[a-z]{2}\/\d{2}\.png)$/.test(u.pathname))return route.abort();
      return route.fulfill({path:path.join(root,u.pathname)});
    });
    await page.goto('http://localhost/tool/store/celestial.html');
    await page.evaluate(()=>{
      scenari[0]=['sfondi/sfondo_nebulosa.jpg','#12093654'];
      scenari[1]=['sfondi/sfondo_vittoria.jpg','#23153854'];
      const firma = document.createElement('img');
      firma.src='../../assets/grafica/marchio/logo_scritta.png';
      firma.id='firma';
      document.body.append(firma);
    });
    await page.addStyleTag({content:`
      #simbolo{left:463px;top:51px;width:89px;height:89px}
      #firma{position:absolute;top:47px;left:568px;height:101px;filter:drop-shadow(0 3px 17px #faab4040)}
      #titolo{top:146px;letter-spacing:-.028em}
      #carta{box-shadow:0 0 0 3px #ffd794,0 0 0 11px #14172e,0 0 0 13px #dca161b0,0 7px 84px 30px #040218c2;border-radius:46px}
      #cielo{background:linear-gradient(180deg,#07091dcc,#0e0a27a8 16%,transparent 34%,#06082055),linear-gradient(var(--velo),var(--velo))}
    `});
    for(const lingua of (process.argv.length>2 ? process.argv.slice(2) : Object.keys(nuovi))){
      const titoli=testi[lingua].slice();
      [titoli[0],titoli[1],titoli[2]]=nuovi[lingua];
      const out=path.join(root,'app_store/stellare/screenshots',lingua);
      await fs.mkdir(out,{recursive:true});
      for(const [i,numero] of ordine.entries()){
        if(process.env.ALLUSIVE_DUELLO==='1' && numero!==3)continue;
        const px=await page.evaluate(opts=>disegna(opts),{lingua,numero,titolo:titoli[numero-1]});
        const nome=String(i+1).padStart(2,'0')+'_'+nomi[i]+'.jpg';
        await page.screenshot({path:path.join(out,nome),type:'jpeg',quality:96});
        console.log(lingua,nome,px);
      }
    }
  }finally{await browser.close();}
}
crea().catch(e=>{console.error(e);process.exitCode=1;});
