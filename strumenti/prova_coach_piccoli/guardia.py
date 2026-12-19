"""Guardia delle frasi dei coach: regole fisse, niente intelligenza artificiale.
Restituisce (ok, motivo)."""
import re

NUM = {
 'it': ['zero','uno','due','tre','quattro','cinque','sei','sette','otto','nove','dieci','undici','dodici','tredici','quattordici','quindici','sedici','diciassette','diciotto','diciannove','venti'],
 'en': ['zero','one','two','three','four','five','six','seven','eight','nine','ten','eleven','twelve','thirteen','fourteen','fifteen','sixteen','seventeen','eighteen','nineteen','twenty'],
 'es': ['cero','uno','dos','tres','cuatro','cinco','seis','siete','ocho','nueve','diez','once','doce','trece','catorce','quince','dieciséis','diecisiete','dieciocho','diecinueve','veinte'],
 'pt': ['zero','um','dois','três','quatro','cinco','seis','sete','oito','nove','dez','onze','doze','treze','catorze','quinze','dezesseis','dezessete','dezoito','dezenove','vinte'],
 'fr': ['zéro','un','deux','trois','quatre','cinq','six','sept','huit','neuf','dix','onze','douze','treize','quatorze','quinze','seize','dix-sept','dix-huit','dix-neuf','vingt'],
 'de': ['null','eins','zwei','drei','vier','fünf','sechs','sieben','acht','neun','zehn','elf','zwölf','dreizehn','vierzehn','fünfzehn','sechzehn','siebzehn','achtzehn','neunzehn','zwanzig'],
}
DECINE = {
 'it': ['trenta','quaranta','cinquanta','sessanta','settanta','ottanta','novanta','cento'],
 'en': ['thirty','forty','fifty','sixty','seventy','eighty','ninety','hundred'],
 'es': ['treinta','cuarenta','cincuenta','sesenta','setenta','ochenta','noventa','cien'],
 'pt': ['trinta','quarenta','cinquenta','sessenta','setenta','oitenta','noventa','cem'],
 'fr': ['trente','quarante','cinquante','soixante','soixante-dix','quatre-vingt','quatre-vingt-dix','cent'],
 'de': ['dreißig','vierzig','fünfzig','sechzig','siebzig','achtzig','neunzig','hundert'],
}
# parole che sono anche articoli o altro: non contano come numeri
AMBIGUE = {'it': {'uno', 'sei'}, 'en': {'one'}, 'es': {'uno'}, 'pt': {'um'}, 'fr': {'un', 'six'}, 'de': {'eins', 'elf', 'acht'}}
VITTORIA = {'it': r'\b(hai vinto|vinto|vittoria|vinci)\b', 'en': r'\b(won|win|victory)\b', 'es': r'\b(ganaste|ganado|victoria)\b',
            'pt': r'\b(venceu|ganhou|vitória|venceste)\b', 'fr': r'\b(gagné|victoire)\b', 'de': r'\b(gewonnen|sieg)\b'}
SCONFITTA = {'it': r'\b(perso|persa|sconfitta|perdi)\b', 'en': r'\b(lost|lose|defeat)\b', 'es': r'\b(perdiste|perdido|derrota)\b',
             'pt': r'\b(perdeu|perdeste|derrota)\b', 'fr': r'\b(perdu|défaite)\b', 'de': r'\b(verloren|niederlage)\b'}
