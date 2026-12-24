// Verifica dal vivo del gioco online senza account (16/12/2026), da GitHub Actions (il container non vede cindrime.eu).
// Due ospiti: duello privato col codice (mai in coda: nessun giocatore vero viene abbinato a una prova), poi si arrendono;
// una stanza Battaglia privata creata e chiusa. Controlla anche che le rotte degli account restino chiuse agli ospiti.
// Uso: node strumenti/verifica_server/ospiti_vivo.mjs https://cindrime.eu [--stanze]
const [base = "https://cindrime.eu", ...opz] = process.argv.slice(2);
const stanze = opz.includes("--stanze");
let errori = 0;
const ok = (cond, testo, extra = "") => { console.log((cond ? "OK  " : "NO  ") + testo + (extra ? " · " + extra : "")); if (!cond) errori++; };
async function chiama(rotta, corpo, token) {
  const r = await fetch(base + "/api/acc/" + rotta, { method: "POST", headers: { "content-type": "application/json", ...(token ? { authorization: "Bearer " + token } : {}) }, body: JSON.stringify({ lingua: "it", ...corpo }) });
  let j = null; try { j = await r.json(); } catch {}
  return { status: r.status, j };
}
const a = await chiama("ospite", {}), b = await chiama("ospite", {});
ok(a.status === 200 && /^ospite_/.test(a.j?.nick || ""), "identità ospite A", JSON.stringify(a.j?.nick ?? a.j));
ok(b.status === 200 && /^ospite_/.test(b.j?.nick || ""), "identità ospite B", b.j?.nick);
if (a.status === 200 && b.status === 200) {
  const c = await chiama("duello-crea", { enigma: "" }, a.j.token);
  ok(c.status === 200 && c.j?.duello?.codice, "A crea un duello privato col codice", JSON.stringify(c.j).slice(0, 120));
  if (c.j?.duello?.codice) {
    const e = await chiama("duello-entra", { codice: c.j.duello.codice }, b.j.token);
    ok(e.status === 200 && e.j?.duello?.avversario?.nick === a.j.nick, "B entra nel duello di A", JSON.stringify(e.j).slice(0, 160));
    const m = await chiama("duello-mossa", { codice: c.j.duello.codice, best: 12, tentativi: 1 }, b.j.token);
    ok(m.status === 200, "B manda una mossa", m.status);
    await chiama("duello-mossa", { codice: c.j.duello.codice, arreso: true }, a.j.token);
    const f = await chiama("duello-mossa", { codice: c.j.duello.codice, arreso: true }, b.j.token);
    ok(f.status === 200 && f.j?.duello?.vincitore, "duello chiuso", f.j?.duello?.vincitore);
  }
  // Duelli senza ripetizioni (24/12/2026): A propone sempre lo stesso enigma, il server ne dà ogni volta uno diverso
  const usciti = [];
  for (let i = 0; i < 6; i++) {
    const n = await chiama("duello-crea", { enigma: c.j?.duello?.enigma }, a.j.token), codice = n.j?.duello?.codice;
    const e = await chiama("duello-entra", { codice }, b.j.token);
    usciti.push(e.j?.duello?.enigma);
    for (const g of [a, b]) await chiama("duello-mossa", { codice, arreso: true }, g.j.token);
  }
  ok(new Set(usciti.filter(Boolean)).size === 6 && !usciti.includes(c.j?.duello?.enigma), "6 duelli di fila, 6 enigmi diversi", usciti.join(" "));
  for (const rotta of ["duello-cerca", "io", "torneo-crea", "amici"]) {
    const r = await chiama(rotta, {}, a.j.token);
    ok(r.status === 403 && r.j?.serveAccount === true, "rotta per soli account chiusa agli ospiti: " + rotta, r.status);
  }
  if (stanze) {
    const s = await chiama("stanza-crea", { modo: "battaglia", enigmi: ["a", "b", "c", "d", "e"] }, a.j.token);
    ok(s.status === 200 && s.j?.stanza?.codice, "A crea una stanza Battaglia", JSON.stringify(s.j).slice(0, 120));
    if (s.j?.stanza?.codice) {
      const e = await chiama("stanza-entra", { codice: s.j.stanza.codice }, b.j.token);
      ok(e.status === 200, "B entra nella stanza", e.status);
      await chiama("stanza-esci", { codice: s.j.stanza.codice }, b.j.token);
      await chiama("stanza-esci", { codice: s.j.stanza.codice }, a.j.token);
    }
  }
}
console.log(errori ? `${errori} controlli NON passati` : "Tutto ok");
process.exit(errori ? 1 : 0);
