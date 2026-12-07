#!/usr/bin/env python3
"""Casi Detective v4: lo SCHEMA LOGICO lo costruisce il programma (sempre corretto), Mira riempie un pezzo alla volta
e ogni pezzo viene provato subito da un investigatore finto.

Schema (colpevole C, innocenti I1, I2, I3 scelti a caso):
  cap 1: F1 (contro I1), F2 (contro I2), V1 (frammento A di I1)
  cap 2: V2 (frammento B di I1: con V1 scagiona I1 e smonta F1), V3 (frammento A di I2), F3 (contro I3)
  cap 3: V4 (frammento B di I2: con V3 scagiona I2 e smonta F2), V5 (frammento A di I3), F4 (seconda pista contro I3)
  cap 4: V6 (frammento B di I3: con V5 scagiona I3 e smonta F3 e F4), V7 (fatto sul movente, senza nomi)
  fine : grande indizio che porta al colpevole.
Ogni frammento da solo non deve scagionare nessuno; la coppia deve scagionare l'innocente giusto e mai il colpevole.
Poi storia, revisione, investigatori e inglese come nella v3.
Uso: python3 detective_v4.py parole_comuni_tutte.json uscita.json "tema"
"""
import json, os, random, re, sys, time, urllib.request
import detective_v3 as v3
from detective_v3 import mira, contiene, pulisci, STRANI, SOGLIA_CIECO

v3.AVANZAMENTO = "detective_v4_avanzamento.json"
CORRENTE = {"log": None}


def salva():
    v3.salva(CORRENTE["log"])


def pulisci_tutto(x):
    if isinstance(x, str):
        return pulisci(x)
    if isinstance(x, list):
        return [pulisci_tutto(i) for i in x]
    if isinstance(x, dict):
        return {k: pulisci_tutto(v) for k, v in x.items()}
    return x

BASE = """Sei un autore di gialli deduttivi per il gioco Allusive (piattaforma Surrexi). Prepara la BASE di un caso (niente indizi ancora).
Tema richiesto: %s
Regole: una vittima (aggredita, derubata o messa fuori gioco, niente violenza esplicita) che NON è tra i sospettati;
4 sospettati con nomi italiani diversi, ruoli diversi, e per ognuno: un'abitudine o un oggetto che lo caratterizza, dove dice di essere stato
all'ora del fatto (alibi dichiarato) e un movente apparente credibile. Cronologia con orari precisi (HH:MM) di quella notte/giornata.
Luoghi concreti del posto (almeno 5, con nome). Italiano corretto, nessuna parola straniera, nessuna persona reale o marchio.
Rispondi SOLO con JSON:
{"titolo":"","ambientazione":"luogo, contesto, giorno e ora","fatto":"cosa è successo, dove e in che fascia oraria",
"vittima":{"nome":"","ruolo":""},"luoghi":[""],"cronologia":[{"orario":"HH:MM","evento":""}],
"sospettati":[{"id":"minuscolo_senza_spazi","nome":"","ruolo":"","descrizione":"aspetto, abitudine, oggetto tipico","alibi_dichiarato":"","movente_apparente":""}]}"""

SEGRETO = """Il colpevole è %s. Decidi il movente vero (proporzionato, credibile) e come ha agito (ora, luogo, modo), coerente con la cronologia.
Il suo alibi dichiarato deve reggere a prima vista ma essere falso. Rispondi SOLO con JSON:
{"movente":"","come_ha_agito":"","perche_alibi_falso":""}"""

COPPIA = """Devi scrivere DUE frammenti di indizio veri che, messi insieme, dimostrano che %s (id %s) NON può essere il colpevole.
Regole:
- Ogni frammento è un fatto concreto e verificabile (orario, traccia, registro, oggetto, testimone senza nome) di massimo 2 frasi.
- Preso DA SOLO, ogni frammento deve sembrare un dettaglio neutro o una coincidenza: non deve scagionare né accusare nessuno.
- INSIEME devono rendere impossibile che %s abbia commesso il fatto (es. il frammento A colloca un oggetto o un mezzo legato a lui
  in un posto a una certa ora; il frammento B mostra che a quell'ora il fatto avveniva altrove; il collegamento con la persona
  si ricava da ruolo, abitudine o oggetto descritti nella scheda).
- Vietati i NOMI dei sospettati e la parola "colpevole". Ruoli e oggetti sì, ma il ruolo da solo non deve bastare.
- Non devono scagionare il colpevole %s e non devono contraddire la cronologia né il segreto del caso.
%s
Esempio di stile (altro caso): A: «Alle 5:40 il carrello elevatore rosso risultava agganciato alla colonnina di ricarica del molo nord.»
B: «Il carrello elevatore rosso si sblocca solo con il badge del responsabile del magazzino, e il furto è avvenuto nella cella frigo tra le 5:30 e le 5:50.»
Rispondi SOLO con JSON: {"A":"","B":"","orario":"fascia","spiegazione":"perché insieme scagionano"}"""

FALSO = """Scrivi una PISTA FALSA contro %s (id %s): un fatto vero in apparenza (testimonianza, traccia, oggetto, comportamento sospetto)
credibile quanto un indizio vero, che fa pensare che sia stato lui/lei. Massimo 2 frasi, senza la parola "colpevole".
Più avanti sarà smontata da questi fatti: %s — quindi deve essere compatibile con la storia finché non si leggono, e poi crollare.
Non deve puntare a nessun altro sospettato. Puoi citare il suo nome.%s
Rispondi SOLO con JSON: {"fatto":"","perche_sembra_vero":"","come_viene_smontata":""}"""

