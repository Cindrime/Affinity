#!/usr/bin/env python3
"""Enigmi v2 di Allusive: scheda madre italiana + 6 lingue, controlli e correzioni mirate.

Per ogni parola:
 1. Mira scrive la scheda madre in italiano: 5 fatti universali sulla scala di rivelazione
    (indizio 1 -> almeno 20 risposte possibili, 2 -> almeno 10, 3 -> 3-5, 4 -> al massimo 2, 5 -> una sola).
 2. Controlli sulla madre: automatici + revisora dei fatti (ragionamento acceso) + giocatore finto.
 3. Resa in EN, ES, PT, FR, DE (stesso ordine e contenuto).
 4. Controlli in ogni lingua: automatici + giocatore finto + equivalenza con la madre (ritraduzione).
 5. Ogni indizio sbagliato viene corretto da solo (prompt di correzione); al massimo 3 giri,
    poi la versione (o l'intero enigma, se è la madre) viene scartata con il motivo.

Dati in ingresso (tutti CC0 / opera propria): parole_comuni_tutte.json (Wikidata CC0 + Mira),
categorie.json (Andrei). Nessun dato CC BY-SA / ODbL viene dato a Mira.

Uso: python3 enigmi_v2.py parole_comuni_tutte.json categorie.json uscita.json parola1 parola2 ...
Variabili: MIRA_URL (default llama-server del pod), ENIGMI_V2_AVANZAMENTO (file di avanzamento).
"""
import json, os, re, sys, time, unicodedata, urllib.request

URL = os.environ.get("MIRA_URL", "http://127.0.0.1:8086/v1/chat/completions")
AVANZ = os.environ.get("ENIGMI_V2_AVANZAMENTO", "enigmi_v2_avanzamento.json")
LINGUE = ["it", "en", "es", "pt", "fr", "de"]
NOMI = {"it": "italiano", "en": "inglese", "es": "spagnolo", "pt": "portoghese", "fr": "francese", "de": "tedesco"}
# Lettere ammesse per lingua (minuscole). In italiano niente j, k, w, x, y (parole straniere).
LETTERE = {
    "it": set("abcdefghilmnopqrstuvz") | set("àèéìíòóùú"),
    "en": set("abcdefghijklmnopqrstuvwxyz"),
    "es": set("abcdefghijklmnopqrstuvwxyz") | set("áéíóúüñ"),
    "pt": set("abcdefghijklmnopqrstuvwxyz") | set("áâãàçéêíóôõú"),
    "fr": set("abcdefghijklmnopqrstuvwxyz") | set("àâæçéèêëîïôœùûüÿ"),
    "de": set("abcdefghijklmnopqrstuvwxyz") | set("äöüß"),
}
PUNTEGGIATURA = set(" .,;:!?'’‘\"“”«»„‚-–—()…¿¡  ")
NUMERI = {
    "it": "due tre quattro cinque sei sette otto nove dieci cento mille milione milioni miliardi",
    "en": "two three four five six seven eight nine ten hundred thousand million millions billion",
    "es": "dos tres cuatro cinco seis siete ocho nueve diez cien mil millón millones",
    "pt": "dois duas três quatro cinco seis sete oito nove dez cem mil milhão milhões",
    "fr": "deux trois quatre cinq six sept huit neuf dix cent mille million millions",
    "de": "zwei drei vier fünf sechs sieben acht neun zehn hundert tausend million millionen",
}
ARTICOLI = r"^(il|lo|la|i|gli|le|l'|un|uno|una|un'|the|a|an|el|los|las|unos|unas|o|os|as|um|uma|le|les|une|des|du|der|die|das|ein|eine|einen)\s+"
MAX_PAROLE = 18
GIRI = 3


# ---------------------------------------------------------------- Mira
def _post(corpo, timeout=900):
    req = urllib.request.Request(URL, data=json.dumps(corpo).encode(), headers={"content-type": "application/json"})
    for i in range(3):
        try:
            return json.load(urllib.request.urlopen(req, timeout=timeout))
        except Exception as ex:
            if i == 2:
                raise
            log(f"  errore di rete ({ex}), riprovo")
            time.sleep(10)


