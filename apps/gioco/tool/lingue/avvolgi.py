#!/usr/bin/env python3
"""Mette le frasi italiane dell'app dentro tr('...') così si possono tradurre.

Uso (dalla cartella apps/gioco):
    python3 tool/lingue/avvolgi.py lib/schermate/impostazioni.dart [altri file...]

Cosa fa, file per file:
1. trova le frasi per il giocatore (con spazi, maiuscola iniziale o accenti) e le avvolge in tr();
   `$x` e `${espr}` diventano segnaposti `{x}` con i valori passati a parte;
2. salta chiavi, percorsi, indirizzi, confronti (`== 'testo'`), chiavi di mappa, `case`,
   valori predefiniti dei parametri e righe con il commento `// no-tr`;
3. lancia `dart analyze` e toglie i `const` che non valgono più; dove non si può
   (es. `static const` di classe) rimette la frase com'era e la elenca alla fine.
Controllare sempre il diff: alcune frasi sono dati e non testo da tradurre.
"""
import json
import os
import re
import subprocess
import sys

LETTERE = 'A-Za-zÀ-ÖØ-öø-ÿ'


def scansiona(src):
    """Restituisce le stringhe letterali semplici: (inizio, fine, quote, raw, contenuto)."""
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith('//', i):
            j = src.find('\n', i)
            i = n if j < 0 else j
            continue
        if src.startswith('/*', i):
            j = src.find('*/', i + 2)
            i = n if j < 0 else j + 2
            continue
        if c in '\'"':
            raw = i > 0 and src[i - 1] == 'r' and (i < 2 or not re.match(r'[\w$]', src[i - 2]))
            inizio = i - 1 if raw else i
            if src.startswith(c * 3, i):
                j = src.find(c * 3, i + 3)
                i = n if j < 0 else j + 3
                continue
            j = i + 1
            prof = 0
            while j < n:
                d = src[j]
                if d == '\\' and not raw:
                    j += 2
                    continue
                if d == '$' and not raw and src.startswith('${', j):
                    # interpolazione: salta fino alla graffa giusta (anche con stringhe dentro)
                    k, p = j + 2, 1
                    while k < n and p:
                        if src[k] == '{':
                            p += 1
                        elif src[k] == '}':
                            p -= 1
                        elif src[k] in '\'"':
                            q = src[k]
                            k += 1
                            while k < n and src[k] != q:
                                k += 2 if src[k] == '\\' else 1
                        k += 1
                    j = k
                    continue
                if d == c or d == '\n':
                    break
                j += 1
            out.append((inizio, j + 1, c, raw, src[i + 1:j]))
            i = j + 1
            continue
        i += 1
    return out


def sembra_testo(t):
    if not re.search(f'[{LETTERE}]{{2,}}', t):
        return False
    if re.fullmatch(r'[\w.\-/:#?=&%]*', t) and not re.match(r'[A-ZÀ-Ý][a-zà-ÿ]', t):
        return False  # chiavi, percorsi, nomi tecnici
    if t.startswith(('http', 'assets/', '/api', 'package:', 'dart:')) or '://' in t:
        return False
    if re.fullmatch(r'[A-Z][a-z]+/[A-Z][a-z_]+|[\w-]+\.(png|jpg|webp|json|txt|gz|bin|mp3|wav)|Times New Roman|Bearer .*', t):
        return False  # fusi orari, nomi di file, caratteri
    if re.fullmatch(r'[A-Z0-9_]+', t) or re.fullmatch(r'[A-Za-z]+[a-z][A-Z]\w*', t):
        return False  # costanti e nomi tipo AffinitySans
    pulito = re.sub(r'\$\{[^}]*\}|\$\w+', '', t)
    # scritte in maiuscolo per il giocatore: «GRAN FINALE», «ROUND 1 DI 3»
    if re.fullmatch(r"[A-ZÀ-Ý0-9 ·'!?.,:%+\-]+", pulito.strip()) and re.search(r'[A-ZÀ-Ý]{2,} [A-ZÀ-Ý]{2,}', pulito):
        return True
    return bool(re.search(r'[a-zà-ÿ]{2,}', pulito)) and (' ' in pulito.strip() or re.match(r'[A-ZÀ-Ý]', pulito.strip()) or re.search('[à-ÿ]', pulito))