ALIBI = """Scrivi un FALSO ALIBI per %s (id %s), il vero colpevole: un fatto che sembra vero (testimone, registro, scontrino, traccia)
e che fa credere che all'ora del fatto fosse altrove o occupato. Deve essere credibile quanto un indizio vero e coerente con il suo
alibi dichiarato e con la cronologia pubblica. In realtà è falso o frainteso, per il motivo indicato nel segreto del caso: sarà smontato
SOLO dal grande indizio finale. Massimo 2 frasi, senza la parola "colpevole". Puoi citare il suo nome.%s
Rispondi SOLO con JSON: {"fatto":"","perche_sembra_vero":"","come_viene_smontato":""}"""

SUPPORTO = """Scrivi un fatto vero (massimo 2 frasi) legato al movente vero del colpevole, ma senza nomi di sospettati e senza ruoli
che lo identifichino da solo: da solo deve poter riguardare almeno due sospettati. Rispondi SOLO con JSON: {"fatto":""}"""

GRANDE = """Scrivi il GRANDE INDIZIO finale (2-3 frasi): la prova che, unita agli indizi veri, inchioda il colpevole e smonta il suo alibi
dichiarato e il falso alibi indicato (spiega perché quel falso alibi non regge). Qui il nome si può fare. Rispondi SOLO con JSON: {"grande_indizio":"","spiegazione_finale":"ricostruzione completa con orari"}"""

PIANO = """Per ogni capitolo del giallo scrivi titolo (massimo 6 parole) e sintesi (2-3 frasi: dove si svolge, chi si interroga, cosa
si scopre) che faccia emergere in modo naturale ESATTAMENTE gli indizi indicati, nell'ordine. Il colpevole non viene rivelato.
Rispondi SOLO con JSON: {"capitoli":[{"titolo":"","sintesi":""}]}"""

REVISORA_G = """Sei la revisora dei gialli di Allusive. Ricevi ossatura e testi. Controlla SOLO la scrittura (la logica è già verificata):
1) contraddizioni di nomi, orari, luoghi o stato della vittima tra introduzione, capitoli e ossatura; 2) parole inesistenti, refusi,
errori di grammatica; 3) indizi falsi raccontati come fatti certi dal narratore (devono essere testimonianze o tracce, non verità);
4) colpevole rivelato prima della fine; 5) la parola nascosta di ogni capitolo deve comparire una sola volta nel suo capitolo.
Ignora scelte di stile. Per ogni problema indica dove: "introduzione" oppure "capitolo N", e la gravità:
"grave" = il giocatore resterebbe confuso o ingannato in modo scorretto (fatti, nomi, orari o luoghi che si contraddicono,
colpevole rivelato, parola nascosta ripetuta, parola inesistente, frase sgrammaticata);
"lieve" = sinonimi o varianti dello stesso oggetto (scala/scaletta), tempi verbali misti, frasi migliorabili ma corrette.
Rispondi SOLO con JSON: {"ok": true/false, "problemi": [{"dove": "...", "gravita": "grave|lieve", "descrizione": "..."}]}"""

SCAGIONA = """Sei un investigatore rigoroso. Ricevi la scheda del caso (sospettati, luoghi, cronologia pubblica) e alcuni FATTI CERTI.
Basandoti SOLO su questi fatti (e sulla scheda), quali sospettati sono SCAGIONATI CON CERTEZZA? Se nessuno, lista vuota.
Non scagionare per semplice probabilità. Rispondi SOLO con JSON: {"scagionati":["id"],"perche":""}"""

SOSPETTO = """Sei un investigatore. Ricevi la scheda del caso e un indizio. Quanto fa sospettare di ciascun sospettato (0-100)?
Rispondi SOLO con JSON: {"sospetto":{"id":0}}"""


SCEGLI_PAROLA = """Dal testo di questo indizio scegli UNA parola che sarà la parola nascosta del capitolo (il giocatore la indovina
dal contesto). Deve essere: un nome comune concreto al singolare, presente nel testo dell'indizio, chiaro (un solo senso),
non un nome proprio, non un luogo, non un numero, indovinabile da una frase ben costruita. Evita: %s
Dai anche un AIUTO breve (massimo 6 parole) che non contenga la parola né la sua radice.
Rispondi SOLO con JSON: {"parola":"","aiuto":""}"""

CAPITOLO_G = """Scrivi il capitolo %d del giallo in italiano corretto e scorrevole: 7-10 frasi, MASSIMO 2600 caratteri, solo testo
(niente titolo). Fai emergere in modo naturale SOLO questi indizi, senza dire se sono veri o falsi: %s
Il colpevole non va rivelato. Non aggiungere fatti che cambino la logica del caso.
FATTI FISSI da rispettare sempre: %s
PAROLA NASCOSTA: usa la parola «%s» ESATTAMENTE UNA VOLTA, nella frase dell'indizio, in un contesto che permetta di indovinarla;
non usare mai altrove la stessa parola, il suo plurale o parole della stessa radice.
Usa solo parole italiane vere e comuni. Nomi dei personaggi sempre uguali. Rispondi solo con il testo del capitolo."""

INTRO_G = """Scrivi l'introduzione del giallo (4-6 frasi, MASSIMO 750 caratteri) in italiano corretto: luogo, momento, cosa è successo
alla vittima, i sospettati con il loro ruolo. Non rivelare nulla sul colpevole e nessun indizio.
FATTI FISSI da rispettare sempre: %s
Usa solo parole italiane vere e comuni. Rispondi solo con il testo."""

SCRIVI_CORTO = """Accorcia questo testo sotto i %d caratteri senza togliere fatti, indizi, nomi né la parola «%s» se presente.
Rispondi solo con il testo."""

LESSICO = set()
INGLESE = set()
GIOCO = set()

VERIFICA_PAROLE = """Queste parole compaiono in un testo italiano. Quali NON sono parole italiane corrette (inventate, storpiate,
con accento sbagliato, oppure parole inglesi o di altre lingue)? Le parole italiane vere ma rare (es. «farista», «svenne») vanno bene.
Rispondi SOLO con JSON: {"sbagliate": ["..."]}"""


