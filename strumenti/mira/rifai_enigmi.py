"""Rifai: Mira riscrive gli enigmi che l'admin ha rimandato indietro dal pannello (stato «revisione").

Legge GET /api/enigmi-da-rivedere (enigmi con «segnalati»: [{indice, motivo, tutto?}]) e per ognuno:
- se è segnalato tutto l'enigma: nuova scheda madre italiana con le regole v2, che sa cosa non andava,
  poi gli stessi controlli della produzione (automatici, revisora dei fatti, giocatore finto);
- altrimenti riscrive SOLO gli indizi segnalati seguendo la nota dell'admin (prompt NOTA_ADMIN), poi controlli
  automatici e una verifica che la nota sia stata seguita davvero (fino a 5 tentativi).
Rimanda gli indizi nuovi con POST /api/enigmi-rivisto: l'enigma torna «nuovo» (tra i «tornati») nel pannello.
Se l'enigma ha anche le altre lingue (v2), l'indizio nuovo viene reso in ogni lingua e controllato.

Uso: AFFINITY_TOKEN=... [RIFAI_PARTE=i/n] python3 rifai_enigmi.py
RIFAI_PARTE divide il lavoro tra più processi o macchine (ognuno prende gli enigmi con indice % n == i).
"""
import json, os, sys, time, urllib.parse, urllib.request, zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import enigmi_v2 as E  # noqa: E402

SERVER = "https://affinity.sascau1607.workers.dev"
UA = {"User-Agent": "AllusiveMira/1.0", "content-type": "application/json"}

RESA_UNO = """Traduci in {lingua} questo indizio del gioco di parole Allusive. La soluzione è «{parola}»: non scriverla,
né sue forme o parole della stessa radice. Al massimo {mx} parole, frase completa con il punto, solo caratteri del
{lingua}, il genere grammaticale non deve far capire la soluzione. Restituisci SOLO la frase."""


def api(percorso, corpo=None):
    tok = urllib.parse.quote(os.environ["AFFINITY_TOKEN"])
    url = f"{SERVER}{percorso}{'&' if '?' in percorso else '?'}k={tok}"
    dati = None if corpo is None else json.dumps(corpo, ensure_ascii=False).encode()
    req = urllib.request.Request(url, data=dati, method="POST" if dati else "GET", headers=UA)
    return json.load(urllib.request.urlopen(req, timeout=60))


def parola_di(e):
    """Parola per i controlli: italiano + le altre lingue se l'enigma è v2."""
    rec = {"it": {"parola": e.get("parola", ""), "forme": e.get("forme") or []}}
    for l, x in (e.get("lingue") or {}).items():
        acc = x.get("accettate") or []
        rec[l] = {"parola": x.get("parola") or (acc[0] if acc else ""), "forme": acc}
    # la parola italiana è sempre quella dell'enigma: le «accettate» sono in ordine alfabetico (prova 7/12: per
    # «orbita» Mira riceveva «circuito», la prima accettata, e scriveva indizi sulla corrente elettrica)
    it_acc = ((e.get("lingue") or {}).get("it") or {}).get("accettate") or []
    rec["it"] = {"parola": e.get("parola", ""), "forme": sorted(set(e.get("forme") or []) | set(it_acc))}
    return E.Parola(e.get("parola", ""), rec, e.get("categoria") or "?")


def rifai_tutto(p, e, motivo):
    vecchi = list(e.get("indizi") or [])
    dati = {"parola_nascosta": p.chiave, "categoria": p.cat,
            "da_non_usare_mai": sorted({w for l in E.LINGUE for w in p.accettate(l)}),
            "scheda_precedente_scartata": {"indizi": vecchi, "perche": "l'admin l'ha rimandata indietro: " + motivo}}
    for tentativo in range(2):
        try:
            r = E.chiama(E.MADRE, json.dumps(dati, ensure_ascii=False), temperatura=0.5 + 0.2 * tentativo)
        except ValueError:
            continue
        madre, tipi = r.get("indizi") or [], E.pulisci_tipi(r.get("tipi"))
        if len(madre) != 5:
            continue
        reg = E.ciclo(p, "it", list(madre), tipi)
        if not reg.get("scartata"):
            return reg["indizi"]
        dati["scheda_precedente_scartata"] = {"indizi": reg.get("indizi"), "perche": reg.get("motivo", "")[:900]}
    return None