SALTA_PRIMA = re.compile(r'(==|!=|\bcase|\bimport|\bexport|\bpart|\bof|tr\(|trN\(|Key\(|debugPrint\(|print\(|startsWith\(|endsWith\(|contains\(|getString\(|setString\(|getBool\(|setBool\(|getInt\(|setInt\(|remove\(|[\w)\]]\[|@\w+\(|RegExp\(|\b(?:fontFamily|package|dove|id|tipo|chiave|voce|evento|rotta|route|semanticsIdentifier|restorationId)\s*:)\s*$')


def interpolazioni(t):
    """'Ciao $nome, ${a.b}' -> ('Ciao {nome}, {b}', {'nome': 'nome', 'b': 'a.b'})."""
    valori = {}

    def nome(espr):
        chiave = re.search(r"\[['\"](\w+)['\"]\]\s*(?:\?\?.*)?$", espr.strip())
        if ' ? ' in espr or '?\n' in espr:
            base_nome = 'testo'
        elif chiave:
            base_nome = chiave.group(1)
        else:
            base_nome = None
        senza_frasi = re.sub(r"'(?:[^'\\]|\\.)*'|\"(?:[^\"\\]|\\.)*\"", ' ', espr)
        base = [w for w in re.findall(r'[A-Za-z_]\w*', senza_frasi) if w not in ('true', 'false', 'null', 'is', 'as', 'Map', 'List', 'String', 'num', 'int')]
        n = base_nome or (base[-1].lstrip('_') if base else 'v')
        if n in ('length', 'toString', 'round', 'toInt', 'join', 'toStringAsFixed', 'abs'):
            n = base[-2].lstrip('_') if len(base) > 1 else 'v'
        n = n or 'v'
        n0, k = n, 2
        while n in valori and valori[n] != espr:
            n, k = f'{n0}{k}', k + 1
        valori[n] = espr
        return '{' + n + '}'

    out, i = [], 0
    while i < len(t):
        if t[i] == '\\':
            out.append(t[i:i + 2])
            i += 2
            continue
        if t.startswith('${', i):
            k, p = i + 2, 1
            while k < len(t) and p:
                p += {'{': 1, '}': -1}.get(t[k], 0)
                k += 1
            out.append(nome(t[i + 2:k - 1]))
            i = k
            continue
        m = re.match(r'\$([A-Za-z_]\w*)', t[i:])
        if m:
            out.append(nome(m.group(1)))
            i += len(m.group(0))
            continue
        out.append(t[i])
        i += 1
    return ''.join(out), valori


def unisci_attaccate(src):
    """'Prima parte ' 'seconda parte' -> 'Prima parte seconda parte' (stesse virgolette),
    così la frase intera diventa una sola chiave da tradurre."""
    while True:
        lit = scansiona(src)
        fatto = False
        for x, y in zip(lit, lit[1:]):
            tra = src[x[1]:y[0]]
            if x[3] or y[3] or x[2] != y[2] or tra.strip() != '' or '\n' not in tra and len(tra) > 1:
                continue
            if not (sembra_testo(x[4]) or sembra_testo(y[4])):
                continue
            src = src[:x[1] - 1] + y[4] + src[y[1] - 1:] if False else src[:x[1] - 1] + src[y[0] + 1:]
            fatto = True
            break
        if not fatto:
            return src