def carica_lessico():
    if LESSICO:
        return
    for f in ("vocabolario_gioco.txt", "vocabolario_leipzig_it.txt", "lessico_ita.txt"):
        try:
            LESSICO.update(w.strip().lower() for w in open(f) if w.strip())
        except OSError:
            pass
    try:
        INGLESE.update(w.strip().lower() for w in open("lessico_eng.txt") if w.strip())
    except OSError:
        pass
    INGLESE.difference_update(LESSICO)
    try:
        GIOCO.update(w.strip().lower() for w in open("vocabolario_gioco.txt") if w.strip())
    except OSError:
        pass


def forma_verbale_nota(lw):
    """«compareva», «staccò»: forme di verbi il cui infinito è nel lessico."""
    for fine in ("avano", "evano", "ivano", "arono", "erono", "irono", "ava", "eva", "iva", "ato", "ata", "ati", "ate",
                 "ito", "ita", "iti", "ite", "uto", "uta", "ò", "ì", "è"):
        if lw.endswith(fine) and len(lw) > len(fine) + 2:
            radice = lw[: -len(fine)]
            if any(radice + inf in LESSICO for inf in ("are", "ere", "ire")):
                return True
    return False


def candidati(testo):
    out = []
    for m in re.finditer(r"[A-Za-zÀ-ÿ]+", testo):
        w = m.group(0)
        if w[0].isupper() or len(w) < 4:
            continue
        lw = w.lower()
        if lw not in LESSICO and lw not in out and not forma_verbale_nota(lw):
            out.append(lw)
    return out


def parole_strane(testo):
    """Parole che non esistono (es. «scalinicida») o inglesi: il lessico propone i sospetti, Mira decide."""
    c = candidati(testo)
    if not c:
        return []
    r1 = mira(VERIFICA_PAROLE, ", ".join(c), pensa=True).get("sbagliate", []) or []
    s1 = [w.lower() for w in r1 if isinstance(w, str) and w.lower() in c]
    if not s1:
        return []
    r2 = mira(VERIFICA_PAROLE, ", ".join(s1), pensa=True).get("sbagliate", []) or []
    s2 = {w.lower() for w in r2 if isinstance(w, str)}
    return [w for w in s1 if w in s2]    # «inventata» solo se Mira lo dice due volte


def frase_buona(prima, dopo):
    """Una correzione si accetta solo se è una frase italiana di lunghezza simile, senza inglese né caratteri strani."""
    if not dopo or STRANI.search(dopo) or not (0.6 <= len(dopo) / max(1, len(prima)) <= 1.6):
        return False
    inglesi = [w for w in re.findall(r"[a-z]+", dopo.lower()) if w in INGLESE and len(w) > 3]
    return len(inglesi) < 2


def varianti(parola):
    r = parola[:-1] if parola[-1:] in "aeio" else parola
    return {parola, r + "a", r + "e", r + "i", r + "o", r + "he", r + "hi", parola + "s"} - {""}


def conta(testo, parola):
    t = testo.lower()
    esatte = len(re.findall(r"(?<![\wÀ-ÿ])" + re.escape(parola.lower()) + r"(?![\wÀ-ÿ])", t))
    altre = sum(len(re.findall(r"(?<![\wÀ-ÿ])" + re.escape(v) + r"(?![\wÀ-ÿ])", t)) for v in varianti(parola.lower()) if v != parola.lower())
    return esatte, altre


def metti_buco(testo, parola):
    return re.sub(r"(?<![\wÀ-ÿ])" + re.escape(parola) + r"(?![\wÀ-ÿ])", "___", testo, count=1, flags=re.I)


TOGLI_PAROLA = """In questa frase sostituisci la parola «%s» (e ogni sua forma) con un sinonimo, un pronome o una perifrasi naturale,
senza cambiare nient'altro e senza aggiungere informazioni. Rispondi solo con la frase corretta."""


def una_sola_volta(testo, parola, indizi, rec, dove):
    """Se la parola nascosta compare più volte, la lascia solo nella frase più vicina agli indizi del capitolo."""
    if not parola or conta(testo, parola) == (1, 0):
        return testo
    frasi = re.split(r"(?<=[.!?…])\s+", testo)
    con = [f for f in frasi if sum(conta(f, parola)) > 0]
    if not con:
        return testo
    def vicinanza(f):
        pf = set(re.findall(r"[a-zà-ÿ]{4,}", f.lower()))
        return max((len(pf & set(re.findall(r"[a-zà-ÿ]{4,}", i.lower()))) for i in indizi), default=0)
    chiave = max(con, key=vicinanza)
    for f in con:
        if f == chiave:
            continue
        for _ in range(2):
            nuova = mira(TOGLI_PAROLA % parola, f, testo=True).strip()
            if sum(conta(nuova, parola)) == 0 and frase_buona(f, nuova):
                testo = testo.replace(f, nuova, 1)
                break
    if conta(chiave, parola)[0] > 1 or conta(chiave, parola)[1] > 0:
        rec.setdefault("parola_ripetuta", []).append({"dove": dove, "frase": chiave})
    rec.setdefault("parola_unica", []).append({"dove": dove, "esito": list(conta(testo, parola))})
    return testo


