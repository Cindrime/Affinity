import re,glob,json,sys
files=['worker.js']+sorted(glob.glob('eco/*.js'))
pat=re.compile(r'(?:errore:\s*|\bno\(\s*|messaggio:\s*|attivita\([^,()]+,\s*|clubDiario\([^,()]+,\s*|\btesto:\s*|premioStanza\([^,()]+,\s*[^,]+,\s*|\bcosa:\s*|\btentativo:\s*|\bevento\(\s*[^,()]+,\s*)(?=["`(])')
def expr_end(s,i):
    d=0;j=i
    while j<len(s):
        c=s[j]
        if c in '"\'`':
            q=c;j+=1
            while j<len(s) and s[j]!=q:
                if s[j]=='\\': j+=1
                j+=1
        elif c in '([{': d+=1
        elif c in ')]}':
            if d==0: return j
            d-=1
        elif c==',' and d==0: return j
        elif c=='\n' and d==0: return j
        j+=1
    return j
def parts(e):
    # split top-level by +
    out=[];d=0;cur='';i=0
    while i<len(e):
        c=e[i]
        if c in '"\'`':
            q=c;k=i+1
            while k<len(e) and e[k]!=q:
                if e[k]=='\\': k+=1
                k+=1
            cur+=e[i:k+1]; i=k+1; continue
        if c in '([{': d+=1
        if c in ')]}': d-=1
        if c=='+' and d==0: out.append(cur.strip()); cur=''
        else: cur+=c
        i+=1
    out.append(cur.strip()); return out
temi=set()
for f in files:
    s=open(f).read()
    for m in pat.finditer(s):
        i=m.end(); j=expr_end(s,i); e=s[i:j].strip()
        if e.startswith('('): continue
        ps=parts(e); t='';n=0;ok=True
        for p in ps:
            if re.fullmatch(r'"(?:[^"\\]|\\.)*"',p): t+=json.loads(p)
            elif re.fullmatch(r"'(?:[^'\\]|\\.)*'",p): t+=p[1:-1].replace("\\'","'")
            elif p.startswith('`'):
                tt=re.sub(r'\$\{[^}]*\}', lambda m:'{x}', p[1:-1]); t+=tt
            else: t+='{x}'
        if not re.search(r'[a-zà-ù]{3}',t): continue
        # numera i segnaposto
        k=[0]
        def num(m):
            k[0]+=1; return '{v%d}'%k[0]
        t=re.sub(r'\{x\}',num,t)
        temi.add(t)
json.dump(sorted(temi),open(sys.argv[1],'w'),ensure_ascii=False,indent=0)
print(len(temi))
