# Elenco delle parole del gioco SOLO dai file già pubblici di questa repo: vocabolari, parole nuove, risposte accettate degli enigmi importati.
import json,glob,unicodedata,sys
L=['it','en','es','pt','fr','de']; norm=lambda s:unicodedata.normalize('NFC',s).strip().lower().replace('’',"'")
def parole(A='.'):
    J=lambda f:json.load(open(A+'/'+f,encoding='utf8')); out={}
    imp=[e for f in sorted(glob.glob(A+'/strumenti/mira_import/enigmi/*.json')) for e in json.load(open(f,encoding='utf8'))]
    cor=[c for f in sorted(glob.glob(A+'/strumenti/mira_import/correzioni/*.json')) for c in json.load(open(f,encoding='utf8'))]
    el=J('apps/gioco/assets/dati/enigmi_lingue.json'); cat=J('apps/gioco/assets/dati/enigmi.json')
    for l in L:
        p='apps/gioco/assets/dati/' if l=='it' else f'data/motore/{l}/'
        w=[norm(x) for x in open(A+'/'+p+'vocabolario.txt',encoding='utf8').read().split('\n')]
        if l=='it': w+=map(norm,J('data/affinita/extra.json')); w+=[norm(e['parola']) for e in cat['enigmi']+cat.get('classicaExtra',[])]
        w+=map(norm,J(f'data/affinita/mira-srv/{l}/testa.json')['nuove'])
        for e in imp: w+=map(norm,((e.get('lingue') or {}).get(l) or {}).get('accettate',[]))
        for c in cor: w+=map(norm,((c.get('accettate') or {}).get(l) or {}).get('dopo',[])) if isinstance(c,dict) else []
        for x in el.values(): w+=map(norm,((x.get('lingue') or {}).get(l) or {}).get('accettate',[]))
        out[l]=list(dict.fromkeys(x for x in w if x))
    return out
if __name__=='__main__': print({l:len(v) for l,v in parole(sys.argv[1]).items()})
