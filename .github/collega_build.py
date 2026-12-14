"""Collega la build $BUILD alla versione App Store $VERSIONE (workflow collega-build)."""
import os, sys, time, jwt, requests

APP = '6844633164'  # Allusive su App Store Connect
API = 'https://api.appstoreconnect.apple.com/v1'


def token():
    return jwt.encode({'iss': os.environ['ISS'], 'iat': int(time.time()), 'exp': int(time.time()) + 1100,
                       'aud': 'appstoreconnect-v1'}, os.environ['P8'], algorithm='ES256',
                      headers={'kid': os.environ['KID'], 'typ': 'JWT'})


def chiama(metodo, percorso, **kw):
    r = requests.request(metodo, API + percorso, headers={'Authorization': 'Bearer ' + token()}, timeout=60, **kw)
    if r.status_code >= 400:
        print(f'::error::{metodo} {percorso} → {r.status_code}: {r.text[:800]}')
        sys.exit(1)
    return r.json() if r.text else {}


build, versione = os.environ['BUILD'].strip(), os.environ['VERSIONE'].strip()
b = None
for giro in range(80):  # fino a ~80 minuti
    d = chiama('GET', '/builds', params={'filter[app]': APP, 'filter[version]': build, 'limit': 5})['data']
    if d:
        b = d[0]
        stato = b['attributes']['processingState']
        print(f'build {build}: {stato}')
        if stato == 'VALID':
            break
        if stato in ('FAILED', 'INVALID'):
            print(f'::error::Apple ha segnato la build {build} {stato}')
            sys.exit(1)
    else:
        print(f'build {build}: non ancora arrivata')
    time.sleep(60)
else:
    print('::error::La build non è diventata VALID in tempo')
    sys.exit(1)

v = chiama('GET', f'/apps/{APP}/appStoreVersions', params={'filter[versionString]': versione, 'filter[platform]': 'IOS'})['data']
if not v:
    print(f'::error::Nessuna versione App Store {versione}')
    sys.exit(1)
vid = v[0]['id']
print('versione', versione, v[0]['attributes'].get('appStoreState'))
# conformità crittografia: solo HTTPS (come ITSAppUsesNonExemptEncryption = false)
if b['attributes'].get('usesNonExemptEncryption') is None:
    chiama('PATCH', f"/builds/{b['id']}", json={'data': {'type': 'builds', 'id': b['id'], 'attributes': {'usesNonExemptEncryption': False}}})
chiama('PATCH', f'/appStoreVersions/{vid}/relationships/build', json={'data': {'type': 'builds', 'id': b['id']}})
ora = chiama('GET', f'/appStoreVersions/{vid}/build')['data']
print(f"OK: versione {versione} → build {ora['attributes']['version']}")
