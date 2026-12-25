// Da apps/gioco, dopo le catture dei widget. Esegue soltanto il rendering locale.
const { chromium } = require('playwright');
const path = require('node:path');
const fs = require('node:fs/promises');

const titoli = require('./titoli_celestial.json');
const scene = ['parola','stelle','duello','squadre','battaglia','detective','avventura','party','daily','costellazione'];
const dir = path.join(__dirname, '../../app_store/celestial/screenshots');
async function esegui() {
  const scelte = process.argv.length > 2 ? process.argv.slice(2) : Object.keys(titoli);
  const browser = await chromium.launch({executablePath:process.env.CHROMIUM || undefined});
  try {
    const page = await browser.newPage({viewport:{width:1320, height:2868},deviceScaleFactor:1});
    const base=path.resolve(__dirname,'../..');
    await page.route('**/*',route=>{
      const u=new URL(route.request().url());
      if(u.origin!=='http://localhost' || !/^\/(tool\/store\/celestial\.html|assets\/(grafica|caratteri)\/[a-zA-Z0-9_/.]+|build\/celestial\/[a-z]{2}\/\d{2}\.png)$/.test(u.pathname))return route.abort();
      return route.fulfill({path:path.join(base,u.pathname)});
    });
    await page.goto('http://localhost/tool/store/celestial.html');
    for (const lingua of scelte) {
      if (titoli[lingua]?.length !== 10) throw Error('Controlla i dieci titoli per '+lingua);
      const folder = path.join(dir,lingua);
      await fs.mkdir(folder,{recursive:true});
      for (const [i,titolo] of titoli[lingua].entries()) {
        const numero=i+1;
        const px=await page.evaluate(opts=>disegna(opts),{lingua,numero,titolo});
        const name = String(numero).padStart(2,'0')+'_'+scene[i]+'.jpg';
        await page.screenshot({path:path.join(folder,name), type:'jpeg',quality:96});
        console.log(lingua,name,px);
      }
    }
  } finally {await browser.close();}
}
esegui().catch(err=>{ console.error(err); process.exitCode=1; });
