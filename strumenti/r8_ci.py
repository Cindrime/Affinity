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
    _apple,_,app=inspect()
    if mode=="verifica":
        code,d=asc("GET",f"/v1/builds?filter[app]={_apple}&filter[version]=2520&include=buildBundles,preReleaseVersion")
        print("R8CHECK bundles",code)
        if code==200:
            for row in d.get('included',[]):
                if row["type"]=="preReleaseVersions": print("R8CHECK release",row["attributes"]["version"])
                if row["type"]!="buildBundles":continue
                print("R8CHECK bundle",row["attributes"].get("bundleType"))
                code,b=asc('GET','/v1/buildBundles/'+row["id"]+'/buildBundleFileSizes?limit=200')
                print("R8CHECK sizes",code)
                if code==200:
                    sizes=[r['attributes'] for r in b['data']]
                    print('R8CHECK count',len(sizes))
                    for x in sizes:
                        if x==sizes[0] or x.get('deviceModel') in ('iPhone15,3','iPhone 14 Pro Max'):
                            print('R8CHECK bytes',str(x.get('deviceModel')).replace(",","-"),x.get('osVersion'),x.get('downloadBytes'),x.get('installBytes'))

        code,d=asc("GET",f"/v1/apps/{_apple}/buildUploads?limit=200")
        require(code==200 and not d.get("links",{}).get("next"),"upload history incomplete")
        for item in sorted(d['data'],key=lambda r:int(r['attributes']['cfBundleVersion']),reverse=True)[:2]:
            a=item["attributes"]
            state=a.get("state",{})
            print("R8CHECK Apple upload",a["cfBundleVersion"],state.get("state") if isinstance(state,dict) else state)
        bid=os.environ.get("BUILD_ID")
        require(re.fullmatch("[a-f0-9]{24}",bid),"invalid build")
        code,b=cm("GET","/builds/"+bid)
        require(code==200,"CM status")
        current=b.get("build",b)
        require(current["appId"]==app,"app")
        print("R8CHECK Mac",current["status"])
        for j,step in enumerate(current["buildActions"]):
            if j>=25:print("R8CHECK Mac step",j,step.get("status"))
    if mode=="prepara": prepare(app)
    if mode=="pulizia":
        cleanup(app)
        certs=read("certificates?limit=50")
        print("R8CHECK Distribution",sum(c["attributes"].get("certificateType") in
            ("DISTRIBUTION","IOS_DISTRIBUTION") for c in certs))

    def no_upload():
        code,d=asc('GET',f'/v1/apps/{_apple}/buildUploads?limit=200')
        require(code==200 and not d.get("links",{}).get("next"),"upload history incomplete")
        nums=[int(row["attributes"]["cfBundleVersion"]) for row in d["data"]]
        print("R8CHECK latest upload", max(nums))
        require(max(nums)==2519,"verify new upload")
        code,d=asc('GET',f'/v1/builds?filter[app]={_apple}&sort=-uploadedDate&limit=1')
        require(code==200 and d["data"][0]["attributes"]["version"]=="2519","verify latest build")

    if mode=="archivio":
        require(os.environ.get("SOLO_CONTROLLO")=="false","read-only")
        rows=once(app)
        no_upload()
        locator=os.environ["LOCATOR"]
        require(re.fullmatch(r"[a-zA-Z0-9+/]{512}",locator),"invalid envelope")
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
                from datetime import datetime
                print("R8CHECK seconds",round((datetime.fromisoformat(a["finishedAt"])-datetime.fromisoformat(a["startedAt"])).total_seconds(),2))
                print("R8CHECK log",bool(a.get('logUrl')))