GENERE = {
 'it': r'\b(sei|eri|sia|sembri) (stat[oa]|pront[oa]|bravissim[oa]|brav[oa]|tornat[oa]|arrivat[oa]|vicin[oa]|sicur[oa]|stanc[oa])\b|\b(benvenut[oa]|bentornat[oa]|car[oa] giocator[e]|il giocatore|la giocatrice)\b|\b(vi|vostr[oaie]|voi)\b',
 'es': r'\b(bienvenid[oa]|list[oa]|cansad[oa]|segur[oa]|el jugador|la jugadora|usted)\b',
 'pt': r'\b(bem-vind[oa]|pront[oa]|cansad[oa]|o jogador|a jogadora|obrigad[oa])\b',
 'fr': r'\b(prête?|bienvenue?|revenue?|le joueur|la joueuse|vous|votre|vos)\b',
 'de': r'\b(der spieler|die spielerin|ihr|euch|lieber|liebe)\b|(?<!^)(?<![.!?] )\bSie\b',
 'en': r'\bthe player\b',
}
PAROLE = {
 'it': {'il','la','di','che','non','per','un','una','è','sei','hai','ti','con','oggi','ma','più','ci','lo'},
 'en': {'the','you','your','to','and','is','of','a','it','not','but','with','today','are','was'},
 'es': {'el','la','de','que','no','para','un','una','es','tu','te','con','hoy','pero','más','los','las','y'},
 'pt': {'o','a','de','que','não','para','um','uma','é','você','seu','sua','com','hoje','mas','mais','os','as','e'},
 'fr': {'le','la','de','que','ne','pas','pour','un','une','est','tu','te','ton','ta','avec','mais','plus','les','et'},
 'de': {'der','die','das','du','dich','dein','deine','und','ist','nicht','mit','heute','aber','mehr','ein','eine','zu'},
}
VIETATE = r'\b(merda|cazzo|stupid[oa]|idiota|cretin[oa]|fuck|shit|stupid|idiot|mierda|idiota|estúpid[oa]|porra|merde|connard|scheiße|idiot|dumm)\b'

def lingua_ok(t, lingua):
    w = re.findall(r"[a-zàâäçéèêëíìîïñóòôöúùûüß']+", t.lower())
    if not w:
        return False
    punti = {l: sum(1 for x in w if x in s) for l, s in PAROLE.items()}
    migliore = max(punti.values())
    return punti[lingua] >= migliore and (punti[lingua] > 0 or len(w) < 5)

def controlla(t, lingua, numeri, esito, adulto=True):
    """numeri: insieme di interi ammessi; esito: 'vinta', 'persa' o None."""
    if not t or t.startswith('ERRORE'):
        return False, 'vuota'
    if re.search(r'[\U0001F300-\U0001FAFF\u2600-\u27BF*#_\[\]]', t):
        return False, 'simboli'
    if re.match(r'^\s*(nova|atlas|loki|nyx|echo)\b\s*[:,-]', t, re.I):
        return False, 'nome davanti'
    if '...' in t or '\n' in t.strip():
        return False, 'forma'
    parole = len(t.split())
    if parole < 4 or parole > 26:
        return False, 'lunghezza'
    if len(re.findall(r'[.!?](\s|$)', t)) > 2:
        return False, 'troppe frasi'
    for n in re.findall(r'\d+', t):
        if int(n) not in numeri:
            return False, 'numero inventato'
    tl = t.lower()
    tu = re.sub(r'\b(' + '|'.join(DECINE[lingua]) + r')[\w]*(-\w+)?', ' ', tl)
    for i, nome in enumerate(NUM[lingua]):
        if nome in AMBIGUE[lingua]:
            continue
        if re.search(r'\b' + re.escape(nome) + r'\b', tu) and i not in numeri:
            return False, 'numero inventato (parola)'
    tl = re.sub(r'\b(per cento|percento|por ciento|por cento|pour cent|per cent|percent)\b', ' %', tl)
    for i, nome in enumerate(DECINE[lingua]):
        v = 30 + 10 * i
        if re.search(r'\b' + re.escape(nome), tl) and not any(v <= n < v + 10 for n in numeri):
            return False, 'numero inventato (parola)'
    if esito == 'persa' and re.search(VITTORIA[lingua], tl):
        return False, 'dice vinto ma era persa'
    if esito == 'vinta' and re.search(SCONFITTA[lingua], tl):
        return False, 'dice perso ma era vinta'
    if re.search(GENERE[lingua], t if lingua == 'de' else tl):
        return False, 'genere o forma sbagliata'
    if re.search(VIETATE, tl):
        return False, 'parola vietata'
    if not lingua_ok(t, lingua):
        return False, 'lingua sbagliata'
    return True, 'ok'