def rifinisci_ossatura(o, rec):
    """I testi «fissi» (indizi, grande indizio, movente, ruoli) li vede anche il giocatore: correzioni minime anche lì."""
    for v in o.get("indizi_veri", []) + o.get("indizi_falsi", []):
        v["fatto"] = rifinisci(v["fatto"], rec, "indizio " + v.get("id", ""))
    if o.get("falso_alibi"):
        o["falso_alibi"]["fatto"] = rifinisci(o["falso_alibi"]["fatto"], rec, "indizio F5")
    for k in ("grande_indizio", "movente", "spiegazione_finale", "ambientazione"):
        if o.get(k):
            o[k] = rifinisci(o[k], rec, k)
    for sosp in o.get("sospettati", []):
        sosp["ruolo"] = rifinisci(sosp.get("ruolo", ""), rec, "ruolo " + sosp.get("id", ""))
    if rec.get("base"):
        for sosp in rec["base"].get("sospettati", []):
            for k in ("ruolo", "descrizione", "alibi_dichiarato", "movente_apparente"):
                if sosp.get(k):
                    sosp[k] = rifinisci(sosp[k], rec, "%s %s" % (k, sosp.get("id", "")))
    return o


def ripara_parole(testo, rec, dove):
    strane = parole_strane(testo)
    if not strane:
        return testo
    rec.setdefault("parole_inesistenti", []).append({"dove": dove, "parole": strane})
    for frase in re.split(r"(?<=[.!?…])\s+", testo):
        sbagliate = [w for w in strane if re.search(r"(?i)(?<![\wÀ-ÿ])" + re.escape(w) + r"(?![\wÀ-ÿ])", frase)]
        if not sbagliate:
            continue
        for _ in range(2):
            nuova = mira(v3.CORREGGI_FRASE % ("parole inesistenti, sbagliate o non italiane: " + ", ".join(sbagliate)), frase, testo=True).strip()
            if frase_buona(frase, nuova):
                testo = testo.replace(frase, nuova)
                break
    return testo


CORREZIONI = """Sei una correttrice di bozze italiana molto precisa. Trova SOLO errori veri: accordi sbagliati (genere, numero,
articoli, preposizioni articolate), participi, verbi sbagliati, parole storpiate o inesistenti, parole di altre lingue.
Non toccare lo stile, i nomi propri, la punteggiatura né le scelte di parole corrette.
Per ogni errore copia ESATTAMENTE il pezzo sbagliato (2-6 parole, identico al testo) e scrivi il pezzo corretto.
Se non ci sono errori restituisci una lista vuota.
Rispondi SOLO con JSON: {"correzioni": [{"sbagliato": "", "giusto": ""}]}"""


VELOCE = os.environ.get("VELOCE") == "1"  # Andrei 7/12: casi in 15-25 minuti (meno giri, capitoli in parallelo)


def rifinisci(testo, rec, dove, parola=""):
    """Correzioni minime: si sostituisce solo il pezzo sbagliato, mai la frase intera (così non si creano errori nuovi)."""
    for giro in range(1 if VELOCE else 3):
        r = mira(CORREZIONI, testo, pensa=not VELOCE).get("correzioni", []) or []
        fatte = []
        for c in r:
            a, b = str(c.get("sbagliato", "")), str(c.get("giusto", ""))
            if not a or not b or a == b or testo.count(a) != 1 or len(b.split()) > len(a.split()) + 3:
                continue
            if STRANI.search(b) or (parola and conta(b, parola)[0] + conta(b, parola)[1] > 0):
                continue
            testo = testo.replace(a, b)
            fatte.append([a, b])
        rec.setdefault("rifinitura", []).append({"dove": dove, "giro": giro + 1, "correzioni": fatte})
        if not fatte:
            break
    return testo


def scheda_pubblica(b):
    return {"fatto": b["fatto"], "luoghi": b.get("luoghi"), "cronologia": b.get("cronologia"),
            "sospettati": [{k: s.get(k) for k in ("id", "nome", "ruolo", "descrizione", "alibi_dichiarato")} for s in b["sospettati"]]}


def scagionati(b, fatti):
    r = mira(SCAGIONA, json.dumps({"scheda": scheda_pubblica(b), "fatti_certi": fatti}, ensure_ascii=False), pensa=True)
    return set(r.get("scagionati") or []), r.get("perche", "")


def nomi_in(testo, b):
    return [s["nome"] for s in b["sospettati"] if any(p in testo for p in s["nome"].split() if len(p) > 2)]


def fai_coppia(b, segreto, inn, colp, rec):
    nota = ""
    for t in range(4):
        s_inn = next(s for s in b["sospettati"] if s["id"] == inn)
        s_col = next(s for s in b["sospettati"] if s["id"] == colp)
        c = mira(COPPIA % (s_inn["nome"], inn, s_inn["nome"], s_col["nome"], nota),
                 json.dumps({"scheda": b, "segreto": segreto}, ensure_ascii=False), pensa=True)
        A, B = pulisci(c.get("A", "")), pulisci(c.get("B", ""))
        prob = [f"il frammento contiene il nome {n}" for n in nomi_in(A + " " + B, b)]
        prob += ["caratteri non latini"] if STRANI.search(A + B) else []
        prova = {}
        if not prob:
            sa, _ = scagionati(b, [A])
            sb, _ = scagionati(b, [B])
            sab, perche = scagionati(b, [A, B])
            prova = {"solo_A": sorted(sa), "solo_B": sorted(sb), "insieme": sorted(sab), "perche": perche}
            if sa:
                prob.append("il frammento A da solo scagiona già qualcuno: rendilo più neutro")
            if sb:
                prob.append("il frammento B da solo scagiona già qualcuno: rendilo più neutro")
            if inn not in sab:
                prob.append(f"insieme i due frammenti NON scagionano {s_inn['nome']}: il collegamento deve essere certo")
            if colp in sab:
                prob.append("i frammenti scagionano il colpevole: non devono riguardarlo")
        rec.setdefault("coppie", {}).setdefault(inn, []).append({"A": A, "B": B, "prova": prova, "problemi": prob})
        salva()
        if not prob:
            return A, B, c.get("orario", "")
        nota = "ATTENZIONE, versione precedente scartata: " + "; ".join(prob) + "\nVersione precedente: A: " + A + " B: " + B
    return None