def chiama(sistema, utente, pensa=False, temperatura=0.4, json_out=True):
    """pensa=True: ragionamento acceso, max_tokens 12000; se il contenuto torna vuoto riprova senza."""
    base = {"messages": [{"role": "system", "content": sistema}, {"role": "user", "content": utente}],
            "temperature": temperatura}
    if pensa:
        r = _post(dict(base, max_tokens=12000))
        ch = r["choices"][0]
        testo = (ch["message"].get("content") or "").strip()
        if testo and ch.get("finish_reason") != "length":
            return _estrai(testo) if json_out else testo
        log("  ragionamento troppo lungo, riprovo senza")
    r = _post(dict(base, max_tokens=2500, chat_template_kwargs={"enable_thinking": False}))
    testo = (r["choices"][0]["message"].get("content") or "").strip()
    return _estrai(testo) if json_out else testo


def _estrai(t):
    """Primo oggetto JSON della risposta (a volte Mira ne scrive due di fila: «Extra data»)."""
    t = re.sub(r"<think>.*?</think>", "", t, flags=re.S)
    return json.JSONDecoder().raw_decode(t[t.find("{"):])[0]


# ---------------------------------------------------------------- testo
def senza_accenti(s):
    return "".join(c for c in unicodedata.normalize("NFD", s) if unicodedata.category(c) != "Mn")


def norm(s):
    s = senza_accenti(s.lower().strip()).replace("’", "'")
    s = re.sub(ARTICOLI, "", s)
    return re.sub(r"[^a-z' -]", "", s).strip()


def parole_di(s):
    return re.findall(r"[^\W\d_]+(?:['’-][^\W\d_]+)*", s)


def radice(w):
    w = norm(w)
    return w if len(w) <= 5 else w[:max(5, len(w) - 2)]


# ---------------------------------------------------------------- dati
class Parola:
    def __init__(self, chiave, rec, cat):
        self.chiave = chiave
        self.cat = cat
        self.per_lingua = {}
        for l in LINGUE:
            x = rec.get(l) or {}
            w = x.get("parola") or (chiave if l == "it" else "")
            forme = [f for f in (x.get("forme") or []) if alfabeto_ok(f, l)]  # Wikidata ha forme sporche
            self.per_lingua[l] = {"parola": w, "accettate": sorted({w, *forme, *(x.get("altre") or [])} - {""})}

    def accettate(self, l):
        return self.per_lingua[l]["accettate"]


def alfabeto_ok(s, l):
    return all(c.lower() in LETTERE[l] or c in PUNTEGGIATURA or c.isdigit() for c in s)


