import test from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { enigmi, LINGUE_GIOCO, inLingua, percorsi } from "../eco/percorsi.js";
import { idGiornalieroClub, schedaClub, tappeGuerraClub } from "../eco/enigmi_club.js";

test("Club • un ciclo intero usa solo ID gratuiti, senza ripiegare sull’italiano", () => {
  const ids = new Set();
  for (let i=0; i<120; i++) {
    const giorno = new Date(Date.UTC(2026, 9, 1 + i)).toISOString().slice(0, 10);
    ids.add(idGiornalieroClub("Ariete", giorno));
  }
  assert.ok(ids.size > 90);
  for (const id of ids) {
    assert.ok([...percorsi.solo, ...percorsi.classica].includes(id));
    for (const l of LINGUE_GIOCO) {
      const v = schedaClub(id,l), e = enigmi.get(id);
      assert.equal(v.lingua, l);
      assert.equal(v.parola, inLingua(e,l).parola);
      assert.equal(v.indizi.length, 5);
      assert.deepEqual(v.indizi, l === "it" ? e.indizi : e.lingue[l].indizi);
      assert.ok(!v.parola.includes(" "));
    }
  }
  for (let i=0; i<30; i++) {
    const tappe = tappeGuerraClub();
    for (const l of LINGUE_GIOCO) assert.equal(new Set(tappe.map(id => schedaClub(id,l).parola)).size, 3);
  }
  assert.equal(schedaClub("inventato", "de"), null);
});

for (const ordine of [["it", "de"], ["de", "it"]]) {
  test("Club • apertura, verifica e guerra con cataloghi diversi " + ordine.join(" → "), async () => {
    const a=crea();
    const [x,y,z] = await Promise.all(["orione","nova","venere"].map(n => a.giocatore(n)));
    const invia = (u,rotta,corpo) => a.chiama("/api/acc/club" + rotta, {token:u.token, corpo});
    const ok = async (...arg) => {
      const r=await invia(...arg);
      assert.equal(r.status,200,JSON.stringify(r.j).slice(0,180));
      return r.j;
    };
    await ok(x,"-crea",{nome:"Oriundi"});
    await ok(y,"-entra",{nome:"Oriundi"});
    await ok(z,"-crea",{nome:"Rivali"});
    const vecchio = await ok(x,"-enigma",{enigma:"solo-sul-telefono",lingua:ordine[0]});
    const {id,giorno} = vecchio.club.enigma;
    assert.equal(id,idGiornalieroClub("Oriundi",giorno));
    assert.equal(vecchio.scheda, undefined);
    for(const [u,l] of [[x,ordine[0]],[y,ordine[1]]]) {
      const v=await ok(u,"-enigma",{apri:true,lingua:l});
      assert.equal(v.scheda.id,id);
      assert.equal(v.scheda.lingua,l);
      assert.equal(v.scheda.parola,inLingua(enigmi.get(id),l).parola);
      assert.equal((await invia(u,"-enigma",{id,risolta:true,lingua:l,parola:"errata"})).status,409);
      const esito=await ok(u,"-enigma",{id,risolta:true,lingua:l,parola:v.scheda.parola});
      assert.equal(esito.club.enigma.fatto,true);
    }
    const club=(await ok(x,"",{})).club;
    assert.equal(club.enigma.risolti,2);
    assert.deepEqual(club.enigma.autori,["orione","nova"]);

    const cerca=await ok(x,"-guerra-cerca",{enigmi:["x","y","z"],lingua:ordine[0]});
    const guerra=cerca.club.guerra.id;
    assert.ok(cerca.club.guerra.cerca);
    const tappe=cerca.club.guerra.enigmi;
    assert.equal(new Set(tappe).size,3);
    const avversario=await ok(z,"-guerra-cerca",{lingua:ordine[1]});
    assert.deepEqual(avversario.club.guerra.enigmi,tappe);
    assert.equal(avversario.club.guerra.id,guerra);
    assert.equal((await invia(y,"-guerra-tappa",{guerra, indice:1,id:tappe[0]})).status,409);
    assert.equal((await invia(y,"-guerra-tappa",{guerra:"vecchia", indice:1,id:tappe[1]})).status,409);
    for (const [indice,id] of tappe.entries()) {
      const tappa={guerra,id,indice};
      const invii=[];
      for(const [u,lingua] of [[x,ordine[0]],[y,ordine[1]]]) {
        const {scheda}=await ok(u,"-guerra-tappa",{...tappa,lingua});
        assert.equal(scheda.parola,inLingua(enigmi.get(id),lingua).parola);
        const corpo={...tappa,lingua,risolta:true,indizi:2};
        assert.equal((await invia(u,"-guerra-esito",{...corpo,parola:"errata"})).status,409);
        invii.push(() => ok(u,"-guerra-esito",{...corpo,parola:scheda.parola}));
      }
      await Promise.all(invii.map(f=>f()));
      await invii[0]();
      // Numero di tappa e risultato inviati da una versione precedente.
      await ok(z,"-guerra-esito",{indice,risolta:true,indizi:1});
    }
    const esito=(await ok(x,"",{})).club.guerra;
    assert.equal(esito.noi,510);
    assert.deepEqual(esito.fatti,[85,85,85]);
    assert.equal(esito.loro,300);
  });
}

test("Club • l'apertura conserva la scelta e i contributi di una partita precedente", async () => {
  const a = crea();
  const x = await a.giocatore("orione"), y = await a.giocatore("nova");
  const club = async (u,rotta,corpo) => {
    const r = await a.chiama("/api/acc/club-" + rotta, {token:u.token, corpo});
    assert.equal(r.status, 200);
    return r.j.club;
  };
  await club(x, "crea", {nome:"Oriundi"});
  await club(y, "entra", {nome:"Oriundi"});
  const {giorno,id} = (await club(x, "enigma", {apri:true})).enigma;
  const st = a.U.ctx.storage;
  const chiave = [...st.mem.keys()].find(k => k.startsWith("cs:") && k.endsWith(":oriundi"));
  const dati = await st.get(chiave);
  const assegnato = percorsi.solo.find(k => k !== id && schedaClub(k,"fr"));
  assert.ok(assegnato);
  dati.enigma[giorno] = {id:assegnato, risolti:[x.id]};
  await st.put(chiave, dati);

  const ripresa = await club(y, "enigma", {apri:true,lingua:"fr"});
  assert.equal(ripresa.enigma.id, assegnato);
  assert.deepEqual(ripresa.enigma.autori, ["orione"]);
  const esito = await club(y, "enigma", {
    id:assegnato, lingua:"fr", risolta:true, parola:schedaClub(assegnato,"fr").parola,
  });
  assert.deepEqual(esito.enigma.autori, ["orione","nova"]);
});
