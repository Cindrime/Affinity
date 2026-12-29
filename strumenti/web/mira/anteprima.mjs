// Costruisce la sala di proiezione *separata* dal sito pubblico. Nessun endpoint o token.
// node strumenti/web/mira/anteprima.mjs /percorso/cartella
import {mkdir,readFile,writeFile,copyFile,readdir} from 'node:fs/promises';
import {resolve,dirname,join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {partita} from '../mira_partita.mjs';
const src=dirname(fileURLToPath(import.meta.url)), repo=resolve(src,'../../..');
const out=resolve(process.argv[2]||join(repo,'build/regia-mira'));
await mkdir(out,{recursive:true});
const dest=f=>join(out,f);
async function copia(from,to){
  await mkdir(dirname(dest(to)),{recursive:true});
  if(/\.(css|js|html)$/.test(from)){
    let s=await readFile(from,'utf8');
    // La copia dei client vive in un percorso relativo sotto l'anteprima.
    s=s.replaceAll('/gioco/assets/assets/',from.endsWith('.css')?'../risorse/':'./risorse/').replaceAll('/party/','./party/').replaceAll('/musica/','./musica/');
    if(to==='schermo.html'){
      s=s.replace(/<link rel="(manifest|apple-touch-icon|icon)".*>/g,'').replace('</head>',`<style>.tv .comandi,#salta-ricordi{visibility:hidden}.tv .qr{display:grid;place-items:center;background:radial-gradient(circle,#503d75,#140f30);border-radius:50%;border:1px solid #ffc765a3}.tv .qr img{border-radius:50%;object-fit:cover}.tel{padding-bottom:30px}body{scrollbar-width:none}::-webkit-scrollbar{display:none}</style></head>`);
    }
    if(to==='party/party.js'){
      // Inietta le viste registrate nelle stesse funzioni di disegno di TV e telefono.
      const tel=s.indexOf('  colleg = new Collegamento(codice,');
      const end=s.indexOf('  function disegnaTel()',tel);
      const boot=s.indexOf('// ----------------',s.lastIndexOf('function telRound('));
      if(tel<0||end<0||boot<0)throw Error('Adattatore da aggiornare');
      s=s.slice(0,tel)+`
        colleg={ora:()=>orologioDemo(),manda:async()=>({})};
        window.fotogramma=(st,nome,ora)=>{
          orologioDemo=ora;ultimo=st;aperta=nome==='Missione segreta';ruoloVisto.clear();
          if(st.round?.tipo==='impostore'&&st.fase==='gioco')ruoloVisto.add(st.indice);
          disegnaTel();clearTimeout(timerRicordo);
          if(st.round?.tipo==='asta'&&st.round?.parola||st.round?.tipo==='mimo'&&st.round?.spunto||nome==='Missioni svelate'){
            for(const d of document.querySelectorAll('details'))d.open=true;
          }
        };
      `+s.slice(end,boot)+`
        let orologioDemo=()=>0;
        if(location.hash==='#tel')telefono('00000');
        else{
          colleg={ora:()=>orologioDemo(),manda:async()=>({})};
          window.fotogramma=(st,nome,ora)=>{
            orologioDemo=ora;
            paginaFinale=+(nome==='Missioni svelate');
            disegnaTv(st);clearTimeout(timerRicordo);clearTimeout(timerFinale);
          };
        }
        // Gli schermi sono riproduzioni: le sole azioni possibili riguardano il player e la regia.
        document.addEventListener('click',e=>{if(!e.target.closest('#regia')){e.stopImmediatePropagation();e.preventDefault()}},true);
      })();`;
      s=s.replace('Inquadra con il telefono','Allusive Party').replace('${qrSvg(url)}','<img src="./risorse/grafica/marchio/a_allusive.png" alt="Allusive">')
        .replace(/oppure vai su <b.*?<\/b>/,'Quattro giocatori simulati').replace('Niente app e niente account: basta il browser.','Sala dimostrativa · nessun accesso reale');
      s=s.replace('const invitoSchermo =','const invitoSchermo =').replace('function invitoSchermo() {','function invitoSchermo() { return "";');
    }
    await writeFile(dest(to),s);
  } else await copyFile(from,dest(to));
}
async function albero(sub){
  for(const entry of await readdir(join(repo,sub),{withFileTypes:true})){
    const f=join(sub,entry.name);
    if(entry.isDirectory())await albero(f);
    else if(entry.name==='index.html')await copia(join(repo,f),'schermo.html');
    else if(!/\.(md|json|webmanifest)$/.test(f))await copia(join(repo,f),f);
  }
}
await albero('party');
for(const f of ['index.html','sala.css','sala.js'])await copyFile(join(src,f),dest(f));
for(const dir of ['caratteri','grafica/arte','grafica/avatar','grafica/marchio']){
  for(const f of await readdir(join(repo,'apps/gioco/assets',dir))){
    if(dir.endsWith('arte')&&!/^(anfiteatro|avatar|ruota_astrale|carte|arena|castello|lanterne|osservatorio)\.webp$/.test(f))continue;
    if(dir.endsWith('marchio')&&!['a_allusive.png','logo_scritta.png'].includes(f))continue;
    await copia(join(repo,'apps/gioco/assets',dir,f),join('risorse',dir,f));
  }
}
for(const f of ['una_sola_onda','il_giro_d_onore','stasera_si_gioca','l_ultima_parola','sulla_stessa_onda','sotto_copertura','doppio_gioco','il_voto_segreto','luci_in_sala','la_sala_si_accende']){
  await copia(join(repo,'musica',f+'.m4a'),'musica/'+f+'.m4a');
}
for(const id of ['spettacolo','classica','asta'])await writeFile(dest(id+'.json'),JSON.stringify(await partita(id)));
// Le scalette vengono dal motore, incluse le varianti con missioni disattivate.
import * as M from '../../../eco/party_motore.js';
import {conMaratone} from '../../../eco/party_scalette.js';
const formati=conMaratone(JSON.parse(await readFile(join(repo,'party/formati.json'),'utf8')));
const sala=M.nuovaStanza({codice:'00000',ora:1,formati});
const griglia={};
for(let n=1;n<=10;n++){
  M.entra(sala,{nome:'Ospite '+n,id:String(n),chiave:'',ora:1});
  if(n<2)continue;
  for(const missioni of [true,false])for(const sfide of [true,false]){
    sala.opzioni={missioni,sfide};
    const lista=M.vista(sala,null,formati,1).serate;
    griglia[n+'-'+Number(missioni)+Number(sfide)]=lista.map(v=>{
      sala.serata=v.id;
      const {round,durata}=M.vista(sala,null,formati,1).serata;
      return {id:v.id,nome:v.nome,descrizione:v.descrizione,durata,round,minimo:v.minimo};
    });
  }
}
await writeFile(dest('catalogo.json'),JSON.stringify(griglia));