# ---------------------------------------------------------------- controlli automatici
def controlli_auto(p, l, indizi, tipi=None):
    """Restituisce {indice (0-4): [problemi]} e una lista di problemi dell'intero enigma."""
    per_indizio, generali = {}, []
    if len(indizi) != 5:
        return {}, [f"ha {len(indizi)} indizi invece di 5"]
    proprie = p.accettate(l)
    radici = {radice(w) for w in proprie if len(norm(w)) > 3}
    corte = {norm(w) for w in proprie}
    traduzioni = {norm(w) for m in LINGUE for w in p.accettate(m)}
    numeri = set(NUMERI[l].split())
    for i, s in enumerate(indizi):
        prob = []
        toks = [norm(t) for t in parole_di(s)]
        # in tedesco le parole composte nascondono la radice nel mezzo (Regenschirm)
        if any(t in corte or any(t.startswith(r) or (l == "de" and r in t) for r in radici) for t in toks):
            prob.append("contiene la parola nascosta, una sua forma o la sua radice")
        elif any(t in traduzioni for t in toks):
            prob.append("contiene la traduzione della parola nascosta in un'altra lingua")
        strani = sorted({c for c in s if not (c.lower() in LETTERE[l] or c in PUNTEGGIATURA or c.isdigit())})
        if strani:
            prob.append(f"caratteri estranei alla lingua {NOMI[l]}: {' '.join(strani)}")
        n = len(s.split())
        if n > MAX_PAROLE:
            prob.append(f"troppo lungo: {n} parole (massimo {MAX_PAROLE})")
        # Formule e simboli (H2O, CO2) sono ammessi dall'indizio 3: fanno ragionare. I numeri da soli no.
        testo_num = re.sub(r"\b(?=\w*[A-Za-z])(?=\w*\d)\w+\b", " ", s) if i >= 2 else s
        if re.search(r"\d", testo_num) or any(t in numeri for t in (x.lower() for x in parole_di(s))):
            prob.append("contiene un numero" + (" (le formule come H2O sono ammesse solo dall'indizio 3)" if i < 2 else ""))
        # Nomi di luogo geografici: ammessi, ma non nei primi due indizi (svelano troppo presto).
        # Nomi di persone e marche li controlla la revisora (qui non si distinguono dai luoghi).
        if l != "de" and i < 2:  # in tedesco i nomi comuni hanno la maiuscola
            frasi = re.split(r"(?<=[.!?…])\s+", s.strip())
            maiusc = [w for f in frasi for w in parole_di(f)[1:] if w[:1].isupper()]
            if maiusc:
                prob.append(f"nome proprio troppo presto ({', '.join(maiusc)}): nei primi due indizi niente nomi di luoghi o persone")
        if not s.strip().endswith((".", "!", "?", "…")):
            prob.append("non è una frase completa che finisce con il punto")
        if re.match(r"^\s*[^\W\d_]+( [^\W\d_]+)?\s*:", s):
            prob.append("inizia con un'etichetta seguita dai due punti")
        if prob:
            per_indizio[i] = prob
    if tipi:
        for i, t in enumerate(tipi):
            if t == "gioco" and i not in (2, 3):
                per_indizio.setdefault(i, []).append("gioco di parole fuori posto: va solo negli indizi 3 e 4; trasformalo in un fatto o in un'immagine sulla cosa")
        if sum(t == "gioco" for t in tipi) > 1:
            generali.append("più di un gioco di parole")
    iniziali = norm("".join(s.strip()[:1] for s in indizi))
    if len(norm(p.per_lingua[l]["parola"])) >= 3 and norm(p.per_lingua[l]["parola"])[:3] in iniziali:
        generali.append("possibile acrostico con le iniziali degli indizi")
    return per_indizio, generali


# ---------------------------------------------------------------- giocatore finto
GIOCATORE = """Stai giocando a un gioco di parole in {lingua}. Devi indovinare una parola nascosta (un nome comune) leggendo gli indizi.
Rispondi SOLO con JSON: {{"tentativi": ["...","...","...","...","..."]}}: i tuoi 5 tentativi in {lingua}, dal più probabile al meno probabile, ognuno una sola parola o un nome composto, senza articolo."""


def indovinata(p, l, tentativi):
    ok = {norm(w) for w in p.accettate(l)}
    for pos, t in enumerate(tentativi):
        if norm(t) in ok:
            return pos
    return None


def prova_giocatore(p, l, indizi):
    """Regole: dopo l'1 non tra i primi 3; dopo il 2 non primo; dopo il 4 tra i primi 3; dopo il 5 primo."""
    esito, prob = {}, {}
    regole = [
        (1, lambda x: x is None or x >= 3, 0, "troppo facile: dopo questo indizio un giocatore mette già la soluzione tra i primi 3 tentativi; deve restare valido per almeno 20 risposte diverse, togli il dettaglio che la svela"),
        (2, lambda x: x != 0, 1, "troppo facile: dopo i primi due indizi un giocatore indovina subito la soluzione; deve restare valido per almeno 10 risposte diverse, rendilo più generale"),
        (4, lambda x: x is not None and x < 3, 3, "troppo vago: dopo quattro indizi la soluzione non è ancora tra i primi 3 tentativi; questo indizio deve lasciare al massimo due risposte possibili, rendilo più preciso con un fatto vero e caratteristico"),
        (5, lambda x: x == 0, 4, "non abbastanza chiaro: dopo tutti gli indizi la soluzione non è il primo tentativo; questo indizio deve essere la definizione che porta a una sola risposta"),
    ]
    for k, regola, idx, problema in regole:
        tent = []
        for prova in range(3):  # a volte la risposta torna vuota o illeggibile: non è un tentativo sbagliato
            try:
                g = chiama(GIOCATORE.format(lingua=NOMI[l]), "\n".join(f"{i + 1}. {s}" for i, s in enumerate(indizi[:k])),
                           temperatura=0.2 + 0.2 * prova)
                tent = [str(x).strip() for x in g.get("tentativi", []) if str(x).strip()][:5]
            except (ValueError, KeyError, AttributeError):
                tent = []
            if tent:
                break
        pos = indovinata(p, l, tent)
        esito[f"dopo_{k}"] = {"tentativi": tent, "posizione": None if pos is None else pos + 1, "ok": regola(pos)}
        if not regola(pos):
            prob.setdefault(idx, []).append(problema)
    return esito, prob


