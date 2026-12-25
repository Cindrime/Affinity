"""App Store Connect: legge lo stato di Allusive, prepara la versione nuova e la invia alla revisione.

MODO=stato   solo lettura
MODO=prepara crea la versione $VERSIONE se manca e collega la build $BUILD
             (testi e screenshot li carica poi pubblica-store con ios=false e scheda=true)
MODO=invia   invia alla revisione la versione preparata
MODO=tester  elenca i gruppi TestFlight; con l'email nell'input «tester» la invita nel gruppo esterno
I log sono pubblici: mai stampare contatto, account demo o note per i revisori.
"""
import json, os, pathlib, sys, time
import jwt, requests

APP = '6844633164'
API = 'https://api.appstoreconnect.apple.com'
META = pathlib.Path('apps/gioco/app_store/metadata')
MODO, BUILD, VERSIONE = (os.environ[k].strip() for k in ('MODO', 'BUILD', 'VERSIONE'))


def chiama(metodo, percorso, dati=None, ok404=False, **params):
    t = jwt.encode({'iss': os.environ['ISS'], 'iat': int(time.time()), 'exp': int(time.time()) + 1000,
                    'aud': 'appstoreconnect-v1'}, os.environ['P8'], algorithm='ES256',
                   headers={'kid': os.environ['KID'], 'typ': 'JWT'})
    r = requests.request(metodo, API + percorso, headers={'Authorization': 'Bearer ' + t}, timeout=60,
                         json={'data': dati} if dati is not None else None, params=params or None)
    if ok404 and r.status_code == 404:
        return {'data': None}
    if r.status_code >= 400:
        sys.exit(f'::error::{metodo} {percorso} → {r.status_code}: {r.text[:3000]}')
    return r.json() if r.text else {}


def versioni():
    return chiama('GET', f'/v1/apps/{APP}/appStoreVersions', limit=10, **{'filter[platform]': 'IOS'})['data']


def testi(vid):
    return chiama('GET', f'/v1/appStoreVersions/{vid}/appStoreVersionLocalizations', limit=50)['data']


def stato():
    for v in versioni()[:3]:
        a, vid = v['attributes'], v['id']
        b = chiama('GET', f'/v1/appStoreVersions/{vid}/build', ok404=True)['data']
        print(f"\nVERSIONE {a['versionString']} | {a.get('appVersionState') or a.get('appStoreState')} | rilascio {a.get('releaseType')}"
              f" | build {b['attributes']['version'] if b else 'nessuna'} | creata {a['createdDate']}")
        for l in testi(vid):
            t = l['attributes']
            foto = chiama('GET', f"/v1/appStoreVersionLocalizations/{l['id']}/appScreenshotSets", include='appScreenshots', limit=50)
            video = chiama('GET', f"/v1/appStoreVersionLocalizations/{l['id']}/appPreviewSets", include='appPreviews', limit=50)
            print(f"  {t['locale']}: descrizione {len(t.get('description') or '')}, chiavi {t.get('keywords')!r}, novità {len(t.get('whatsNew') or '')},"
                  f" foto {len(foto.get('included', []))}, video {len(video.get('included', []))}")
        r = chiama('GET', f'/v1/appStoreVersions/{vid}/appStoreReviewDetail', ok404=True)['data']
        if r:
            print('  dati per i revisori presenti:', {k: bool(x) for k, x in r['attributes'].items()})
        else:
            print('  dati per i revisori: MANCANO')
    print('\nBUILD')
    for b in chiama('GET', '/v1/builds', limit=5, sort='-uploadedDate', include='preReleaseVersion', **{'filter[app]': APP})['data']:
        a = b['attributes']
        print(' ', a['version'], a['processingState'], 'scaduta' if a['expired'] else 'attiva', a['uploadedDate'], 'crittografia', a.get('usesNonExemptEncryption'))
    print('\nINVII')
    for s in chiama('GET', '/v1/reviewSubmissions', limit=10, **{'filter[app]': APP})['data']:
        print(' ', s['id'], s['attributes']['state'], s['attributes'].get('submittedDate'))
    print('\nINFO APP')
    for i in chiama('GET', f'/v1/apps/{APP}/appInfos')['data']:
        ls = chiama('GET', f"/v1/appInfos/{i['id']}/appInfoLocalizations", limit=50)['data']
        print(' ', i['attributes'].get('state') or i['attributes'].get('appStoreState'), [l['attributes']['locale'] for l in ls])


