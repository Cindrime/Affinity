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
    require(len(target)==1 and auto == target, "internal automatic distribution unavailable or ambiguous")
    return app, target[0]["id"], ids[0]

if __name__ == "__main__":
    require(os.environ["RAMO"]=="codex/r8-ios-local", "branch")
    require(os.environ["SOLO_CONTROLLO"]=="true","preflight only")
    inspect()