def difficolta(esito):
    """Calcolata dai dati: in che punto il giocatore finto mette la soluzione al primo posto."""
    if esito.get("dopo_2", {}).get("posizione") == 1:
        return "easy"
    if esito.get("dopo_4", {}).get("posizione") == 1:
        return "normal"
    return "hard"


# ---------------------------------------------------------------- madre
MADRE = """Sei Mira, l'autrice degli enigmi del gioco di parole Allusive. Il gioco esce in 6 lingue (italiano, inglese, spagnolo, portoghese, francese, tedesco): scrivi la SCHEDA MADRE in italiano, che poi verrà resa in tutte le lingue.
La scheda madre sono 5 indizi universali sulla parola nascosta, veri ovunque e in ogni lingua. Ogni indizio ha un tipo:
- "fatto": un fatto vero sulla cosa ("Si accorcia mentre fa luce").
- "immagine": una metafora sulla COSA, non sulla parola, che si capisce in ogni lingua ("Piango quando mi tagli" per cipolla, "Ho più denti di quanti ne usi" per pettine). Rende l'enigma più bello: usane almeno una.
- "gioco": un vero gioco di parole o modo di dire italiano. Facoltativo, al massimo uno, SOLO nell'indizio 3 o 4 (mai 1, 2 o 5); le altre lingue ne scriveranno uno loro.
Scala di rivelazione (obbligatoria):
- indizio 1: vero per almeno 20 risposte diverse (molto generale ma onesto);
- indizio 2: vero per almeno 10 risposte diverse;
- indizio 3: restano 3-5 risposte possibili;
- indizio 4: restano al massimo 2 risposte;
- indizio 5: una sola risposta, è la definizione chiara.
Regole:
- Frasi complete in italiano corretto, al massimo 18 parole, che finiscono con il punto.
- Mai la parola nascosta, le sue forme, parole della stessa radice o sue traduzioni in altre lingue.
- Niente numeri (neanche scritti in lettere), date, nomi di persone, marche o opere.
- I nomi di luoghi geografici (paesi, continenti, fiumi...) e le formule o i simboli (per esempio H2O) sono ammessi solo dall'indizio 3 in poi.
- Il genere grammaticale non deve tradire la soluzione: in altre lingue la parola può essere maschile, femminile o neutra. Usa frasi impersonali o soggetti generici ("Si usa...", "Serve a...", "Questa cosa..."), senza aggettivi o participi accordati alla parola nascosta.
- Niente etichette con i due punti, niente "Pensa a", "Completa la frase", niente acrostici.
- Solo fatti noti e certi.
Esempio di scala per la parola "orologio" (solo per capire il tono, non riusarlo):
1. Si trova nelle case, negli uffici e anche per strada.
2. Lavora senza sosta, di giorno e di notte, anche quando nessuno guarda.
3. Ha lancette o cifre che cambiano di continuo.
4. Si porta al polso oppure si appende al muro.
5. Serve a sapere che ore sono.
Rispondi SOLO con JSON: {"indizi": ["...","...","...","...","..."], "tipi": ["fatto|immagine|gioco", x5]}"""

