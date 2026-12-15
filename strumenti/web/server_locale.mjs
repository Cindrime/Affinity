// Server di prova in locale per il gioco web (15/12/2026): serve il sito compilato e manda le chiamate /api/
// al codice VERO del Worker (worker.js e Durable Object) con l'archivio in memoria di test/ambiente.mjs.
// Serve per provare dal browser funzioni del server non ancora pubblicate (es. il duello tra due ospiti).
// Uso: node --import ./test/registra.mjs strumenti/web/server_locale.mjs <cartella-sito> [porta]
// /prova/duelli restituisce i duelli in corso con la soluzione (solo qui, per far giocare lo script di prova).
import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { crea } from "../../test/ambiente.mjs";
import { enigmi, enigmiV2 } from "../../eco/percorsi.js";
import worker from "../../eco/worker_avventure.js";

const [cartella, porta = "8789"] = process.argv.slice(2);
if (!cartella) { console.error("Manca la cartella del sito"); process.exit(1); }
const a = crea();
a.U.adesso = () => Date.now();
const tipi = { ".html": "text/html", ".js": "text/javascript", ".mjs": "text/javascript", ".json": "application/json", ".css": "text/css",
  ".png": "image/png", ".jpg": "image/jpeg", ".webp": "image/webp", ".svg": "image/svg+xml", ".wasm": "application/wasm",
  ".ttf": "font/ttf", ".otf": "font/otf", ".woff2": "font/woff2", ".mp3": "audio/mpeg", ".bin": "application/octet-stream", ".frag": "text/plain" };

const leggiCorpo = (req) => new Promise((ok) => { const p = []; req.on("data", (c) => p.push(c)); req.on("end", () => ok(Buffer.concat(p))); });

http.createServer(async (req, res) => {
  try {
    const u = new URL(req.url, "http://127.0.0.1");
    if (u.pathname === "/prova/duelli") {
      const out = [];
      for (const [k, d] of await a.U.ctx.storage.list({ prefix: "dl:" })) {
        const e = enigmi.get(d.enigma) || enigmiV2.get(d.enigma);
        out.push({ codice: k.slice(3), enigma: d.enigma, parola: e?.parola || "", a: d.a?.nick, b: d.b?.nick || null, vincitore: d.vincitore || "" });
      }
      res.writeHead(200, { "content-type": "application/json" });
      return res.end(JSON.stringify(out));
    }
    if (u.pathname.startsWith("/api/")) {
      const corpo = req.method === "GET" || req.method === "HEAD" ? undefined : await leggiCorpo(req);
      const h = { ...req.headers, "cf-connecting-ip": req.socket.remoteAddress || "127.0.0.1" };
      delete h.host;
      const r = await worker.fetch(new Request("https://affinity.test" + u.pathname + u.search, { method: req.method, headers: h, body: corpo }), a.env, { waitUntil() {} });
      const testa = {};
      r.headers.forEach((v, k) => { testa[k] = v; });
      res.writeHead(r.status, testa);
      return res.end(Buffer.from(await r.arrayBuffer()));
    }
    let f = path.join(cartella, decodeURIComponent(u.pathname));
    if (fs.existsSync(f) && fs.statSync(f).isDirectory()) f = path.join(f, "index.html");
    if (!fs.existsSync(f)) f = path.join(cartella, u.pathname.startsWith("/gioco/") ? "gioco/index.html" : "index.html");
    res.writeHead(200, { "content-type": tipi[path.extname(f)] || "application/octet-stream" });
    fs.createReadStream(f).pipe(res);
  } catch (e) {
    console.error(e);
    res.writeHead(500); res.end(String(e));
  }
}).listen(+porta, "127.0.0.1", () => console.log("server di prova su http://127.0.0.1:" + porta));
