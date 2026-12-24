"""App Store Connect: legge lo stato di Allusive, prepara la versione nuova e la invia alla revisione.

MODO=stato   solo lettura
MODO=prepara crea la versione $VERSIONE se manca, scrive novità e parole chiave, collega la build $BUILD
MODO=invia   invia alla revisione la versione preparata
I log sono pubblici: mai stampare contatto, account demo o note per i revisori.
"""
import os, pathlib, sys, time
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


if MODO == 'stato':
    stato()
else:
    sys.exit('::error::modo non ancora disponibile')