REVISORA = """Sei la revisora dei FATTI degli enigmi del gioco Allusive (6 lingue). Ricevi la scheda madre italiana di un enigma e la parola nascosta.
La difficoltà e la scala di rivelazione NON sono compito tuo: le misura un giocatore di prova. Tu controlli SOLO, per ogni indizio:
- è un fatto vero e certo? (niente dati sbagliati, esagerati o dubbi)
- è universale, cioè vero in ogni paese e traducibile in ogni lingua? Le immagini (metafore sulla cosa) vanno bene. Un gioco di parole o modo di dire italiano è AMMESSO solo negli indizi 3 e 4 (le altre lingue ne scrivono uno loro): lì non segnalarlo; negli indizi 1, 2 e 5 è un errore.
- l'italiano è corretto e naturale?
- ci sono numeri, date, nomi di persone o marche? (nomi di luoghi geografici e formule come H2O vanno bene dall'indizio 3 in poi)
- un articolo, aggettivo o participio riferito alla soluzione ne rivela il genere grammaticale escludendo molte risposte?
Segnala solo errori veri, non preferenze di stile. Se un indizio va bene, ok=true.
Rispondi SOLO con JSON: {"indizi": [{"ok": true, "problema": ""}, ... 5 elementi ...]}. Se un indizio non va, ok=false e in "problema" scrivi in una frase l'errore e la correzione più piccola possibile."""


def revisora(p, indizi):
    utente = json.dumps({"parola_nascosta": p.chiave, "categoria": p.cat, "indizi": indizi}, ensure_ascii=False)
    r = chiama(REVISORA, utente, pensa=True, temperatura=0.2)
    prob = {}
    for i, x in enumerate((r.get("indizi") or [])[:5]):
        if isinstance(x, dict) and not x.get("ok", True):
            prob[i] = ["revisora: " + str(x.get("problema") or "fatto da rivedere")]
    return prob


# ---------------------------------------------------------------- lingue
RESA = """Sei Mira. Ricevi la scheda madre italiana di un enigma del gioco Allusive, con il tipo di ogni indizio, e la rendi in {lingua}.
- Indizi di tipo "fatto" e "immagine": stesso ordine e stesso contenuto, frasi naturali per un madrelingua, non parola per parola.
- Indizio di tipo "gioco" (solo 3 o 4): un gioco di parole non si traduce. Scrivi un vero gioco di parole o modo di dire della lingua {lingua} che porta alla stessa idea; se non ne trovi uno che regge, scrivi un'immagine (metafora sulla cosa) e cambia il tipo in "immagine". Al massimo un gioco per enigma, mai negli indizi 1, 2 e 5.
- Per ogni indizio di tipo "gioco" metti in "ritraduzioni" la sua traduzione italiana fedele con tra parentesi qual è il gioco; per gli altri una stringa vuota.
- Al massimo 18 parole, con il punto finale.
- In {lingua} la soluzione è «{parola}»: non usare mai questa parola, le sue forme ({forme}) né parole della stessa radice.
- Il genere grammaticale non deve tradire la soluzione: preferisci frasi impersonali o soggetti generici.
- Solo caratteri e parole della lingua {lingua}: niente parole di altre lingue, niente numeri.
Rispondi SOLO con JSON: {{"indizi": ["..."x5], "tipi": ["fatto|immagine|gioco" x5], "ritraduzioni": ["" x5]}}"""

EQUIVALENZA = """Ricevi la scheda madre italiana di un enigma e la sua versione in {lingua}.
1. Ritraduci in italiano ogni indizio della versione in {lingua}, fedelmente.
2. Per ogni indizio di' se dice la stessa cosa della madre (stesso fatto, stesso livello di precisione: né più facile né più difficile). Per gli indizi indicati come "gioco" nella versione in {lingua} le parole possono cambiare: conta che portino alla stessa idea con la stessa difficoltà.
3. Per ogni indizio di' se in {lingua} il genere grammaticale fa capire la soluzione «{parola}». Rispondi true SOLO se un articolo, aggettivo, pronome o participio si riferisce alla soluzione sottintesa e il suo genere esclude molte risposte che altrimenti andrebbero bene. Se il genere dipende da un nome generico scritto nella frase (per esempio «animale», «strumento», «oggetto»), è false.
Rispondi SOLO con JSON: {{"ritraduzione": ["..."x5], "equivalente": [true/false x5], "genere_tradisce": [true/false x5], "note": ["breve nota per ogni indizio non equivalente, altrimenti stringa vuota" x5]}}"""

CORREZIONE = """Correggi SOLO il valore testuale indicato qui sotto, mantenendo intatto il significato e la struttura. Non inserire parole di altre lingue o caratteri estranei. Non aggiungere informazioni nuove e mantieni una lunghezza simile. Restituisci SOLO la stringa corretta.
Lingua attesa: {lingua}
Problema rilevato: {problema}
Testo da correggere: {testo}"""


