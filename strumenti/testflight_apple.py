"""Controlli App Store Connect. Non modifica gruppi, utenti o schede."""
import os
import sys
import time
import json
import urllib.request
import urllib.error
import urllib.parse
import jwt
import ssl
import certifi

def require(condition, message):
    if not condition:
        sys.exit("TESTFLIGHT " + message)

def read(endpoint, *, allow_page=False, **params):
    url="https://api.appstoreconnect.apple.com/v1/"+endpoint+"?"+urllib.parse.urlencode(params)
    now=int(time.time())
    token=jwt.encode({"iss":os.environ["APP_STORE_CONNECT_ISSUER_ID"], "iat":now,
                      "exp":now+600, "aud":"appstoreconnect-v1"},
                     os.environ["APP_STORE_CONNECT_PRIVATE_KEY"].strip()+"\n",
                     algorithm="ES256", headers={"kid":os.environ["APP_STORE_CONNECT_KEY_IDENTIFIER"]})
    request=urllib.request.Request(url,headers={"Authorization":"Bearer "+token})
    with urllib.request.urlopen(request,timeout=30,context=ssl.create_default_context(cafile=certifi.where())) as response:
        body=json.load(response)
    require(allow_page or not body.get("links",{}).get("next"),"pagination")
    return body.get("included",[]) if params.get("include") else body["data"]

def audience(app, allow_same=False):
    groups=read("betaGroups",**{"filter[app]":app,"limit":200})
    automatic=[g for g in groups if g["attributes"].get("isInternalGroup") and
               g["attributes"].get("hasAccessToAllBuilds")]
    targets=[g for g in automatic if g["attributes"]["name"]=="Andrei"]
    require(len(targets)==1,"internal group")
    gid=targets[0]["id"]
    def members(group):
        return {row["id"] for row in read("betaGroups/"+group+"/betaTesters",limit=200)}
    expected=members(gid)
    require(len(expected)==1,"unexpected tester count")
    for g in automatic:
        if g["id"]!=gid:
            require(allow_same and members(g["id"])<=expected,"other automatic groups")
    return gid

def verify(app,gid,number,version):
    for attempt in range(60):
        rows=read("builds",**{"filter[app]":app,"filter[version]":number,"limit":200})
        for row in rows:
            ident=row["id"]
            release=read("builds/"+ident+"/preReleaseVersion")
            if release["attributes"]["version"]!=version:
                continue
            state=row["attributes"]["processingState"]
            print("TESTFLIGHT Apple",number,state,flush=True)
            require(state not in ("FAILED","INVALID"),"processing")
            if state!="VALID": continue
            require(not row["attributes"]["expired"],"expired")
            associated=read("betaGroups/"+gid+"/builds",limit=200,allow_page=True)
            beta=read("builds/"+ident+"/buildBetaDetail")["attributes"]["internalBuildState"]
            print("TESTFLIGHT internal",beta,flush=True)
            if beta=="IN_BETA_TESTING" and any(b["id"]==ident for b in associated):
                print("TESTFLIGHT Andrei available",version,number)
                return
        time.sleep(45)
    sys.exit("TESTFLIGHT availability unconfirmed")

if __name__=="__main__":
    apps=read("apps",**{"filter[bundleId]":"com.affinityla.affinity"})
    require(len(apps)==1,"bundle")
    app=apps[0]["id"]
    group=audience(app, allow_same=True)
    if sys.argv[1]=="status":
        verify(app,group,os.environ["AFFINITY_BUILD"],os.environ["AFFINITY_VERSIONE"])
    elif sys.argv[1]=="candidato":
        # Non sovrascrivere una build assegnata da un altro ramo.
        uploads=read(f"apps/{app}/buildUploads", limit=200)
        prev=max(int(u["attributes"]["cfBundleVersion"]) for u in uploads)
        number=int(os.environ["CANDIDATA"])
        require(prev in (number-1,number), "verificare ultimo upload")
        # La firma cloud apre già una pratica durante export, prima dell'invio del file.
        for u in uploads:
            a=u["attributes"]
            if int(a["cfBundleVersion"])==number:
                state=a["state"]
                require((state.get("state") if isinstance(state,dict) else state)=="AWAITING_UPLOAD"
                        and not a.get("uploadedDate") and a["cfBundleShortVersionString"]=="1.26.4",
                        "caricamento già avviato")
        require(not read("builds",**{"filter[app]":app,"filter[version]":number}), "build già presente")
        devices=read("devices", allow_page=True, limit=1, **{"filter[platform]":"IOS","filter[status]":"ENABLED"})
        print("TESTFLIGHT Dispositivo sviluppo disponibile",bool(devices))
        with open(os.environ["GITHUB_ENV"],"a") as out:
            print("IOS_DEVICE="+str(int(bool(devices))),file=out)
    elif sys.argv[1]=="riscontro":
        uploads=read(f"apps/{app}/buildUploads",limit=200)
        for u in sorted(uploads,key=lambda x:int(x["attributes"]["cfBundleVersion"]),reverse=True)[:3]:
            a=u["attributes"]
            state=a.get('state')
            print("TESTFLIGHT upload",a.get("cfBundleShortVersionString"),a["cfBundleVersion"],state.get("state") if isinstance(state,dict) else state,a.get('createdDate'),a.get('uploadedDate'))
        builds=read("builds",allow_page=True,limit=3,sort="-uploadedDate",**{"filter[app]":app})
        groupbuilds=read(f"betaGroups/{group}/builds",allow_page=True,limit=200)
        for row in builds[:2]:
            bid=row["id"]
            num=row["attributes"]["version"]
            detail=read(f"builds/{bid}/buildBetaDetail")["attributes"]
            print("TESTFLIGHT build",num,row["attributes"]["processingState"],detail["internalBuildState"],"Andrei",any(b["id"]==bid for b in groupbuilds))
            if int(num)<2520:continue
            bundles=read("builds",include="buildBundles",**{"filter[app]":app,"filter[version]":num})
            for b in bundles:
                if b["attributes"].get("bundleType")!="APP":continue
                try:
                    sizes=[r["attributes"] for r in read("buildBundles/"+b["id"]+"/buildBundleFileSizes",limit=200,allow_page=True)]
                except urllib.error.HTTPError as ex:
                    print("TESTFLIGHT dimensioni non disponibili",ex.code)
                    continue
                for field in ("downloadBytes","installBytes"):
                    ns=[x[field] for x in sizes if x.get(field)]
                    if ns: print("TESTFLIGHT",num,field,len(ns),min(ns),max(ns))