def avvolgi(src):
    src = unisci_attaccate(src)
    lit = scansiona(src)
    sostituzioni = []
    # zone da non toccare: tra «// no-tr: inizio» e «// no-tr: fine» (dati che il codice confronta;
    # si traducono dove si mostrano)
    zone = [(m.start(), src.find('// no-tr: fine', m.start())) for m in re.finditer(r'// no-tr: inizio', src)]
    for idx, (a, b, q, raw, t) in enumerate(lit):
        if raw or not sembra_testo(t):
            continue
        if any(z0 <= a <= (z1 if z1 >= 0 else len(src)) for z0, z1 in zone):
            continue
        riga_inizio = src.rfind('\n', 0, a) + 1
        riga_fine = src.find('\n', b)
        riga = src[riga_inizio:riga_fine if riga_fine >= 0 else len(src)]
        if 'no-tr' in riga or riga.lstrip().startswith(('import', 'export', 'part', '@')):
            continue
        prima = src[max(0, a - 40):a]
        if SALTA_PRIMA.search(prima):
            continue
        dopo = src[b:b + 3].lstrip()
        if dopo.startswith(':') and not re.search(r'\?\s*$', prima):
            continue  # chiave di mappa
        # frasi attaccate ('a' 'b') o con + : si lasciano a mano
        dopo_tutto = src[b:b + 200].lstrip()
        prima_tutto = src[max(0, a - 200):a].rstrip()
        if dopo_tutto[:1] in ('"', "'", '+') or dopo_tutto[:2] in ("r'", 'r"') or prima_tutto[-1:] in ('"', "'", '+'):
            continue
        # pattern di uno switch: 'testo' => ...
        if dopo_tutto.startswith('=>') or re.match(r'\|\|?\s*[\'"]', dopo_tutto):
            continue
        # interpolazioni con altre stringhe dentro: diventano un valore a parte
        # (le frasi lì dentro si avvolgono al giro dopo)
        # valore predefinito di un parametro: {String x = 'testo'} o {this.x = 'testo'}
        if re.search(r'this\.\w+\s*=\s*$', prima):
            continue
        if re.search(r'[\w>?]\s+\w+\s*=\s*$', prima) and _dentro_parametri(src, a):
            continue
        chiave, valori = interpolazioni(t)
        corpo = f'{q}{chiave}{q}'
        if valori:
            m = ', '.join(f"'{k}': {v}" for k, v in valori.items())
            nuovo = f'tr({corpo}, {{{m}}})'
        else:
            nuovo = f'tr({corpo})'
        sostituzioni.append((a, b, nuovo))
    for a, b, nuovo in reversed(sostituzioni):
        src = src[:a] + nuovo + src[b:]
    return src, len(sostituzioni)


def _dentro_parametri(src, pos):
    p = 0
    for i in range(pos - 1, max(0, pos - 3000), -1):
        c = src[i]
        if c in ')]}':
            p += 1
        elif c in '([{':
            if p == 0:
                return c == '{' and re.search(r'\(\s*[^()]*$', src[max(0, i - 200):i]) is not None or c == '['
            p -= 1
    return False


def togli_const(src, pos):
    """Toglie il `const` più vicino che racchiude la posizione. Vero se l'ha trovato."""
    m = re.search(r'\bconst\s+$', src[max(0, pos - 12):pos])
    if m:
        a = max(0, pos - 12) + m.start()
        return src[:a] + src[a + len(m.group(0)):], True
    p = 0
    i = pos - 1
    while i >= 0:
        c = src[i]
        if c in ')]}':
            p += 1
        elif c in '([{':
            if p == 0:
                prima = src[max(0, i - 160):i]
                m = re.search(r'\bconst\s+((?:[\w.]+\s*)?(?:<[^<>]*(?:<[^<>]*>[^<>]*)*>\s*)?)$', prima)
                if m:
                    a = max(0, i - 160) + m.start()
                    return src[:a] + src[a + 6:], True
                if re.search(r'\bconst\s*$', prima):
                    a = max(0, i - 160) + re.search(r'\bconst\s*$', prima).start()
                    return src[:a] + src[a + 6:], True
            else:
                p -= 1
        i -= 1
    return src, False


def offset(src, riga, col):
    righe = src.split('\n')
    return sum(len(r) + 1 for r in righe[:riga - 1]) + col - 1


def scarta_tr(src, pos):
    """Rimette com'era il tr() che contiene pos."""
    for m in re.finditer(r'tr\(', src):
        if m.start() > pos:
            break
        # trova la fine del tr(
        p, k = 1, m.end()
        while k < len(src) and p:
            if src[k] in '\'"':
                q = src[k]
                k += 1
                while src[k] != q:
                    k += 2 if src[k] == '\\' else 1
            elif src[k] == '(':
                p += 1
            elif src[k] == ')':
                p -= 1
            k += 1
        if m.start() <= pos < k:
            dentro = src[m.end():k - 1]
            lit = scansiona(dentro)
            if not lit:
                return src, False
            a, b, q, _, t = lit[0]
            mappa = re.search(r',\s*\{(.*)\}\s*$', dentro, re.S)
            if mappa:
                for k2, v in re.findall(r"'(\w+)':\s*([^,]+?)(?=,\s*'\w+':|$)", mappa.group(1).strip()):
                    t = t.replace('{' + k2 + '}', '${' + v.strip() + '}')
            return src[:m.start()] + q + t + q + src[k:], True
    return src, False