def equivalenza(p, l, madre, indizi, tipi):
    utente = json.dumps({"madre": madre, l: indizi, "tipi_" + l: tipi}, ensure_ascii=False)
    r = chiama(EQUIVALENZA.format(lingua=NOMI[l], parola=p.per_lingua[l]["parola"]), utente, temperatura=0.1)
    prob = {}
    eq, gen, note = r.get("equivalente") or [], r.get("genere_tradisce") or [], r.get("note") or []
    for i in range(5):
        if i < len(eq) and eq[i] is False:
            prob.setdefault(i, []).append("non equivale all'indizio della madre: " + (note[i] if i < len(note) else "") +
                                          f" (madre: «{madre[i]}»)")
        if i < len(gen) and gen[i] is True:
            prob.setdefault(i, []).append("il genere grammaticale fa capire la soluzione: usa una frase impersonale")
    return r.get("ritraduzione") or [], prob


def correggi(p, l, i, problema, indizi):
    """Corregge solo l'indizio i. Nel «Problema rilevato» Mira riceve anche la soluzione e gli altri indizi,
    altrimenti inventa un oggetto diverso (prova del 6/12: «serve a scrivere o firmare» per ombrello)."""
    testo = indizi[i]
    contesto = (f" [L'indizio è il numero {i + 1} di 5 di un enigma la cui soluzione è «{p.per_lingua[l]['parola']}» "
                f"(da non nominare). Gli altri indizi: " + " | ".join(f"{j + 1}. {s}" for j, s in enumerate(indizi) if j != i) +
                f". Massimo {MAX_PAROLE} parole.]")
    for tentativo in range(3):
        extra = "" if tentativo == 0 else " La proposta precedente era uguale all'originale o ancora sbagliata: cambiala davvero."
        t = chiama("Sei Mira, correttrice di testi.", CORREZIONE.format(lingua=NOMI[l], problema=problema + contesto + extra, testo=testo),
                   temperatura=0.3 + 0.3 * tentativo, json_out=False)
        t = re.sub(r"<think>.*?</think>", "", t, flags=re.S).strip()
        t = (t.splitlines()[0] if t else "").strip().strip('"«»“” ')
        if not t or t == testo:
            continue
        auto, _ = controlli_auto(p, l, [t if j == i else s for j, s in enumerate(indizi)])
        if i not in auto:
            return t
    return t or testo


# ---------------------------------------------------------------- ciclo con correzioni
def unisci(*dd):
    out = {}
    for d in dd:
        for k, v in d.items():
            out.setdefault(k, []).extend(v)
    return out


def ciclo(p, l, indizi, tipi, madre=None):
    """Controlla e corregge fino a 3 giri. Restituisce il registro della versione."""
    reg = {"lingua": l, "giri": []}
    STATO["parole"][p.chiave]["versioni"][l] = reg  # visibile nel file di avanzamento mentre lavora
    for giro in range(1, GIRI + 2):
        auto, generali = controlli_auto(p, l, indizi, tipi)
        giro_reg = {"giro": giro, "indizi": list(indizi), "tipi": list(tipi), "automatici": {str(k + 1): v for k, v in auto.items()},
                    "generali": generali}
        if generali and len(indizi) != 5:
            reg.update(scartata=True, motivo="; ".join(generali))
            reg["giri"].append(giro_reg)
            return reg
        rev = revisora(p, indizi) if l == "it" else {}
        if l == "it":
            giro_reg["revisora"] = {str(k + 1): v for k, v in rev.items()}
        eqp = {}
        if madre is not None:
            ritr, eqp = equivalenza(p, l, madre, indizi, tipi)
            giro_reg["ritraduzione"] = ritr
            giro_reg["equivalenza"] = {str(k + 1): v for k, v in eqp.items()}
        gioc, gp = prova_giocatore(p, l, indizi)
        giro_reg["giocatore"] = gioc
        problemi = unisci(auto, rev, eqp, gp)
        if generali and not problemi:
            if "più di un gioco di parole" in generali:
                problemi = {3: ["c'è già un gioco di parole nell'indizio 3: trasforma questo in un fatto o in un'immagine"]}
                tipi[3] = "immagine"
            else:
                problemi = {0: generali}  # acrostico: si cambia l'inizio del primo indizio
        giro_reg["problemi"] = {str(k + 1): v for k, v in sorted(problemi.items())}
        reg["giri"].append(giro_reg)
        log(f"  {p.chiave}/{l} giro {giro}: {len(problemi)} indizi con problemi")
        salva_avanzamento()
        if not problemi:
            reg.update(scartata=False, indizi=list(indizi), tipi=list(tipi), difficolta=difficolta(gioc), giri_usati=giro)
            return reg
        if giro > GIRI:
            break
        for i, pr in sorted(problemi.items()):
            if any("gioco di parole fuori posto" in x for x in pr):
                tipi[i] = "fatto"
            vecchio = indizi[i]
            indizi[i] = correggi(p, l, i, "; ".join(pr), indizi)
            giro_reg.setdefault("correzioni", []).append({"indizio": i + 1, "prima": vecchio, "dopo": indizi[i]})
    ultimo = reg["giri"][-1]["problemi"]
    reg.update(scartata=True, indizi=list(indizi), tipi=list(tipi),
               motivo="dopo 3 correzioni restano problemi: " + " | ".join(f"indizio {k}: {'; '.join(v)}" for k, v in ultimo.items()))
    return reg