def bozza():
    """La versione $VERSIONE, se è ancora modificabile."""
    for v in versioni():
        if v['attributes']['versionString'] == VERSIONE:
            st = v['attributes'].get('appVersionState') or v['attributes'].get('appStoreState')
            if st not in ('PREPARE_FOR_SUBMISSION', 'DEVELOPER_REJECTED', 'REJECTED', 'METADATA_REJECTED'):
                sys.exit(f'::error::la versione {VERSIONE} è {st}: non si tocca')
            return v['id']
    return None


def prepara():
    b = chiama('GET', '/v1/builds', limit=1, **{'filter[app]': APP, 'filter[version]': BUILD, 'filter[preReleaseVersion.version]': VERSIONE})['data']
    if not b or b[0]['attributes']['processingState'] != 'VALID' or b[0]['attributes']['expired']:
        sys.exit(f'::error::build {VERSIONE} ({BUILD}) non utilizzabile')
    vid = bozza()
    if not vid:
        copyright_ = (META / 'copyright.txt').read_text().strip()
        vid = chiama('POST', '/v1/appStoreVersions', {
            'type': 'appStoreVersions',
            'attributes': {'platform': 'IOS', 'versionString': VERSIONE, 'releaseType': 'AFTER_APPROVAL', 'copyright': copyright_},
            'relationships': {'app': {'data': {'type': 'apps', 'id': APP}}}})['data']['id']
        print('creata la versione', VERSIONE)
    chiama('PATCH', f'/v1/appStoreVersions/{vid}/relationships/build', {'type': 'builds', 'id': b[0]['id']})
    print('collegata la build', BUILD)


def account_demo(vid):
    """I revisori devono poter entrare: prova l'accesso con i dati salvati su App Store Connect."""
    a = chiama('GET', f'/v1/appStoreVersions/{vid}/appStoreReviewDetail')['data']['attributes']
    if not a.get('demoAccountName') or not a.get('demoAccountPassword'):
        sys.exit('::error::manca l\'account demo per i revisori')
    r = requests.post('https://cindrime.eu/api/acc/entra', timeout=60, headers={'User-Agent': 'Mozilla/5.0 verifica'},
                      json={'chi': a['demoAccountName'], 'password': a['demoAccountPassword']})
    try:
        ok = r.status_code == 200 and bool(r.json().get('token'))
    except ValueError:
        ok = False
    print('accesso con l\'account demo:', 'OK' if ok else f'NON riuscito (HTTP {r.status_code})')
    return ok


def invia():
    vid = bozza() or sys.exit(f'::error::manca la versione {VERSIONE}')
    b = chiama('GET', f'/v1/appStoreVersions/{vid}/build')['data']
    if not b or b['attributes']['version'] != BUILD:
        sys.exit(f'::error::alla versione {VERSIONE} non è collegata la build {BUILD}')
    for l in testi(vid):
        if not (l['attributes'].get('whatsNew') and l['attributes'].get('description')):
            sys.exit(f"::error::testi incompleti in {l['attributes']['locale']}")
    if not account_demo(vid):
        sys.exit(1)
    aperti = [s for s in chiama('GET', '/v1/reviewSubmissions', limit=20, **{'filter[app]': APP, 'filter[platform]': 'IOS'})['data']
              if s['attributes']['state'] == 'READY_FOR_REVIEW']
    sid = aperti[0]['id'] if aperti else chiama('POST', '/v1/reviewSubmissions', {
        'type': 'reviewSubmissions', 'attributes': {'platform': 'IOS'},
        'relationships': {'app': {'data': {'type': 'apps', 'id': APP}}}})['data']['id']
    if not chiama('GET', f'/v1/reviewSubmissions/{sid}/items')['data']:
        chiama('POST', '/v1/reviewSubmissionItems', {
            'type': 'reviewSubmissionItems',
            'relationships': {'reviewSubmission': {'data': {'type': 'reviewSubmissions', 'id': sid}},
                              'appStoreVersion': {'data': {'type': 'appStoreVersions', 'id': vid}}}})
    r = chiama('PATCH', f'/v1/reviewSubmissions/{sid}', {'type': 'reviewSubmissions', 'id': sid, 'attributes': {'submitted': True}})
    print('INVIATA:', r['data']['attributes'])