def fai_falso(b, bersaglio, smontato_da, rec):
    nota = ""
    s = next(x for x in b["sospettati"] if x["id"] == bersaglio)
    for t in range(3):
        f = mira(FALSO % (s["nome"], bersaglio, " / ".join(smontato_da), nota), json.dumps(scheda_pubblica(b), ensure_ascii=False))
        testo = pulisci(f.get("fatto", ""))
        grezzo = mira(SOSPETTO, json.dumps({"scheda": scheda_pubblica(b), "indizio": testo}, ensure_ascii=False)).get("sospetto", {}) or {}
        sosp = {}
        for k, v in (grezzo.items() if isinstance(grezzo, dict) else []):
            try:
                sosp[k] = float(str(v).strip().rstrip("%"))
            except ValueError:
                sosp[k] = 0
        top = max(sosp, key=lambda k: sosp.get(k) or 0) if sosp else None
        prob = [] if (top == bersaglio and (sosp.get(bersaglio) or 0) >= 50) else ["la pista non fa sospettare abbastanza di %s (%s)" % (s["nome"], sosp)]
        prob += ["caratteri non latini"] if STRANI.search(testo) else []
        rec.setdefault("falsi_prove", []).append({"bersaglio": bersaglio, "fatto": testo, "sospetto": sosp, "problemi": prob})
        if not prob:
            return testo
        nota = "\nVersione precedente scartata: " + "; ".join(prob) + " — " + testo
    return testo  # la migliore disponibile: lo decide poi la prova finale


def fai_alibi(b, segreto, colp, rec):
    nota = ""
    s = next(x for x in b["sospettati"] if x["id"] == colp)
    testo, come = "", ""
    for t in range(3):
        f = mira(ALIBI % (s["nome"], colp, nota), json.dumps({"scheda": b, "segreto": segreto}, ensure_ascii=False), pensa=True)
        testo, come = pulisci(f.get("fatto", "")), f.get("come_viene_smontato", "")
        sc, perche = scagionati(b, [testo])
        prob = [] if colp in sc else ["il falso alibi non convince: deve sembrare che %s fosse davvero altrove" % s["nome"]]
        prob += ["caratteri non latini"] if STRANI.search(testo) else []
        rec.setdefault("alibi_prove", []).append({"fatto": testo, "scagionati": sorted(sc), "problemi": prob})
        salva()
        if not prob:
            break
        nota = "\nVersione precedente scartata: " + "; ".join(prob) + " — " + testo
    return testo, come


def ossatura(tema, rec, prima=None):
    if prima and prima.get("base") and prima.get("segreto") and prima.get("colpevole_id"):
        return ossatura_da(prima["base"], prima["segreto"], prima["colpevole_id"], rec, prima.get("coppie", {}))
    b = pulisci_tutto(mira(BASE % tema, "Prepara la base del caso.", pensa=True))
    rec["base"] = b
    ids = [s.get("id") for s in b.get("sospettati", [])]
    if len(set(ids)) != 4 or len({s.get("nome") for s in b["sospettati"]}) != 4:
        return None, ["base non valida: servono 4 sospettati con id diversi"]
    vit = b.get("vittima", {}).get("nome", "")
    if vit and any(vit.split()[-1] in s["nome"] for s in b["sospettati"]):
        return None, ["la vittima è tra i sospettati"]
    colp = random.choice(ids)
    inn = [i for i in ids if i != colp]
    random.shuffle(inn)
    nome_c = next(s["nome"] for s in b["sospettati"] if s["id"] == colp)
    segreto = pulisci_tutto(mira(SEGRETO % nome_c, json.dumps(b, ensure_ascii=False), pensa=True))
    return ossatura_da(b, segreto, colp, rec, {})


def testi(o):
    t = v3.testi_indizi(o)
    if o.get("falso_alibi"):
        t["F5"] = o["falso_alibi"]["fatto"]
    return t


