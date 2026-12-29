"""TestFlight interno sul solo ramo R8. Nessuna modifica ai gruppi Apple o alle credenziali di firma."""
import os, sys, subprocess, base64, json, re, time
from codemagic_build import asc, cm, BUNDLE, REPO, GRUPPO, nome_gruppo, variabili, GRUPPO_TESTFLIGHT

GROUP = "allusive_r8_transfer_5248222"
KEY = "ALLUSIVE_R8_ONCE"
def require(ok, why):
    if not ok:
        sys.exit("R8CHECK " + why)
def read(path):
    code, r = asc("GET", "/v1/" + path)
    require(code == 200, "Apple HTTP " + str(code))
    require(not r.get("links", {}).get("next"), "Apple pagination")
    return r["data"]

def inspect():
    apps = read("apps?filter[bundleId]=" + BUNDLE)
    require(len(apps) == 1, "bundle")
    app = apps[0]["id"]
    groups = read("betaGroups?filter[app]=" + app + "&limit=200")
    internal = [g for g in groups if g["attributes"].get("isInternalGroup")]
    target = [g for g in internal if g["attributes"]["name"] == GRUPPO_TESTFLIGHT]
    auto = [g for g in internal if g["attributes"].get("hasAccessToAllBuilds")]
    print("R8CHECK groups",len(internal),"target",len(target),"auto",len(auto),"automatic_target",target == auto)
    code, body = cm("GET", "/apps")
    require(code == 200, "Codemagic HTTP "+str(code))
    ids = [a["_id"] for a in body.get("applications",[]) if REPO.lower() in json.dumps(a.get("repository",{})).lower()]
    require(len(ids)==1, "CM application")
    names = {v.get("key") or v.get("name") for v in variabili(ids[0]) if nome_gruppo(v)==GRUPPO}
    require({"APPLE_TEAM_ID","APP_STORE_CONNECT_KEY_IDENTIFIER","APP_STORE_CONNECT_ISSUER_ID","APP_STORE_CONNECT_PRIVATE_KEY","AEHTRA_DEPLOY_KEY","CERTIFICATE_PRIVATE_KEY"} <= names, "CM signing group incomplete")
    print("R8CHECK signing configured")
    require(len(target)==1 and target[0] in auto, "target unavailable")
    def members(g):
        return {t["id"] for t in read("betaGroups/"+g["id"]+"/betaTesters?limit=200")}
    intended = members(target[0])
    others = set().union(*(members(g) for g in auto if g not in target))
    print("R8CHECK testers",len(intended),"additional",len(others-intended))
    require(len(intended)==1 and not (others-intended),"unexpected audience")
    code,b=asc("GET",f"/v1/builds?filter[app]={app}&sort=-uploadedDate&limit=1")
    if code==200 and b.get("data"):
        current=b["data"][0]["id"]
        print("R8CHECK Apple",b["data"][0]["attributes"]["version"],b["data"][0]["attributes"]["processingState"])
        gid=target[0]["id"]
        for label,path in [("detail",f"builds/{current}/buildBetaDetail"),("release",f"builds/{current}/preReleaseVersion"),("membership",f"betaGroups/{gid}/builds?limit=200")]:
            status,data=asc("GET","/v1/"+path)
            print("R8CHECK check",label,status)
            if status==200 and label=="detail":
                print("R8CHECK internal",data["data"]["attributes"].get("internalBuildState"))
            if status==200 and label=="membership":
                print("R8CHECK linked",label,any(row["id"]==current for row in data["data"]))
    return app, target[0]["id"], ids[0]

def once(app):
    code,body=cm("GET",f"/apps/{app}/variables")
    require(code==200, "CM variables")
    rows=body if isinstance(body,list) else body.get("variables",body.get("data",[]))
    return [v for v in rows if nome_gruppo(v)==GROUP and (v.get("key") or v.get("name"))in (KEY,"R8_LOCATOR")]

def prepare(app):
    import tempfile
    require(not once(app),"transfer already present")
    with tempfile.TemporaryDirectory() as d:
        out = subprocess.run(["openssl","req","-x509","-newkey","rsa:3072","-nodes","-days","1","-subj","/CN=Allusive R8 temporary","-keyout",d+"/tmp.key","-outform","DER"],capture_output=True,check=True)
        with open(d+"/tmp.key") as f:
            code,_=cm("POST",f"/apps/{app}/variables",{"key":KEY,"value":f.read(),"group":GROUP,"secure":True})
        require(code in (200,201),"CM transfer setup HTTP "+str(code))
        print("R8PUBLIC "+base64.b64encode(out.stdout).decode())