# ---------------------------------------------------------------- tipi, spiegazioni, portata, lotto
def pulisci_tipi(tipi, ripiego=None):
    ok = [t if t in ("fatto", "immagine", "gioco") else "fatto" for t in (tipi or [])][:5]
    if len(ok) != 5:
        ok = list(ripiego or ["fatto"] * 5)
    return ok


SPIEGAZIONI = """Ricevi i 5 indizi di un enigma del gioco Allusive in {lingua} e la soluzione «{parola}».
Scrivi in {lingua} una riga per indizio (al massimo 20 parole) che spiega al giocatore, a fine partita, perché quell'indizio porta alla soluzione. Per un gioco di parole di' qual è il gioco.
Rispondi SOLO con JSON: {{"spiegazioni": ["..." x5]}}"""


def spiegazioni(p, l, indizi, tipi):
    r = chiama(SPIEGAZIONI.format(lingua=NOMI[l], parola=p.per_lingua[l]["parola"]),
               json.dumps({"indizi": indizi, "tipi": tipi}, ensure_ascii=False), temperatura=0.3)
    sp = [str(x).strip() for x in (r.get("spiegazioni") or [])][:5]
    return sp if len(sp) == 5 else []


def portata(p, rec):
    """Internazionale se la parola è comune e l'enigma regge in tutte e 6 le lingue."""
    ok = [l for l in LINGUE if not rec["versioni"].get(l, {"scartata": True}).get("scartata", True)]
    ko = [l for l in LINGUE if l not in ok]
    if not ok:
        return {"portata": None, "motivoPortata": "nessuna versione ha passato i controlli"}
    if not ko:
        return {"portata": "internazionale", "motivoPortata": "parola comune e indizi validi in tutte e 6 le lingue"}
    if ok == ["it"]:
        return {"portata": "it", "motivoPortata": "gli indizi reggono solo in italiano: nelle altre lingue non passano i controlli"}
    return {"portata": "da_rivedere",
            "motivoPortata": "passa in " + ", ".join(NOMI[l] for l in ok) + "; da rifare in " + ", ".join(NOMI[l] for l in ko)}


def lotto(parole, cats):
    """Stesso formato dei lotti di strumenti/enigmi_nuovi (controlla_extra.py)."""
    out = []
    for k, v in parole.items():
        if v.get("scartata") is not False:
            continue
        it = v["versioni"]["it"]
        e = {"id": "mira-v2-" + k.replace(" ", "-"), "parola": k, "difficolta": it.get("difficolta"),
             "categoria": (cats.get(k) or ["?"])[0], "portata": v.get("portata"), "motivoPortata": v.get("motivoPortata"),
             "lingue": {}}
        for l in LINGUE:
            x = v["versioni"].get(l)
            if not x or x.get("scartata"):
                continue
            rit = x.get("ritraduzioni_giochi") or []
            e["lingue"][l] = {"accettate": v["parole_per_lingua"][l]["accettate"], "indizi": x["indizi"], "tipi": x.get("tipi"),
                              "ritraduzioni": [(rit[i] if i < len(rit) and x["tipi"][i] == "gioco" else "") for i in range(5)],
                              "spiegazioni": x.get("spiegazioni") or []}
        out.append(e)
    return out