def ossatura_da(b, segreto, colp, rec, gia):
    rec["base"], rec["segreto"], rec["colpevole_id"] = b, segreto, colp
    ids = [s["id"] for s in b["sospettati"]]
    inn = [i for i in ids if i != colp]
    buone = {i: v[-1] for i, v in gia.items() if v and not v[-1].get("problemi")}
    inn.sort(key=lambda i: (i not in buone, random.random()))
    salva()
    coppie = []
    for i in inn:
        if i in buone:
            rec.setdefault("coppie", {})[i] = gia[i]
            coppie.append((buone[i]["A"], buone[i]["B"], ""))
            continue
        c = fai_coppia(b, segreto, i, colp, rec)
        if not c:
            return None, [f"impossibile costruire i frammenti per {i}"]
        coppie.append(c)
    (v1, v2, o1), (v3_, v4, o2), (v5, v6, o3) = coppie
    f1 = fai_falso(b, inn[0], [v1, v2], rec)
    f2 = fai_falso(b, inn[1], [v3_, v4], rec)
    f3 = fai_falso(b, inn[2], [v5, v6], rec)
    f4 = fai_falso(b, inn[2], [v5, v6], rec)
    f5, come5 = fai_alibi(b, segreto, colp, rec)
    sup = ""
    for _ in range(3):
        sup = pulisci(mira(SUPPORTO, json.dumps({"scheda": b, "segreto": segreto}, ensure_ascii=False)).get("fatto", ""))
        if not nomi_in(sup, b):
            break
    o = {"titolo": b["titolo"], "ambientazione": b["ambientazione"], "vittima": b["vittima"],
         "sospettati": [{k: s[k] for k in ("id", "nome", "ruolo", "descrizione")} for s in b["sospettati"]],
         "colpevole_id": colp, "movente": segreto.get("movente", ""),
         "indizi_veri": [
             {"id": "V1", "orario": o1, "fatto": v1, "si_incrocia_con": ["V2"], "esclude_ids": [inn[0]], "deduzione": ""},
             {"id": "V2", "orario": o1, "fatto": v2, "si_incrocia_con": ["V1"], "esclude_ids": [inn[0]], "deduzione": ""},
             {"id": "V3", "orario": o2, "fatto": v3_, "si_incrocia_con": ["V4"], "esclude_ids": [inn[1]], "deduzione": ""},
             {"id": "V4", "orario": o2, "fatto": v4, "si_incrocia_con": ["V3"], "esclude_ids": [inn[1]], "deduzione": ""},
             {"id": "V5", "orario": o3, "fatto": v5, "si_incrocia_con": ["V6"], "esclude_ids": [inn[2]], "deduzione": ""},
             {"id": "V6", "orario": o3, "fatto": v6, "si_incrocia_con": ["V5"], "esclude_ids": [inn[2]], "deduzione": ""},
             {"id": "V7", "orario": "", "fatto": sup, "si_incrocia_con": [], "esclude_ids": [], "deduzione": "movente"}],
         "indizi_falsi": [
             {"id": "F1", "fatto": f1, "punta_a_id": inn[0], "smentito_da": "V2"},
             {"id": "F2", "fatto": f2, "punta_a_id": inn[1], "smentito_da": "V4"},
             {"id": "F3", "fatto": f3, "punta_a_id": inn[2], "smentito_da": "V6"},
             {"id": "F4", "fatto": f4, "punta_a_id": inn[2], "smentito_da": "V6"}],
         "falso_alibi": {"id": "F5", "fatto": f5, "scagiona_id": colp, "smentito_da": "grande_indizio", "come": come5},
         "capitoli": [{"numero": 1, "indizi": ["F1", "F2", "V1"]}, {"numero": 2, "indizi": ["V2", "V3", "F3", "F5"]},
                      {"numero": 3, "indizi": ["V4", "V5", "F4"]}, {"numero": 4, "indizi": ["V6", "V7"]}]}
    g = mira(GRANDE, json.dumps({"ossatura": o, "segreto": segreto, "cronologia": b.get("cronologia"), "falso_alibi_da_smontare": o["falso_alibi"]}, ensure_ascii=False), pensa=True)
    o["grande_indizio"] = pulisci(g.get("grande_indizio", ""))
    o["spiegazione_finale"] = pulisci(g.get("spiegazione_finale", ""))
    ti = testi(o)
    piano = mira(PIANO, json.dumps({"base": b, "capitoli": [[ti[i] for i in c["indizi"]] for c in o["capitoli"]]}, ensure_ascii=False)).get("capitoli", [])
    for c, p in zip(o["capitoli"], piano + [{}] * 4):
        c["titolo"], c["sintesi"] = pulisci(p.get("titolo", "")), pulisci(p.get("sintesi", ""))
    # le moventi «falsi» sono quelli apparenti degli innocenti
    o["moventi_apparenti"] = {s["id"]: s.get("movente_apparente", "") for s in b["sospettati"]}
    o["luoghi"], o["cronologia"] = b.get("luoghi"), b.get("cronologia")
    copia = json.loads(json.dumps(o))
    for c in copia["capitoli"]:
        c["indizi"] = [i for i in c["indizi"] if i != "F5"]
    prob = v3.controlla_ossatura(copia)
    if not o["falso_alibi"]["fatto"] or nomi_in(o["falso_alibi"]["fatto"], b) != [v3.nome_di(o, colp)]:
        prob.append("il falso alibi deve nominare solo il colpevole")
    return o, prob


def un_caso(tema, parole, buone):
    log = {"tema": tema, "tentativi": []}
    CORRENTE["log"] = log
    for tentativo in range(int(os.environ.get("TENTATIVI", "2"))):
        t0 = time.time()
        rec = {"tempi": {}}
        log["tentativi"].append(rec)
        prima = None
        if tentativo == 0 and os.environ.get("RIPRENDI"):
            try:
                prima = json.load(open(os.environ["RIPRENDI"]))["tentativi"][-1]
            except Exception:
                prima = None
        if prima and prima.get("ossatura") and not prima.get("problemi_ossatura") and os.environ.get("RIPRENDI_STORIA") == "1":
            for k in ("base", "segreto", "colpevole_id", "coppie", "falsi_prove", "alibi_prove", "prova_difficolta_ossatura"):
                if k in prima:
                    rec[k] = prima[k]
            o, prob = prima["ossatura"], []
        else:
            o, prob = ossatura(tema, rec, prima)
        rec["tempi"]["ossatura"] = round(time.time() - t0)
        rec["ossatura"], rec["problemi_ossatura"] = o, prob
        if o and not prob and not rec.get("prova_difficolta_ossatura"):
            ind = list(testi(o).values())
            random.shuffle(ind)
            rec["prova_difficolta_ossatura"] = mira(v3.INV_OSS, json.dumps({"sospettati": o["sospettati"], "indizi": ind}, ensure_ascii=False), pensa=True)
        salva()
        if prob or not o:
            continue
        o["tema"] = tema
        esito = storia(o, parole, buone, rec, t0)
        if esito and os.environ.get("INVIA") == "1":
            try:
                rec["invio"] = invia(rec["caso_gioco"])
            except Exception as ex:
                rec["invio"] = {"errore": repr(ex)}
        salva()
        if esito:
            log["esito"] = esito
            return log
    log["esito"] = "scartato"
    return log


