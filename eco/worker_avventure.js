import {dominioSecondario} from "./domini_secondari.js";
import {programma} from "./posta_programmata_5a.js";
import {creaControllo,verificaEsterne} from "./velocita_rotte_5a.js";
import {annuncio} from './annuncio_5a.js';
import {adminBonus} from './bonus_orario_5a.js';
import {promemoriaOspite} from './promemoria_ospite_5a.js';
import {archivioStagioni} from './archivio_stagioni_5a.js';
import {casoSettimana} from './caso_settimana_5a.js';
import {novitaApp} from './novita_app_5a.js';
import {consigliCaricamento} from './consigli_5a.js';
import {solaLettura,verificaLettura} from './sola_lettura_5a.js';
import {pannello_amici} from './limite_amici_5a.js';
import {pannello_club} from './limite_club_5a.js';
import {ripristina} from "./ripristino_regole.js";
import {pannelloCache} from './cache_pubblica.js';
import {fraseGiorno} from "./frase_giorno_5a.js";
import {gestisciLimiti} from './limiti_scritture.js';
import {parolaSettimana} from './parola_settimana.js';
import {gestisciRientro} from './bentornato.js';
import {registroRegole} from './registro_regole.js';
import {pannelloManutenzione, verificaAvviso, rispostaManutenzione} from './manutenzione.js';
import {interruttori} from './interruttori_pubblici.js';
import {versioneMinima} from './versione_minima.js';
import {pannelloTentativi} from './tentativi_recupero.js';
import {controllaCorpo} from './dimensione_corpo.js';
import {accessi} from './accessi_admin.js';
import {rapportoMonete} from './rapporto_monete.js';
import {modalitaSettimana} from './modalita_settimana.js';
import {consiglio} from './enigma_consigliato.js';
import {durataSessioni} from './durata_sessioni.js';
import {pannelloSilenzio} from './silenzio.js';
import {eventi} from "./eventi_5a.js";
import { diretta } from './sfida_diretta.js';
const richiestaSfida = u => u.pathname === '/api/admin/sfida-diretta' || (u.pathname.startsWith('/e/') && u.searchParams.has('avvio') && u.searchParams.get('formato') === 'json');
// Punto d’ingresso del Worker. Le avventure usano le classi e i dati esistenti
// (stessi nomi dei Durable Object e stessi ID), con rotte editoriali dedicate.
import { adminBadge } from './badge_6a.js';
import { percorsoUtente } from './percorsi.js';
import { percentualiHttp, taraturaPrivata } from './affinita.js';
import { limitaPubbliche } from './limiti_5a.js';
import { fileMotore } from './motore_lingue.js';
import { paginaCondivisione } from './condivisione.js';
import { archivioHttp } from './archivio_affinita.js';
import { miraHttp } from './affinita_mira.js';
import { compostiHttp } from './composti.js';
import { parolaHttp } from './tutte_parole.js';
import principale, { Utenti as Account } from '../worker.js';
import {salute} from './salute.js';
import { progresso, registraTappa } from './avventure.js';
import { rotteAspetto, cronTemi } from './aspetto.js';
import {registro,osserva} from './registro6.js';
import { graficaServer } from './grafica_server.js';
import { copertineCasi, immagineCaso } from './copertine_casi.js';
import { ricordaLingua } from './diario_lingue.js';
export { Raccolta, Archivio, Verifica } from '../worker.js';
export { Aspetto } from './aspetto.js';
export { Party } from './party.js';
import { rottaParty } from './party.js';

const admin = new Map([
  ['/api/gestione/rapporto-monete', ['GET', 'rapporto-monete']],
  ['/api/gestione/avventura-anteprima', ['GET', 'avventura-anteprima']],
  ['/api/gestione/avventura-importa', ['POST', 'avventura-importa']],
  ['/api/gestione/avventura-enigma-modifica', ['POST', 'avventura-enigma-modifica']],
]);
const no = (errore, status) => Response.json({ errore }, { status });