CONST_ERR = {'const_with_non_constant_argument', 'invalid_constant', 'non_constant_list_element',
             'non_constant_map_value', 'non_constant_map_element', 'non_constant_set_element',
             'const_initialized_with_non_constant_value', 'const_constructor_with_non_const_super',
             'const_eval_method_invocation', 'const_constructor_param_type_mismatch',
             'non_constant_case_expression', 'non_constant_default_value', 'const_constructor_with_field_initialized_by_non_const',
             'invalid_constant_value', 'const_constructor_field_type_mismatch', 'const_eval_type_bool_num_string',
             'non_constant_value_in_initializer', 'const_with_non_const'}


def analizza(file):
    r = subprocess.run(['dart', 'analyze', '--format=machine', file], capture_output=True, text=True)
    errori = []
    for l in (r.stdout + r.stderr).splitlines():
        parti = l.split('|')
        if len(parti) >= 8 and parti[0] == 'ERROR':
            errori.append((parti[2].lower(), int(parti[4]), int(parti[5]), parti[7]))
    return errori


def sistema(file):
    src = open(file, encoding='utf8').read()
    nuovo, n = avvolgi(src)
    if not n:
        print(f'{file}: niente da avvolgere')
        return
    if 'servizi/lingua.dart' not in nuovo and not file.endswith('lingua.dart') and not re.search(r'^part of ', nuovo, re.M):
        rel = os.path.relpath('lib/servizi/lingua.dart', os.path.dirname(file)).replace(os.sep, '/')
        ultimo = list(re.finditer(r"^import .*;$", nuovo, re.M))
        if ultimo:
            fine = ultimo[-1].end()
            nuovo = nuovo[:fine] + f"\nimport '{rel}';" + nuovo[fine:]
        else:
            nuovo = f"import '{rel}';\n" + nuovo
    open(file, 'w', encoding='utf8').write(nuovo)
    rimesse = []
    for giro in range(40):
        errori = analizza(file)
        if not errori:
            break
        cambiato = False
        src = open(file, encoding='utf8').read()
        # dal fondo verso l'inizio: così le posizioni degli errori più in alto restano giuste
        ordinati = sorted(errori, key=lambda e: -offset(src, e[1], e[2]))
        limite = None
        for codice, riga, col, msg in ordinati:
            pos = offset(src, riga, col)
            if limite is not None and pos >= limite:
                continue  # probabilmente nello stesso const appena tolto: si vede al giro dopo
            if codice in ('non_constant_default_value', 'non_constant_case_expression', 'const_initialized_with_non_constant_value'):
                src2, ok = scarta_tr(src, pos)
                if not ok and codice == 'const_initialized_with_non_constant_value':
                    # tutto l'inizializzatore: rimette ogni tr dentro fino alla fine dell'istruzione
                    fine = src.find(';', pos)
                    ok2 = False
                    while True:
                        m = re.search(r'tr\(', src[pos:fine])
                        if not m:
                            break
                        src, okk = scarta_tr(src, pos + m.start())
                        ok2 = ok2 or okk
                        fine = src.find(';', pos)
                    src2, ok = src, ok2
                if ok:
                    rimesse.append(f'{file}:{riga}')
            elif codice in CONST_ERR or 'const' in codice:
                src2, ok = togli_const(src, pos)
            else:
                continue
            if ok:
                src = src2
                cambiato = True
                limite = pos - 400
        if not cambiato:
            break
        open(file, 'w', encoding='utf8').write(src)
    errori = analizza(file)
    print(f'{file}: {n} frasi avvolte' + (f', {len(rimesse)} rimesse com\'erano' if rimesse else ''))
    for e in errori:
        print('   ERRORE da sistemare a mano:', e)
    for r in rimesse:
        print('   rimessa:', r)


if __name__ == '__main__':
    for f in sys.argv[1:]:
        sistema(f)