def cleanup(app):
    for item in once(app):
        vid=item.get("id") or item.get("_id")
        require(vid,"transfer variable")
        code,_=cm("DELETE",f"/apps/{app}/variables/{vid}")
        require(code in (200,204),"CM transfer cleanup HTTP "+str(code))
    require(not once(app),"transfer cleanup")
    print("R8CHECK transfer removed")

if __name__ == "__main__":
    require(os.environ["RAMO"]=="codex/r8-ios-local", "branch")
    mode=os.environ["FASE"]
    _,_,app=inspect()
    if mode=="prepara": prepare(app)
    if mode=="pulizia": cleanup(app)

    if mode=="archivio":
        require(os.environ.get("SOLO_CONTROLLO")=="false","read-only")
        locator=os.environ["LOCATOR"]
        require(re.fullmatch(r"[a-zA-Z0-9+/]{512}",locator),"invalid envelope")
        rows=once(app)
        require(len(rows)==1 and (rows[0].get("key") or rows[0].get("name"))==KEY,"key missing")
        code,_=cm("POST",f"/apps/{app}/variables",{"key":"R8_LOCATOR","value":locator,"group":GROUP,"secure":True})
        require(code in (200,201),"envelope setup "+str(code))
        code,body=cm("POST","/builds",{"appId":app,"workflowId":"allusive-testflight",
            "branch":os.environ["RAMO"],"environment":{"variables":{
                "R8_UPLOAD":"internal","R9_EXPECTED_COMMIT":os.environ["GITHUB_SHA"]}}})
        require(code in (200,201),"build HTTP "+str(code))
        bid=body.get("buildId") or body.get("_id")
        require(bid and re.fullmatch("[a-f0-9]{24}",bid),"unknown build")
        print("R8CHECK build",bid)
    if mode=="stato":
        bid=os.environ["BUILD_ID"]
        require(re.fullmatch("[a-f0-9]{24}",bid),"invalid build")
        code,body=cm("GET",f"/builds/{bid}")
        require(code==200,"status HTTP "+str(code))
        b=body.get("build",body)
        require(b.get("appId")==app,"different application")
        print("R8CHECK status",b.get("status"))
        for i,a in enumerate(b.get("buildActions",[])):
            if a.get("status") not in (None,"skipped","pending"):
                print("R8CHECK step",i,a["status"],a.get("name","")[:40])
            if a.get("status")=="failed":
                print("R8CHECK fields"," ".join(k for k in a if re.fullmatch('[A-Za-z_]+',k)))
                for k in ('startedAt','finishedAt','startTime','endTime','duration','exitCode'):
                    if k in a and re.fullmatch('[0-9TZ:.-]+',str(a[k])):
                        print('R8CHECK',k,a[k])
                import urllib.parse, urllib.request
                link=a.get('logUrl') or ''
                if link.startswith('/') and not link.startswith('//'):link='https://api.codemagic.io'+link
                parts=urllib.parse.urlsplit(link)
                host=parts.hostname or ''
                print("R8CHECK host",".".join(host.split(".")[-2:]) if host else "empty")
                try:
                    from datetime import datetime
                    print('R8CHECK seconds',round((datetime.fromisoformat(a["finishedAt"])-datetime.fromisoformat(a["startedAt"])).total_seconds(),2))
                except Exception: print("R8CHECK time", str(a["startedAt"])[:26],str(a["finishedAt"])[:26])
                trace=""
                if (host=='codemagic.io' or host.endswith(('.codemagic.io','.amazonaws.com','.googleapis.com','.googleusercontent.com'))) and parts.scheme=='https':
                    class NoForward(urllib.request.HTTPRedirectHandler):
                        def redirect_request(self,*args):return None
                    hdr={'x-auth-token':os.environ['CM']} if host=='api.codemagic.io' else {}
                    try:
                        req=urllib.request.Request(link,headers=hdr)
                        with urllib.request.build_opener(NoForward).open(req,timeout=15) as r:
                            trace=r.read(2000000).decode(errors="replace")
                            print("R8CHECK length",len(trace))
                    except urllib.error.HTTPError as e:
                        print("R8CHECK log HTTP",e.code)
                for marker in ("Ricezione privata","invalid","error reading","command not found","No such file","line 4","line 5","line 6","line 7","line 8","line 9","exit code 1","RECEIVE","CM_COMMIT","CM_BRANCH","R9_EXPECTED_COMMIT","bad decrypt","bad key","unable to load","decrypt error","zstd","not found","Error decrypting","HTTP Error","Permission denied","error in cms",'HTTPError','URLError','SSLError','ValueError','CalledProcessError','FileNotFoundError','SyntaxError','TimeoutError','KeyError','unbound variable'):
                    if marker in trace:
                        print('R8CHECK error',marker)
        print('R8CHECK keys',' '.join(k for k in b if re.fullmatch('[A-Za-z_]+',k)))