def storia(o, parole, buone, rec, t0):
    """Parole nascoste prese dagli indizi, introduzione, capitoli con lo spazio ___, revisora, investigatori."""
    carica_lessico()
    o = rifinisci_ossatura(o, rec)
    rec["ossatura_rifinita"] = True
    ti = testi(o)
    vit = o["vittima"]
    fissi = "; ".join([rec["base"].get("fatto", ""), "vittima: %s (%s)" % (vit.get("nome"), vit.get("ruolo")),
                       "cronologia pubblica: " + "; ".join("%s %s" % (c.get("orario"), c.get("evento")) for c in (rec["base"].get("cronologia") or [])[:10])])
    pw, aiuti = [], []
    for k, cap in enumerate(o["capitoli"]):
        veri = [ti[i] for i in cap["indizi"] if i.startswith("V")] or [ti[i] for i in cap["indizi"]]
        scelta, w = {}, ""
        for _ in range(3):
            scelta = mira(SCEGLI_PAROLA % (", ".join(x for x in pw if x) or "nessuna"), veri[0] if len(veri) == 1 else " / ".join(veri))
            w = str(scelta.get("parola", "")).strip().lower()
            if w and w not in pw and w in GIOCO and conta(" ".join(veri), w)[0] >= 1 and not contiene(scelta.get("aiuto", ""), w, []):
                break
            w = ""
        # senza una parola valida il capitolo si legge subito (il gioco lo prevede: parola null)
        pw.append(w)
        aiuti.append(pulisci(str(scelta.get("aiuto", ""))) if w else "")
    rec["parole"], rec["aiuti"] = pw, aiuti
    intro = ""
    for _ in range(3):
        intro = pulisci(mira(INTRO_G % fissi, json.dumps({k: o[k] for k in ("titolo", "ambientazione", "vittima", "sospettati")}, ensure_ascii=False), testo=True))
        if len(intro) > 800:
            intro = mira(SCRIVI_CORTO % (760, ""), intro, testo=True)
        if len(intro) <= 800:
            break
    intro = rifinisci(ripara_parole(intro, rec, "introduzione"), rec, "introduzione")
    def scrivi_capitolo(n, cap, capitoli):
        elenco_ind = "; ".join(ti[i] for i in cap["indizi"])
        testo, nota = "", ""
        for _ in range(3):
            testo = mira((CAPITOLO_G % (n, elenco_ind, fissi, pw[n - 1]) if pw[n - 1] else (CAPITOLO_G % (n, elenco_ind, fissi, "-")).split("PAROLA NASCOSTA")[0]) + nota,
                         json.dumps({"ossatura": {k: v for k, v in o.items() if k not in ("colpevole_id", "movente", "spiegazione_finale", "grande_indizio")},
                                     "capitolo": cap, "capitoli_precedenti": capitoli}, ensure_ascii=False), testo=True)
            testo = pulisci(testo)
            if len(testo) > 2900:
                testo = mira(SCRIVI_CORTO % (2700, pw[n - 1]), testo, testo=True)
            es, altre = conta(testo, pw[n - 1]) if pw[n - 1] else (1, 0)
            if es == 1 and altre == 0 and len(testo) <= 3000:
                break
            nota = "\nATTENZIONE: nella versione precedente la parola «%s» compariva %d volte (più %d forme simili) e il testo era lungo %d caratteri." % (pw[n - 1], es, altre, len(testo))
        testo = rifinisci(ripara_parole(testo, rec, "capitolo %d" % n), rec, "capitolo %d" % n, pw[n - 1])
        return una_sola_volta(testo, pw[n - 1], [ti[i] for i in cap["indizi"]], rec, "capitolo %d" % n)

    capitoli = []
    if VELOCE:
        from concurrent.futures import ThreadPoolExecutor
        with ThreadPoolExecutor(3) as ex:
            capitoli = list(ex.map(lambda nc: scrivi_capitolo(nc[0], nc[1], []), enumerate(o["capitoli"], 1)))
    else:
        for n, cap in enumerate(o["capitoli"], 1):
            capitoli.append(scrivi_capitolo(n, cap, capitoli))
    rec["tempi"]["storia"] = round(time.time() - t0)
    salva()
    GIRI = 2 if VELOCE else 4
    for giro in range(GIRI):
        rev = mira(REVISORA_G, json.dumps({"ossatura": o, "parole_nascoste": pw, "introduzione": intro, "capitoli": capitoli}, ensure_ascii=False), pensa=True)
        rec[f"revisione_{giro + 1}"] = rev
        gravi = [p for p in rev.get("problemi", []) if str(p.get("gravita", "grave")).lower() != "lieve"]
        if not gravi or giro == GIRI - 1:
            break  # il 4° giro è solo il giudizio finale sul testo corretto
        for dove in {str(p.get("dove")) for p in gravi}:
            desc = "; ".join(p.get("descrizione", "") for p in gravi if str(p.get("dove")) == dove)
            if dove.lower().startswith("intro"):
                nuova = rifinisci(ripara_parole(pulisci(mira(v3.CORREGGI % desc, intro, testo=True)), rec, dove), rec, dove)
                if len(nuova) <= 800:
                    intro = nuova
            elif re.sub(r"\D", "", dove) and 1 <= int(re.sub(r"\D", "", dove)[:1]) <= 4:
                k = int(re.sub(r"\D", "", dove)[:1]) - 1
                nuovo = rifinisci(ripara_parole(pulisci(mira(v3.CORREGGI % desc + "\nLa parola «%s» deve restare esattamente una volta." % pw[k], capitoli[k], testo=True)), rec, dove), rec, dove, pw[k])
                nuovo = una_sola_volta(nuovo, pw[k], [ti[i] for i in o["capitoli"][k]["indizi"]], rec, dove)
                if (not pw[k] or conta(nuovo, pw[k]) == (1, 0)) and len(nuovo) <= 3000:
                    capitoli[k] = nuovo
    for _ in range(2):
        if len(intro) <= 800:
            break
        corta = mira(SCRIVI_CORTO % (740, ""), intro, testo=True).strip()
        if corta and len(corta) < len(intro) and not STRANI.search(corta):
            intro = corta
    rec["tempi"]["revisione"] = round(time.time() - t0)
    ultima = rev  # giudica l'ultima revisione fatta (prima si guardava sempre la 2ª)
    # i problemi «ossatura» qui non si riscrivono: la logica è garantita dal programma; si registrano.
    # Bloccano solo i problemi gravi: quelli lievi restano annotati per chi approva nel pannello.
    # Mira a volte scrive "ok": true ma elenca problemi gravi: contano i problemi, non il sì
    rev_ok = not [p for p in ultima.get("problemi", []) if str(p.get("dove")).lower() != "ossatura"
                                      and str(p.get("gravita", "grave")).lower() != "lieve"]
    nome_c = v3.nome_di(o, o["colpevole_id"])
    base = {"introduzione": intro, "capitoli": capitoli, "sospettati": o["sospettati"]}
    veri = [ti[v["id"]] for v in o["indizi_veri"]]
    tutti = list(ti.values())
    random.shuffle(tutti)
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(2) as ex:
        fa = ex.submit(mira, v3.INV_A, json.dumps(dict(base, indizi_certi=veri, grande_indizio=o["grande_indizio"]), ensure_ascii=False), True)
        fb = ex.submit(mira, v3.INV_B, json.dumps(dict(base, indizi=tutti), ensure_ascii=False), True)
        a, b = fa.result(), fb.result()
    rec["investigatore_A"] = dict(a, giusto=a.get("colpevole") == nome_c)
    rec["investigatore_cieco"] = dict(b, troppo_facile=b.get("colpevole") == nome_c and (b.get("sicurezza") or 0) > SOGLIA_CIECO)
    rec["controlli_auto"] = [f"capitolo {k + 1}: la parola «{pw[k]}» non compare esattamente una volta" for k in range(4) if pw[k] and conta(capitoli[k], pw[k]) != (1, 0)]
    rec["controlli_auto"] += [f"capitolo {k + 1}: parola «{pw[k]}» sconosciuta al gioco" for k in range(4) if pw[k] and pw[k] not in GIOCO]
    rec["controlli_auto"] += ["più di un capitolo senza parola nascosta"] if sum(1 for w in pw if not w) > 1 else []
    rec["controlli_auto"] += ["caratteri non latini nel testo"] if STRANI.search(intro + "".join(capitoli)) else []
    finali = parole_strane(intro + " " + " ".join(capitoli))
    rec["controlli_auto"] += ["parole inesistenti: " + ", ".join(finali)] if finali else []
    rec["controlli_auto"] += ["introduzione troppo lunga"] if len(intro) > 800 else []
    rec["controlli_auto"] += [f"capitolo {k + 1} troppo lungo" for k in range(4) if len(capitoli[k]) > 3000]
    rec["caso_gioco"] = formato_gioco(o, rec, intro, capitoli, pw, aiuti)
    rec["caso_it"] = {"ossatura": o, "parole": pw, "introduzione": intro, "capitoli": capitoli}
    rec["tempi"]["investigatori"] = round(time.time() - t0)
    promosso = rev_ok and rec["investigatore_A"]["giusto"] and not rec["investigatore_cieco"]["troppo_facile"] and not rec["controlli_auto"]
    rec["promosso_it"] = bool(promosso)
    return "promosso in italiano" if promosso else None


