import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const versioni={
  "apps/gioco/assets/dati/categorie.json": [
    "version",
    1
  ],
  "apps/gioco/assets/dati/coach_frasi.json": [
    "version",
    1
  ],
  "apps/gioco/assets/dati/stagioni.json": [
    "version",
    1
  ],
  "apps/gioco/assets/dati/versioni_cataloghi.json": [
    "version",
    1
  ],
  "contenuti/categorie.json": [
    "versione",
    1
  ],
  "contenuti/difficolta_analisi.json": [
    "versione",
    1
  ],
  "docs/ESEMPI_6B.json": [
    "versione",
    1
  ],
  "eco/allarme_errori_5a.json": [
    "version",
    1
  ],
  "eco/annuncio_5a.json": [
    "version",
    1
  ],
  "eco/badge_6a.json": [
    "version",
    1
  ],
  "eco/bonus_orario_5a.json": [
    "version",
    1
  ],
  "eco/cache_pubblica.json": [
    "version",
    1
  ],
  "eco/caso_settimana_5a.json": [
    "version",
    1
  ],
  "eco/categorie_pareri_5a.json": [
    "version",
    1
  ],
  "eco/consigli_5a.json": [
    "version",
    1
  ],
  "eco/copertura_enigmi_5a.json": [
    "version",
    1
  ],
  "eco/crescita_primi_giorni.v1.json": [
    "versione",
    1
  ],
  "eco/eventi_5a.json": [
    "versione",
    1
  ],
  "eco/filtro_nick_5a.json": [
    "version",
    1
  ],
  "eco/frase_giorno_5a.json": [
    "version",
    1
  ],
  "eco/limite_amici_5a.json": [
    "version",
    1
  ],
  "eco/limite_club_5a.json": [
    "version",
    1
  ],
  "eco/novita_app_5a.json": [
    "version",
    1
  ],
  "eco/nuovi.json": [
    "version",
    1
  ],
  "eco/promemoria_daily_5a.json": [
    "version",
    1
  ],
  "eco/promemoria_ospite_5a.json": [
    "version",
    1
  ],
  "eco/reazioni_sfide_5a.json": [
    "version",
    1
  ],
  "eco/sfida_diretta.json": [
    "version",
    1
  ],
  "eco/sola_lettura_5a.json": [
    "version",
    1
  ],
  "eco/stato_profilo_5a.json": [
    "version",
    1
  ],
  "eco/traguardi_posta_5a.json": [
    "version",
    1
  ],
  "neural/affinity-neural-meta.json": [
    "version",
    "1.0.0"
  ],
  "test/dati/eventi_finti_5a.json": [
    "versione",
    1
  ]
};
function verifica(dati,campo,attesa){
  if(dati[campo]!==attesa) throw new Error('Versione non supportata');
}
for(const [file,[campo,attesa]] of Object.entries(versioni)){
  test('Versione nota '+file,()=>{
    const dati=JSON.parse(readFileSync(new URL('../'+file,import.meta.url),'utf8'));
    verifica(dati,campo,attesa);
    for(const valore of [undefined,null,999999]) assert.throws(()=>verifica({...dati,[campo]:valore},campo,attesa),/non supportata/);
  });
}
test('Versioni esterne dei cataloghi',()=>{
  const indice=JSON.parse(readFileSync(new URL('../apps/gioco/assets/dati/versioni_cataloghi.json',import.meta.url),'utf8'));
  for(const file of ['plurali','sinonimi','temi','enigmi','enigmi_lingue']){
    verifica(indice.file[file+'.json'],'version',1);
    assert.throws(()=>verifica({version:2},'version',1),/non supportata/);
  }
});