NOTA_ADMIN = """Sei Mira e scrivi indizi per Allusive: si indovina una parola da 5 indizi, dal 1° (il più difficile) al 5° (il più facile).
Devi RISCRIVERE l'indizio numero {n} seguendo ALLA LETTERA la nota dell'admin. La nota viene prima di ogni altra cosa:
se chiede un'immagine o un'idea diversa, cambia idea davvero; se chiede più facile o più difficile, cambia il livello;
se vieta qualcosa (nomi propri, parole tecniche...), non usarlo; se dice che è falso, scrivi una cosa vera.
Soluzione, da NON scrivere mai (né forme o parole della stessa radice): «{parola}»
Gli altri indizi, da non ripetere: {altri}
Indizio da riscrivere: {testo}
Nota dell'admin: {nota}{prima}
Come si leggono le note più comuni:
- «più difficile / meno diretto»: non dire a cosa serve né la sua caratteristica più nota; parla di un aspetto
  secondario o usa un'immagine indiretta, vera ma che fa pensare anche ad altre cose.
- «più facile»: usa la caratteristica più famosa, quella che tutti conoscono, con parole di tutti i giorni; deve
  portare quasi solo a «{parola}».
- «cambia immagine / idea»: parla di un aspetto di «{parola}» che negli altri indizi non c'è.
- un limite di parole è un limite vero: contale.
Prima di rispondere controlla che l'indizio parli davvero di «{parola}» e non di un'altra cosa.
Regole: italiano semplice e corretto, frase completa, al massimo {mx} parole, niente numeri, date, persone o marche.
Rispondi SOLO con il nuovo indizio, su una riga."""

GIUDICE_NOTA = """L'admin di un gioco di indovinelli ha chiesto di cambiare un indizio con questa nota: «{nota}».
La soluzione dell'enigma è «{parola}».
Indizio vecchio: {prima}
Indizio nuovo: {dopo}
Rispondi a tre domande:
1. «vero»: il nuovo indizio descrive davvero «{parola}»? Chiediti: chi legge solo questo indizio pensa a «{parola}»
   o a un'altra cosa? Se descrive meglio un'altra cosa, o è falso, la risposta è false.
2. «nota»: fa quello che chiede la nota? Giudica la sostanza, non le virgole.
3. «italiano»: è italiano corretto e naturale?
Rispondi SOLO con JSON {{"vero": true/false, "nota": true/false, "italiano": true/false, "perche": "una frase"}}"""


def scrivi_con_nota(p, indizi, i, nota, tentativi_falliti):
    altri = " | ".join(f"{j + 1}. {s}" for j, s in enumerate(indizi) if j != i)
    prima = ""
    if tentativi_falliti:
        prima = "\nTentativi già scartati (non ripeterli): " + " | ".join(f"«{t}» ({m})" for t, m in tentativi_falliti[-3:])
    utente = NOTA_ADMIN.format(n=i + 1, parola=p.per_lingua["it"]["parola"], altri=altri, testo=indizi[i], nota=nota,
                               prima=prima, mx=E.MAX_PAROLE)
    base = {"messages": [{"role": "system", "content": "Sei Mira, autrice di indizi."}, {"role": "user", "content": utente}],
            "temperature": 0.5 + 0.1 * len(tentativi_falliti)}
    # qui Mira ragiona sempre (anche con ENIGMI_V2_VELOCE): è un solo indizio e la nota dell'admin conta
    try:
        r = E._post(dict(base, max_tokens=6000))
        ch = r["choices"][0]
        t = (ch["message"].get("content") or "").strip() if ch.get("finish_reason") != "length" else ""
    except Exception:
        t = ""
    if not t:
        t = E.chiama("Sei Mira, autrice di indizi.", utente, temperatura=base["temperature"], json_out=False)
    t = E.re.sub(r"<think>.*?</think>", "", t, flags=E.re.S).strip()
    return (t.splitlines()[0] if t else "").strip().strip('"«»“” ')


def segue_nota(p, nota, prima, dopo):
    try:
        utente = GIUDICE_NOTA.format(nota=nota, parola=p.per_lingua["it"]["parola"], prima=prima, dopo=dopo)
        # anche la verifica ragiona (prova 7/12: senza ragionamento ha accettato «la corrente elettrica gira in un
        # anello chiuso» per orbita)
        r = None
        try:
            ch = E._post({"messages": [{"role": "system", "content": "Sei una verificatrice severa."},
                                       {"role": "user", "content": utente}], "temperature": 0.1, "max_tokens": 6000})["choices"][0]
            if ch.get("finish_reason") != "length":
                r = E._estrai(ch["message"].get("content") or "")
        except Exception:
            r = None
        if r is None:
            r = E.chiama("Sei una verificatrice severa.", utente, temperatura=0.1)
        ok = all(r.get(k) is True for k in ("vero", "nota", "italiano"))
        no = [k for k in ("vero", "nota", "italiano") if r.get(k) is not True]
        return ok, ("" if ok else "manca: " + ", ".join(no) + ". ") + str(r.get("perche") or "")
    except Exception as ex:
        return False, f"verifica non riuscita: {ex}"