def formato_gioco(o, rec, intro, capitoli, pw, aiuti):
    """Il caso nel formato di /api/casi (Raccolta.pulisciCaso): spazio ___ al posto della parola nascosta."""
    ti = testi(o)
    vero = {v["id"] for v in o["indizi_veri"]}
    nomi = {s["id"]: s["nome"] for s in o["sospettati"]}
    innocenti = [s for s in rec["base"]["sospettati"] if s["id"] != o["colpevole_id"]]
    return {"titolo": o["titolo"][:80], "intro": intro, "tema": o.get("tema", "")[:60],
            "sospettati": [{"nome": s["nome"], "ruolo": s["ruolo"][:80]} for s in o["sospettati"]],
            "colpevole": nomi[o["colpevole_id"]], "movente": o["movente"][:300],
            "moventiFalsi": [s.get("movente_apparente", "")[:300] for s in innocenti][:2],
            "capitoli": [{"testo": metti_buco(capitoli[k], pw[k]) if pw[k] else capitoli[k], "parola": pw[k] or None, "aiuto": aiuti[k],
                          "indizi": [{"testo": ti[i][:300], "vero": i in vero} for i in cap["indizi"]]} for k, cap in enumerate(o["capitoli"])],
            "finale": o.get("grande_indizio", "")[:500],
            "verifica": {"risposta": rec["investigatore_A"].get("colpevole", ""), "giusta": bool(rec["investigatore_A"].get("giusto"))}}


def invia(caso):
    """Manda un caso promosso nella coda «da approvare» del gioco (solo con INVIA=1)."""
    import urllib.parse
    url = "https://affinity.sascau1607.workers.dev/api/casi?k=" + urllib.parse.quote(os.environ["AFFINITY_TOKEN"])
    req = urllib.request.Request(url, data=json.dumps([caso]).encode(), method="POST",
                                 headers={"content-type": "application/json", "User-Agent": "AllusivePod/1.0"})
    return json.load(urllib.request.urlopen(req, timeout=30))


def main():
    parole = json.load(open(sys.argv[1]))
    uscita, temi = sys.argv[2], sys.argv[3:]
    buone = [k for k, v in parole.items() if not v.get("errore") and v.get("internazionale")]
    risultati = []
    for tema in temi:
        try:
            risultati.append(un_caso(tema, parole, buone))
        except Exception as ex:
            import traceback
            risultati.append({"tema": tema, "errore": repr(ex), "traccia": traceback.format_exc()})
        json.dump(risultati, open(uscita, "w"), ensure_ascii=False, indent=1, default=str)
    open(uscita + ".fatto", "w").write("ok")


if __name__ == "__main__":
    main()
