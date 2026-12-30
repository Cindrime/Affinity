"""Controlli App Store Connect. Non modifica gruppi, utenti o schede."""
import os
import sys
import time
import json
import urllib.request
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
    return body["data"]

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
        require(prev==2519, "ultimo upload diverso da 2519")
        devices=read("devices", allow_page=True, limit=1, **{"filter[platform]":"IOS","filter[status]":"ENABLED"})
        print("TESTFLIGHT Dispositivo sviluppo disponibile",bool(devices))
        with open(os.environ["GITHUB_ENV"],"a") as out:
            print("IOS_DEVICE="+str(int(bool(devices))),file=out)
