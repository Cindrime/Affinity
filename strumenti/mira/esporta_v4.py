import json, sys
r = json.load(open(sys.argv[1]))['tentativi'][int(sys.argv[3]) if len(sys.argv) > 3 else -1]
c = r['caso_it']; o = c['ossatura']; b = r['base']
n = {s['id']: s['nome'] for s in o['sospettati']}
L = ['# ' + o['titolo'], '', '**Ambientazione:** ' + o['ambientazione'], '', '**Vittima:** %s (%s)' % (o['vittima']['nome'], o['vittima']['ruolo']), '', '## Sospettati']
for s in b['sospettati']:
    L.append('- **%s** — %s. %s Alibi dichiarato: %s. Movente apparente: %s' % (s['nome'], s['ruolo'], s['descrizione'], s.get('alibi_dichiarato', ''), s.get('movente_apparente', '')))
L += ['', '## Soluzione (nascosta al giocatore)', '**Colpevole:** ' + n[o['colpevole_id']], '', '**Movente:** ' + o['movente'], '', '**Grande indizio:** ' + o.get('grande_indizio', ''), '', '**Spiegazione finale:** ' + o.get('spiegazione_finale', ''), '', '## Indizi per capitolo']
ti = {v['id']: ('VERO', v['fatto'], ('scagiona ' + ', '.join(n.get(i, i) for i in v['esclude_ids']) + ' insieme a ' + ', '.join(v['si_incrocia_con'])) if v['esclude_ids'] else 'legato al movente') for v in o['indizi_veri']}
ti.update({f['id']: ('FALSO', f['fatto'], 'pista contro ' + n.get(f['punta_a_id'], '') + ', smontata da ' + f['smentito_da']) for f in o['indizi_falsi']})
if o.get('falso_alibi'):
    fa = o['falso_alibi']; ti['F5'] = ('FALSO', fa['fatto'], 'falso alibi di ' + n.get(fa['scagiona_id'], '') + ', smontato dal grande indizio')
for k, cap in enumerate(o['capitoli']):
    L.append('### Capitolo %d — %s (parola nascosta: %s)' % (k + 1, cap.get('titolo', ''), c['parole'][k]))
    for i in cap['indizi']:
        L.append('- %s **%s**: %s _(%s)_' % (i, ti[i][0], ti[i][1], ti[i][2]))
L += ['', '## Introduzione', '', c['introduzione']]
for k, t in enumerate(c['capitoli']):
    L += ['', '## Capitolo %d' % (k + 1), '', t]
rev = r.get('revisione_2', r.get('revisione_1')) or {}
L += ['', '## Esiti dei controlli', '- Promosso: ' + ('sì' if r.get('promosso_it') else 'no'),
      '- Investigatore con gli indizi veri: colpevole %s, sicurezza %s%% (%s)' % (r['investigatore_A'].get('colpevole'), r['investigatore_A'].get('sicurezza'), 'giusto' if r['investigatore_A'].get('giusto') else 'sbagliato'),
      '- Investigatore cieco (indizi veri e falsi mescolati): punta su %s al %s%%' % (r['investigatore_cieco'].get('colpevole'), r['investigatore_cieco'].get('sicurezza')),
      '- Prova sui soli indizi, prima della storia: ' + json.dumps(r.get('prova_difficolta_ossatura'), ensure_ascii=False),
      '- Controlli automatici: ' + (', '.join(r['controlli_auto']) or 'tutti ok'), '- Revisora:']
for p in rev.get('problemi', []):
    L.append('  - [%s] %s' % (p.get('dove'), p.get('descrizione')))
open(sys.argv[2], 'w').write('\n'.join(L))