function raccolta(env, percorso, corpo) {
  const headers = { 'x-admin': env.AFFINITY_TOKEN };
  const opzioni = corpo === undefined ? { headers } : { headers, method: 'POST', body: JSON.stringify(corpo) };
  return env.RACCOLTA.get(env.RACCOLTA.idFromName('principale')).fetch(new Request('https://interno/api/eco-int/' + percorso, opzioni));
}

export class Utenti extends Account {
  async fetch(req) {
    const url = new URL(req.url), rotta = url.pathname;
    if (rotta==="/api/admin/posta-programmata") return programma(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/limite-rotte-int" && url.hostname==="interno") {
      this.controlloRotte ??= creaControllo();
      const s=await this.sessione(req);
      return await this.controlloRotte(this.ctx.storage,req,url.searchParams.get("rotta"),s?.id,this.adesso())
        ?? new Response(null,{status:204});
    }
    if (rotta==="/api/annuncio" || rotta==="/api/admin/annuncio") return annuncio(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta === '/sola-lettura-int') return new Response(null,{status:await solaLettura(this.ctx.storage) ? 423 : 204});
    if (rotta==="/api/admin/ripristino-regole") {
      const r = await ripristina(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.env);
      if (r.status === 303) for (const tipo of ["livello","settimana","mese","duelli"]) this.cache?.delete("cl-"+tipo);
      return r;
    }
    if (rotta==="/api/admin/cache/eventi" || rotta==="/api/admin/cache/classifica") {
      const nome = rotta.split("/").pop();
      const risposta = await pannelloCache(req,this.ctx.storage,this.env.AFFINITY_TOKEN,nome);
      if (nome === "classifica" && risposta.status === 303) {
        for (const tipo of ["livello","settimana","mese","duelli"]) this.cache?.delete("cl-"+tipo);
      }
      return risposta;
    }
    if (rotta==="/api/frase-del-giorno") return fraseGiorno(req,this.ctx.storage,this.adesso());
    if (rotta==="/api/admin/limiti-scritture") return gestisciLimiti(req,this.ctx.storage,this.env.AFFINITY_TOKEN);
    if (rotta==="/api/admin/parola-settimana" || rotta==="/api/parola-settimana") return parolaSettimana(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/api/admin/bentornato") return gestisciRientro(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/api/admin/registro-regole") return registroRegole(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.env);
    if (rotta==="/api/interruttori") return interruttori(req,this.ctx.storage,this.env,this.adesso());
    if (rotta==="/api/admin/versione-minima" || rotta==="/api/versione-minima") return versioneMinima(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/manutenzione-int" && url.hostname==="interno") return rispostaManutenzione(req,this.ctx.storage,this.adesso());
    if (rotta==="/api/admin/manutenzione") return pannelloManutenzione(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/api/admin/tentativi-recupero") return pannelloTentativi(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/api/admin/accessi-admin" || rotta==="/interno/accesso-pannello") return accessi(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/api/admin/modalita-settimana" || rotta==="/api/modalita-settimana") return modalitaSettimana(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/api/admin/enigma-consigliato" || rotta==="/api/enigma-consigliato") return consiglio(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/api/admin/durata-sessioni") return durataSessioni(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/api/admin/silenzio") return pannelloSilenzio(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta==="/api/eventi" || rotta==="/api/admin/eventi") return eventi(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.adesso());
    if (rotta === '/api/admin/bonus-orario') return adminBonus(req,this.ctx.storage,this.env.AFFINITY_TOKEN);
    if (rotta === '/api/caso-settimana') return casoSettimana(req,this.ctx.storage,this.env,this.adesso());
    if (url.pathname === '/api/promemoria-ospite') return promemoriaOspite(req,this.ctx.storage);
    if (rotta === '/api/stagioni') return archivioStagioni(req,this.ctx.storage,this.adesso());
    if (rotta === '/api/novita') return novitaApp(req,this.ctx.storage);
    if (rotta === '/api/consigli-caricamento') return consigliCaricamento(req,this.ctx.storage);
    if (rotta === '/api/admin/limite-amici') return pannello_amici(req,this.ctx.storage,this.env.AFFINITY_TOKEN);
    if (rotta === '/api/admin/limite-club') return pannello_club(req,this.ctx.storage,this.env.AFFINITY_TOKEN);
    if (rotta === '/api/admin/badge') return adminBadge(req,this.ctx.storage,this.env.AFFINITY_TOKEN,this.env);
    if (richiestaSfida(url)) return diretta(req,this.ctx.storage,this.env.AFFINITY_TOKEN);
    const editor = admin.get(rotta), tappa = rotta === '/api/acc/espansione-tappa';
    if (rotta==='/salute') return salute(req,this.ctx.storage,this.env.ARCHIVIO);
    const catalogo = rotta === '/api/acc/espansioni', rimuovi = rotta === '/api/acc/elimina-account';
    if (['/api/admin/errori','/interno/errore6'].includes(rotta)) return registro(req,this.ctx.storage,this.env.AFFINITY_TOKEN);
    if (!editor && !tappa && !catalogo && !rimuovi) return super.fetch(req);
    if (editor && req.method !== editor[0] || tappa && req.method !== 'POST') return no('Metodo non consentito.', 405);
    const sessione = await this.sessione(req);
    if (editor && !sessione?.u.admin) return no('Solo per gli admin.', 403);
    if (!sessione) return no('Accedi di nuovo.', 401);
    const uid = sessione.id, st = this.ctx.storage;
    if (rotta==='/api/gestione/rapporto-monete') return rapportoMonete(st,this.adesso());
    const dalPc = tappa && (await req.clone().json().catch(() => null))?.pc === true;
    if (tappa && !dalPc && (await percorsoUtente(st, uid)).solo.length < 10) return no('Completa prima i dieci enigmi in Solo.', 403);
    if (rimuovi) {
      const r = await super.fetch(req);
      if (r.ok) for (const prefix of ['avv:' + uid + ':', 'avv-premio:' + uid + ':']) {
        for (const [k] of await st.list({ prefix })) await st.delete(k);
      }
      return r;
    }
    if (!this.env.AFFINITY_TOKEN) return no('Servizio espansioni non configurato.', 503);
    if (catalogo) {
      // La verifica del possesso resta nel catalogo originale (inclusi i ritirati).
      const r = await super.fetch(req);
      if (!r.ok) return r;
      const lista = await r.json();
      for (const p of lista.pacchetti) {
        if (!p.racconto) continue;
        if (!p.possiede) {
          if (p.demo) p.demoGiocata = (await progresso(st, uid, p.id)).esplorate.includes(p.demo.id);
          continue;
        }
        const c = await raccolta(this.env, 'espansione-contenuto?id=' + encodeURIComponent(p.id));
        if (!c.ok) return no('Percorso temporaneamente non disponibile.', 503);
        p.avventura = (await c.json()).avventura;
        p.progresso = await progresso(st, uid, p.id);
      }
      return Response.json(lista);
    }
    let b;
    if (req.method === 'POST') {
      try { b = await req.json(); } catch { return no('Progetto JSON non valido.', 400); }
      if (!b || typeof b !== 'object' || Array.isArray(b)) return no('Dati non validi.', 400);
    }
    if (editor) {
      const percorso = req.method === 'GET' ? editor[1] + '?id=' + encodeURIComponent(url.searchParams.get('id') || '') : editor[1];
      return raccolta(this.env, percorso, b ? { ...b, chi: sessione.u.nick } : undefined);
    }
    return registraTappa({ uid, st, ora: this.adesso(), rac: async p => (await raccolta(this.env, p)).json() }, b);
  }
}

export default {
  ...principale,
  async scheduled(event, env, ctx) {
    await principale.scheduled?.(event, env, ctx);
    // ogni giro del cron: al massimo due immagini nuove per i casi Detective (coda a bassa priorità)
    // grafica nuova (eco/grafica_server.js): skin delle feste e copertine dipinte, una volta sola; poi le copertine di Mira
    // (in fila, non insieme: tutte e due scrivono l'indice delle copertine)
    ctx.waitUntil(graficaServer(env).catch((e) => console.log('GRAFICA_SERVER errore', String(e)))
      .then(() => copertineCasi(env)).catch((e) => console.log('COPERTINE_CASI errore', String(e))));
    // temi delle feste della Home (eco/temi_feste.js): si preparano da soli, anche loro in sottofondo
    ctx.waitUntil(cronTemi(env, event.scheduledTime));
  },
  async fetch(req, env, ctx) {
    if (new URL(req.url).pathname==='/api/admin/errori') return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    // Allusive Party (19/12/2026, eco/party.js): serate con TV e telefoni. Prima di osserva/limiti, perché i
    // WebSocket (101) e il giro di stato ogni secondo delle TV non devono passare dai controlli delle altre rotte.
    {
      const pu = new URL(req.url);
      if (pu.pathname.startsWith('/api/party/') && !dominioSecondario(pu.hostname)) return rottaParty(req, env);
      // cindrime.eu/party/12345 (il QR) = la stessa pagina /party/, che legge il codice dall'indirizzo
      if (/^\/party\/(\d{5}|tv)\/?$/.test(pu.pathname) && env.ASSETS) return env.ASSETS.fetch(new Request(new URL('/party/', pu), req));
    }
    return osserva(req,env,ctx,async()=>{
    const url = new URL(req.url);
    const limitePubblico = limitaPubbliche(req);
    if (limitePubblico) return limitePubblico;
    if (req.body) { const errore=await controllaCorpo(req); if (errore) return errore; }
    // domini secondari (cindrime.it/.online/.art/.shop e www.cindrime.eu) → cindrime.eu, stesso percorso.
    // Solo il dominio nudo e www: aehtra.cindrime.eu e mira.cindrime.eu (Mira) arrivano qui
    // inoltrati dal Worker aehtra e NON vanno rinviati (il 301 rompeva accesso e registrazione di Mira).
    if (dominioSecondario(url.hostname)) {
      return Response.redirect('https://cindrime.eu' + url.pathname + url.search, 301);
    }
    if (url.pathname==='/salute') {
      try { return await env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req); }
      catch { return new Response(req.method==='HEAD'?null:JSON.stringify({stato:'degradato',version:1,attivi:[]}),{status:503,headers:{'content-type':'application/json','cache-control':'no-store'}}); }
    }
    const percorso = url.pathname;
    const blocco = await verificaLettura(req,url,env);
    if (blocco instanceof Response) return blocco;
    const limiteEsterno=await verificaEsterne(req,url,env);
    if (limiteEsterno) return limiteEsterno;
    if (percorso.startsWith('/condividi/')) return paginaCondivisione(req, env, percorso);
    const pausa = await verificaAvviso(req,url,env);
    if (pausa) return pausa;
    if (percorso==="/api/admin/posta-programmata") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/velocita-rotte") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/annuncio" || percorso==="/api/admin/annuncio") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/ripristino-regole") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso.startsWith('/condividi/')) return paginaCondivisione(req, env, percorso);
    if (percorso==="/api/admin/archivio-partite" || percorso==="/api/admin/partite-anonime") return env.RACCOLTA.get(env.RACCOLTA.idFromName("principale")).fetch(req);
    if (percorso==="/api/admin/cache/daily") return env.RACCOLTA.get(env.RACCOLTA.idFromName("principale")).fetch(req);
    if (percorso==="/api/admin/cache/eventi" || percorso==="/api/admin/cache/classifica")
      return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/frase-del-giorno") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/limiti-scritture") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/parola-settimana" || percorso==="/api/parola-settimana") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/bentornato") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/registro-regole") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/interruttori") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/versione-minima" || percorso==="/api/versione-minima") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/manutenzione") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/tentativi-recupero") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/accessi-admin") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/modalita-settimana" || percorso==="/api/modalita-settimana") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/enigma-consigliato" || percorso==="/api/enigma-consigliato") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/durata-sessioni") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/admin/silenzio") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso==="/api/eventi" || percorso==="/api/admin/eventi") return env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(req);
    if (percorso === '/api/admin/bonus-orario') return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    if (percorso === '/api/caso-settimana') return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    if (percorso === '/api/admin/badge') return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    if (url.pathname === '/api/promemoria-ospite') return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    if (percorso === '/api/stagioni') return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    if (percorso === '/api/novita') return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    if (percorso === '/api/consigli-caricamento') return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    if (percorso === '/api/admin/limite-amici') return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    if (percorso === '/api/admin/limite-club') return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    if (richiestaSfida(url)) return env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req);
    // Diario di Mira nelle 6 lingue (11/12/2026): le build uscite non dicono la lingua quando lo chiedono,
    // quindi si ricorda (in sottofondo, solo un'impronta dell'indirizzo) la lingua di gioco che l'app usa
    // nelle altre chiamate: partite, account, motori delle lingue. La richiesta si copia prima di inoltrarla.
    if (!blocco && typeof ctx?.waitUntil === 'function' && env.AFFINITY_TOKEN && env.RACCOLTA && (percorso === '/api/fb/eventi' || percorso.startsWith('/api/acc/') || percorso.startsWith('/api/motore/'))) {
      ctx.waitUntil(ricordaLingua(env, req, percorso, env.AFFINITY_TOKEN).catch((e) => console.log('DIARIO_LINGUA_IP', String(e))));
    }
    if (percorso === '/api/affinita/disponibilita') return Response.json({privata:!!taraturaPrivata(env),
      ...(env.R8_CACHE_INTERNA === 'r9-ed-8079056ea689-hh8-v1' ? {cacheSolo:env.R8_CACHE_INTERNA} : {})}, {headers:{'cache-control':'no-store'}});
    if (percorso === '/api/affinita/riga') return percentualiHttp(req,env);
    // archivio delle percentuali per l'app, aggiornabile senza build (eco/archivio_affinita.js)
    if (percorso === '/api/affinita/archivio' || percorso.startsWith('/api/affinita/archivio/')) return archivioHttp(req,env,percorso);
    // punteggi di Mira, uguali nelle 6 lingue (eco/affinita_mira.js)
    if (percorso === '/api/affinita/mira' || percorso.startsWith('/api/affinita/mira/')) return miraHttp(req,env,percorso);
    // motori caldo/freddo delle altre lingue (eco/motore_lingue.js), scaricati dall'app una volta
    if (percorso.startsWith('/api/composti/')) return compostiHttp(req, env, new URL(req.url));
    // tutte le parole che il telefono non ha (eco/parole.js)
    if (percorso.startsWith('/api/parola/')) return parolaHttp(req, env, percorso);
    if (percorso.startsWith('/api/motore/') && req.method === 'GET') return fileMotore(env, percorso);
    // copertine e sfondi dei casi Detective, fatti da Mira (eco/copertine_casi.js)
    if (percorso.startsWith('/api/casi/img/') && req.method === 'GET') return immagineCaso(env, percorso);
    // «Modifica aspetto» dal pannello admin: immagini, scritte, premi, skin e bundle senza nuova build
    const aspetto = percorso === '/api/aspetto' || percorso.startsWith('/api/aspetto/') || /^\/api\/gestione\/(?:aspetto(?:-|$)|studio-)/.test(percorso);
    if (aspetto && percorso.startsWith('/api/aspetto')) return rotteAspetto(req, env, ctx);
    const risposta = aspetto ? await rotteAspetto(req, env, ctx)
      : admin.has(percorso)
      ? await env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(req)
      : await principale.fetch(req, env, ctx);
    if (!/^\/api\/(acc|gestione|aehtra|admin)(?:\/|$)/.test(percorso) &&
        !url.searchParams.has('k') && !req.headers.has('authorization') && !req.headers.has('x-admin')) return risposta;
    const privata = new Response(risposta.body, risposta);
    privata.headers.set('Cache-Control', 'private, no-store');
    privata.headers.set('Referrer-Policy', 'no-referrer');
    privata.headers.set('X-Content-Type-Options', 'nosniff');
    return privata;
    });
  },
};
