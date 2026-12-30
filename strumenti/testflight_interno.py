"""TestFlight di Allusive senza trasferire pesi o modificare le credenziali."""
import json, os, re, sys
from codemagic_build import asc, cm, BUNDLE, REPO, GRUPPO, nome_gruppo, WORKFLOW

def check(ok, msg):
    if not ok:
        sys.exit('::error::' + msg)

def apple(path):
    code, r = asc('GET', '/v1/'+path)
    check(code==200, 'Apple HTTP '+str(code))
    return r

def run():
    branch='codex/testflight-senza-modello'
    check(os.environ['RAMO']==branch, 'Ramo errato')
    apps=apple('apps?filter[bundleId]='+BUNDLE)['data']
    check(len(apps)==1, 'Verificare app')
    app=apps[0]['id']
    uploads=apple(f'apps/{app}/buildUploads?limit=200')
    check(not uploads.get('links',{}).get('next'), 'Storico incompleto')
    prev=max(int(u['attributes']['cfBundleVersion']) for u in uploads['data'])
    print('Ultimo upload iOS',prev)
    latest=apple(f'builds?filter[app]={app}&sort=-uploadedDate&limit=1')['data'][0]
    info=latest['attributes']
    detail=apple('builds/'+latest['id']+'/buildBetaDetail')['data']['attributes']
    print('Apple',info['version'],info['processingState'],detail.get('internalBuildState'))
    certs=apple('certificates?limit=50')['data']
    print('Distribution', sum(c['attributes']['certificateType'] in ('DISTRIBUTION','IOS_DISTRIBUTION') for c in certs))
    code, body=cm('GET','/apps')
    check(code==200, 'Codemagic HTTP '+str(code))
    ids=[a['_id'] for a in body['applications'] if REPO.lower() in json.dumps(a.get('repository',{})).lower()]
    check(len(ids)==1,'Verificare progetto Codemagic')
    ident=ids[0]
    if os.environ.get('SOLO_CONTROLLO')!='false':
        code, data = cm('GET', f'/builds?appId={ident}&limit=10')
        if code==200:
            for item in data.get('builds',[]):
                if item.get('branch')!=branch:
                    continue
                print('Mac',item.get('status'))
                for i,step in enumerate(item.get('buildActions',[])):
                    if step.get('status') in ('in_progress','building','failed','finished'):
                        print('Fase',i,step.get('status'))
                break
        return
    check(prev==2519 and info['version']=='2519', 'Controllare numero build prima di inviare')
    code, vs=cm('GET',f'/apps/{ident}/variables')
    check(code==200, 'Variabili Codemagic non disponibili')
    names={v.get('key') or v.get('name') for v in (vs if isinstance(vs,list) else vs.get('variables',vs.get('data',[]))) if nome_gruppo(v)==GRUPPO}
    check({'APPLE_TEAM_ID','APP_STORE_CONNECT_KEY_IDENTIFIER','APP_STORE_CONNECT_ISSUER_ID','APP_STORE_CONNECT_PRIVATE_KEY','AEHTRA_DEPLOY_KEY','CERTIFICATE_PRIVATE_KEY'}<=names,'Firma Codemagic incompleta')
    code, data=cm('POST','/builds',{'appId':ident,'workflowId':WORKFLOW,'branch':branch,
         'environment':{'variables':{'ALLUSIVE_COMMIT':os.environ['GITHUB_SHA']}}})
    if code not in (200,201):
        tags=[k for k in ('billing','payment','limit','minutes','subscription','credit','quota','upgrade','balance','trial','plan','free','month','concurrent','disabled','expired') if k in str(data).lower()]
        sys.exit('::error::Codemagic HTTP '+str(code)+' '+','.join(tags))
    bid=data.get('buildId') or data.get('_id')
    check(bid and re.fullmatch('[a-f0-9]{24}',bid),'Controllare stato Codemagic')
    print(f'Build Codemagic https://codemagic.io/app/{ident}/build/{bid}')