def rifai_un_indizio(p, indizi, i, nota, registro=None):
    """Riscrive l'indizio i seguendo la nota dell'admin: controlli automatici + verifica che la nota sia seguita.
    Fino a 5 tentativi; se nessuno va bene restituisce None (l'indizio resta da rivedere)."""
    falliti = []
    for _ in range(5):
        t = scrivi_con_nota(p, indizi, i, nota, falliti)
        if not t or t == indizi[i]:
            falliti.append((t or "(vuoto)", "uguale al vecchio")); continue
        auto, _ = E.controlli_auto(p, "it", [t if j == i else x for j, x in enumerate(indizi)])
        if i in auto:
            falliti.append((t, "; ".join(auto[i]))); continue
        ok, perche = segue_nota(p, nota, indizi[i], t)
        E.log(f"    tentativo «{t}»: {'ok' if ok else perche[:140]}")
        if registro is not None:
            registro.append({"indice": i, "nota": nota, "prima": indizi[i], "dopo": t, "segue": ok, "perche": perche})
        if ok:
            return t
        falliti.append((t, "non segue la nota: " + perche))
    E.log(f"  indizio {i + 1}: nota non seguita dopo 5 tentativi ({falliti[-1][1][:100]})")
    return None


def rifai_indizi(p, e, segnalati):
    """Solo gli indizi segnalati; parola e altri indizi restano uguali."""
    indizi = list(e.get("indizi") or [])
    nuovi = {}
    for s in segnalati:
        i = int(s.get("indice", -1))
        if not 0 <= i < len(indizi):
            continue
        t = rifai_un_indizio(p, indizi, i, str(s.get("motivo") or "da rifare, scrivilo meglio"))
        if t:
            indizi[i] = nuovi[i] = t
    return nuovi


def rendi_lingue(p, e, nuovi):
    """Per gli enigmi v2: l'indizio nuovo anche nelle altre lingue (controllo automatico; se non passa resta il vecchio)."""
    lingue = json.loads(json.dumps(e.get("lingue") or {}))
    if not lingue:
        return None
    if "it" in lingue:
        lingue["it"]["indizi"] = [nuovi.get(i, x) for i, x in enumerate(lingue["it"].get("indizi") or e["indizi"])]
    for l, x in lingue.items():
        if l == "it":
            continue
        ind = list(x.get("indizi") or [])
        for i, testo in nuovi.items():
            if i >= len(ind):
                continue
            try:
                t = E.chiama("Sei Mira, traduttrice degli enigmi di Allusive.",
                             RESA_UNO.format(lingua=E.NOMI[l], parola=p.per_lingua[l]["parola"], mx=E.MAX_PAROLE) + "\n\n" + testo,
                             temperatura=0.2, json_out=False).strip().splitlines()[0].strip('"«»“” ')
            except Exception:
                continue
            auto, _ = E.controlli_auto(p, l, [t if j == i else s for j, s in enumerate(ind)])
            if t and i not in auto:
                ind[i] = t
        x["indizi"] = ind
    return lingue


def main():
    parte = os.environ.get("RIFAI_PARTE", "0/1")
    mia, tot = (int(v) for v in parte.split("/"))
    E.AVANZ = os.environ.get("ENIGMI_V2_AVANZAMENTO", f"rifai_avanzamento_{mia}.json")
    fatti = set()
    if os.path.exists("rifai_fatti.txt"):
        fatti = set(open("rifai_fatti.txt").read().split())
    elenco = api("/api/enigmi-da-rivedere").get("enigmi") or []
    miei = [e for e in elenco if zlib.crc32(str(e.get("id")).encode()) % tot == mia and str(e.get("id")) not in fatti]
    E.log(f"rifai parte {parte}: {len(miei)} enigmi su {len(elenco)} in revisione")
    for e in miei:
        E.aspetta_se_in_pausa()
        seg = e.get("segnalati") or []
        if not seg or not e.get("parola"):
            continue
        p = parola_di(e)
        E.STATO["parole"][p.chiave] = {"versioni": {}}
        E.STATO["in_corso"] = p.chiave
        motivi = "; ".join(sorted({str(s.get("motivo") or "") for s in seg}))[:500]
        tutto = any(s.get("tutto") for s in seg) or len({s.get("indice") for s in seg}) >= 5
        E.log(f"{p.chiave} ({e.get('id')}): {"tutto l'enigma" if tutto else str(len(seg)) + " indizi"} — {motivi[:120]}")
        try:
            if tutto:
                ind = rifai_tutto(p, e, motivi)
                nuovi = {i: t for i, t in enumerate(ind)} if ind else {}
            else:
                nuovi = rifai_indizi(p, e, seg)
            # il server cambia solo gli indizi segnalati: per «tutto» li segnala tutti già lui
            corpo = {"id": e["id"], "nuovi": {str(i): t for i, t in nuovi.items()}}
            lingue = rendi_lingue(p, e, nuovi) if nuovi else None
            if lingue:
                corpo["lingue"] = lingue
            if not nuovi:
                E.log("  nessuna versione buona: resta in revisione")
                continue
            r = api("/api/enigmi-rivisto", corpo)
            E.log(f"  rimandato all'admin: {r} ({len(nuovi)} indizi nuovi)")
            with open("rifai_fatti.txt", "a") as f:
                f.write(str(e["id"]) + "\n")
        except Exception as ex:
            E.log(f"  errore: {ex}")
        E.salva_avanzamento()
    E.log("rifai: fatto")


if __name__ == "__main__":
    main()
