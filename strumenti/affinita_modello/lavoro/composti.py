# Parole composte e nomi comuni nelle 6 lingue da Wikidata (dati CC0). uso: composti.py uscita.json.gz
import json,gzip,sys,time,urllib.request,urllib.parse
L=['it','en','es','pt','fr','de']; Q={'it':'Q652','en':'Q1860','es':'Q1321','pt':'Q5146','fr':'Q150','de':'Q188'}
def sparql(q):
    for t in range(5):
        try:
            r=urllib.request.Request('https://query.wikidata.org/sparql',data=urllib.parse.urlencode({'query':q}).encode(),headers={'Accept':'text/tab-separated-values','User-Agent':'word-list-builder/1.0 (automated script)'})
            s=urllib.request.urlopen(r,timeout=90).read().decode()
            return [x.split('\t') for x in s.split('\n')[1:] if x]
        except Exception as e: print('riprovo',t,str(e)[:120],flush=True); time.sleep(15*(t+1))
    return None
def testo(x): return x.rsplit('@',1)[0].strip('"')
out={'voci':{},'lessemi':{}}
r=sparql('SELECT ?i ?n WHERE { ?i wdt:P8814 ?w; wikibase:sitelinks ?n }'); print('voci',r and len(r))
S={x[0].rsplit('/',1)[1].strip('>'):int(x[1].split('^')[0].strip('"')) for x in r or []}
out['siti']=S
for l in L:
    for k,p in (('nome','rdfs:label'),('altro','skos:altLabel')):
        r=sparql(f'SELECT ?i ?t WHERE {{ ?i wdt:P8814 ?w; {p} ?t. FILTER(LANG(?t)="{l}") }}'); print(l,k,None if r is None else len(r),flush=True)
        out['voci'][l+'-'+k]=[[x[0].rsplit('/',1)[1].strip('>'),testo(x[1])] for x in r or []]
    r=sparql(f'SELECT ?t (SAMPLE(?c) AS ?k) WHERE {{ ?x dct:language wd:{Q[l]}; wikibase:lemma ?t; wikibase:lexicalCategory ?c. FILTER(CONTAINS(STR(?t)," ") || CONTAINS(STR(?t),"-")) }} GROUP BY ?t'); print(l,'lessemi',None if r is None else len(r),flush=True)
    out['lessemi'][l]=[[testo(x[0]),x[1].rsplit('/',1)[1].strip('>')] for x in r or []]
json.dump(out,gzip.open(sys.argv[1],'wt',encoding='utf8'),ensure_ascii=False)