# ---------------------------------------------------------------- registro
STATO = {"inizio": time.strftime("%Y-%m-%d %H:%M:%S"), "parole": {}, "in_corso": None}


def salva_avanzamento():
    json.dump(STATO, open(AVANZ, "w"), ensure_ascii=False, indent=1)


def log(msg):
    print(time.strftime("%H:%M:%S"), msg, flush=True)


def main():
    comuni, cat_file, uscita, parole = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
    dati = json.load(open(comuni))
    cats = json.load(open(cat_file)).get("parole", {})
    for chiave in parole:
        t0 = time.time()
        c = cats.get(chiave, ["?", "?"])
        p = Parola(chiave, dati[chiave], f"{c[0]} / {c[1]}")
        STATO["in_corso"] = chiave
        rec = STATO["parole"][chiave] = {"parole_per_lingua": {l: p.per_lingua[l] for l in LINGUE}, "versioni": {}}
        log(f"{chiave}: scrivo la scheda madre")
        try:
            for _ in range(3):  # a volte Mira scrive 4 indizi: si riscrive invece di scartare
                r = chiama(MADRE, json.dumps({"parola_nascosta": chiave, "categoria": p.cat,
                                              "da_non_usare_mai": sorted({w for l in LINGUE for w in p.accettate(l)})},
                                             ensure_ascii=False), temperatura=0.5)
                madre, tipi_m = r.get("indizi") or [], pulisci_tipi(r.get("tipi"))
                if len(madre) == 5:
                    break
            rec["madre_prima_bozza"] = list(madre)
            it = ciclo(p, "it", list(madre), tipi_m)
            rec["versioni"]["it"] = it
            if it["scartata"]:
                rec.update(scartata=True, motivo="scheda madre: " + it["motivo"])
            else:
                madre, tipi_m = it["indizi"], it["tipi"]
                rec["madre"] = madre
                for l in LINGUE[1:]:
                  try:
                    log(f"{chiave}: resa in {NOMI[l]}")
                    forme = ", ".join(p.accettate(l)) or p.per_lingua[l]["parola"]
                    for _ in range(3):
                        r = chiama(RESA.format(lingua=NOMI[l], parola=p.per_lingua[l]["parola"], forme=forme),
                                   json.dumps({"madre": madre, "tipi": tipi_m}, ensure_ascii=False), temperatura=0.3)
                        resa = r.get("indizi") or []
                        if len(resa) == 5:
                            break
                    v = ciclo(p, l, list(resa), pulisci_tipi(r.get("tipi"), tipi_m), madre=madre)
                    v["prima_resa"] = resa
                    v["ritraduzioni_giochi"] = r.get("ritraduzioni") or []
                    rec["versioni"][l] = v
                  except Exception as ex:
                    rec["versioni"][l] = {"lingua": l, "giri": [], "scartata": True, "motivo": f"errore: {ex}"}
                    log(f"  errore in {l}: {ex}")
                for l, v in rec["versioni"].items():
                    if not v.get("scartata"):
                        try:
                            v["spiegazioni"] = spiegazioni(p, l, v["indizi"], v["tipi"])
                        except Exception as ex:
                            log(f"  spiegazioni {l}: {ex}")
                rec["scartata"] = False
            rec.update(portata(p, rec))
        except Exception as ex:
            rec.update(scartata=True, motivo=f"errore: {ex}")
            log(f"  errore: {ex}")
        rec["minuti"] = round((time.time() - t0) / 60, 1)
        salva_avanzamento()
        json.dump(STATO["parole"], open(uscita, "w"), ensure_ascii=False, indent=1)
        json.dump(lotto(STATO["parole"], cats), open(uscita.replace(".json", "") + "_lotto.json", "w"), ensure_ascii=False, indent=1)
    STATO["in_corso"] = None
    STATO["fine"] = time.strftime("%Y-%m-%d %H:%M:%S")
    salva_avanzamento()
    open(uscita + ".fatto", "w").write("ok")
    log("fatto")


if __name__ == "__main__":
    main()
