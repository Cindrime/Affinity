// Prova in locale di Allusive Party (19/12/2026): serve party/ e le immagini del gioco, e manda /api/party/*
// al codice VERO del server (eco/party.js) con le affinità vere lette dai file della repo.
// Niente WebSocket qui: le pagine passano da sole al giro HTTP (lo stesso ripiego delle smart TV vecchie).
// Uso: node --import ./test/registra.mjs strumenti/web/party_locale.mjs [porta]
//      /prova/party/<codice> restituisce lo stato completo (con le soluzioni) per far giocare gli script di prova.
import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { Party, rottaParty } from "../../eco/party.js";
import { storage } from "../../test/ambiente.mjs";

const repo = fileURLToPath(new URL("../../", import.meta.url));
const porta = +(process.argv[2] || 8790);
const tipi = { ".html": "text/html; charset=utf-8", ".js": "text/javascript", ".json": "application/json", ".css": "text/css", ".png": "image/png", ".webp": "image/webp", ".ttf": "font/ttf", ".glb": "model/gltf-binary", ".m4a": "audio/mp4", ".mp3": "audio/mpeg", ".svg": "image/svg+xml" };
const disco = (p) => {
  // /gioco/assets/assets/... (sito compilato) = apps/gioco/assets/... nella repo
  const rel = p.startsWith("/gioco/assets/assets/") ? "apps/gioco/assets/" + p.slice(21) : p.slice(1);
  let f = path.join(repo, decodeURIComponent(rel));
  if (fs.existsSync(f) && fs.statSync(f).isDirectory()) f = path.join(f, "index.html");
  return f;
};
const env = {
  ASSETS: { fetch: async (r) => { const f = disco(new URL(r.url).pathname); return fs.existsSync(f) ? new Response(fs.readFileSync(f)) : new Response(null, { status: 404 }); } },
};
const oggetti = new Map();
env.PARTY = {
  idFromName: (n) => n,
  get: (n) => {
    if (!oggetti.has(n)) {
      const st = storage(); st.deleteAll = async () => st.mem.clear();
      const p = new Party({ storage: st, getWebSockets: () => [], acceptWebSocket() {} }, env);
      oggetti.set(n, p);
      // l'allarme qui non suona da solo: lo si controlla ogni mezzo secondo
      setInterval(async () => { const t = await st.getAlarm(); if (t && Date.now() >= t) { await st.deleteAlarm(); await p.alarm(); } }, 500);
    }
    return { fetch: (r) => oggetti.get(n).fetch(r) };
  },
};
const corpo = (req) => new Promise((ok) => { const p = []; req.on("data", (c) => p.push(c)); req.on("end", () => ok(Buffer.concat(p))); });

http.createServer(async (req, res) => {
  try {
    const u = new URL(req.url, "http://127.0.0.1");
    if (u.pathname.startsWith("/prova/party/")) {
      const p = oggetti.get("party:" + u.pathname.slice(13));
      res.writeHead(200, { "content-type": "application/json" });
      return res.end(JSON.stringify(p ? await p.stato() : null));
    }
    if (u.pathname.startsWith("/api/party/")) {
      const b = req.method === "POST" ? await corpo(req) : undefined;
      const r = await rottaParty(new Request("http://127.0.0.1" + u.pathname + u.search, { method: req.method, headers: req.headers, body: b }), env);
      res.writeHead(r.status, { "content-type": "application/json" });
      return res.end(Buffer.from(await r.arrayBuffer()));
    }
    let p = u.pathname;
    if (/^\/party\/(\d{5}|tv)\/?$/.test(p)) p = "/party/";
    const f = disco(p);
    if (!fs.existsSync(f)) { res.writeHead(404); return res.end(); }
    res.writeHead(200, { "content-type": tipi[path.extname(f)] || "application/octet-stream" });
    fs.createReadStream(f).pipe(res);
  } catch (e) { console.error(e); res.writeHead(500); res.end(String(e)); }
}).listen(porta, "127.0.0.1", () => console.log("Allusive Party in prova su http://127.0.0.1:" + porta + "/party/"));