def tester():
    # l'email si legge dal file dell'evento, così non finisce nell'elenco delle variabili del log
    email = (json.load(open(os.environ['GITHUB_EVENT_PATH'])).get('inputs') or {}).get('tester', '').strip()
    if email:
        print(f'::add-mask::{email}')
    for g in chiama('GET', f'/v1/apps/{APP}/betaGroups', limit=50)['data']:
        a = g['attributes']
        n = len(chiama('GET', f"/v1/betaGroups/{g['id']}/betaTesters", limit=200)['data'])
        bb = chiama('GET', f"/v1/betaGroups/{g['id']}/builds", limit=200)['data'] if not a['isInternalGroup'] else []
        print(f"gruppo {a['name']!r}: {'interno' if a['isInternalGroup'] else 'esterno'}, tester {n}, build {sorted(b['attributes']['version'] for b in bb)[-5:]}, link pubblico {bool(a.get('publicLinkEnabled'))}")
    d = chiama('GET', '/v1/builds', limit=1, include='buildBetaDetail', **{'filter[app]': APP, 'filter[version]': BUILD})
    print('build', BUILD, [i['attributes'] for i in d.get('included', []) if i['type'] == 'buildBetaDetails'])
    r = chiama('GET', f'/v1/apps/{APP}/betaAppReviewDetail')['data']['attributes']
    print('dati revisione beta:', {k: bool(v) for k, v in r.items()})
    for l in chiama('GET', f'/v1/apps/{APP}/betaAppLocalizations')['data']:
        print('scheda beta', l['attributes']['locale'], {k: bool(v) for k, v in l['attributes'].items()})
    if not email:
        return
    if chiama('GET', '/v1/users', **{'filter[username]': email})['data']:
        print('è già utente del team App Store Connect')
    esterno = next((g for g in chiama('GET', f'/v1/apps/{APP}/betaGroups', limit=50)['data'] if not g['attributes']['isInternalGroup']), None)
    if not esterno:
        sys.exit('::error::nessun gruppo esterno')
    def cerca():
        return chiama('GET', '/v1/betaTesters', include='betaGroups', **{'filter[email]': email, 'filter[apps]': APP})
    c = cerca()
    print('prima:', [(t['attributes'].get('inviteType'), t['attributes'].get('state')) for t in c['data']],
          'gruppi', [g['attributes']['name'] for g in c.get('included', [])])
    if any(g['id'] == esterno['id'] for g in c.get('included', [])):
        print('è già nel gruppo')
    elif c['data']:
        chiama('POST', f"/v1/betaGroups/{esterno['id']}/relationships/betaTesters", [{'type': 'betaTesters', 'id': c['data'][0]['id']}])
    else:
        chiama('POST', '/v1/betaTesters', {'type': 'betaTesters', 'attributes': {'email': email},
               'relationships': {'betaGroups': {'data': [{'type': 'betaGroups', 'id': esterno['id']}]}}})
    for _ in range(6):
        time.sleep(5)
        dentro = chiama('GET', f"/v1/betaGroups/{esterno['id']}/betaTesters", limit=200)['data']
        t = next((t for t in dentro if (t['attributes'].get('email') or '').lower() == email.lower()), None)
        if t:
            break
    # quando Apple approva la build per i tester esterni, l'invito parte da solo
    for x in d.get('included', []):
        if x['type'] == 'buildBetaDetails' and not x['attributes'].get('autoNotifyEnabled'):
            r = chiama('PATCH', f"/v1/buildBetaDetails/{x['id']}", {'type': 'buildBetaDetails', 'id': x['id'], 'attributes': {'autoNotifyEnabled': True}})
            print('avviso automatico ai tester:', r['data']['attributes'])
    print('nel gruppo', esterno['attributes']['name'], ':', (t['attributes'].get('inviteType'), t['attributes'].get('state')) if t else 'NON trovato')


{'stato': stato, 'prepara': prepara, 'invia': invia, 'tester': tester}[MODO]()
if MODO in ('prepara', 'invia'):
    stato()
    if MODO == 'prepara':
        account_demo(bozza())
