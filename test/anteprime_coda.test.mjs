import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {paginaSfida, LINGUE} from '../eco/imbuto.js';
import {paginaDaily} from '../eco/daily_scheda.js';

const origine = 'https://allusive.test';
for (const lingua of LINGUE) {
  test('Metadati leggibili e misure reali di sfida e Daily in ' + lingua, async () => {
    const sfida = paginaSfida({origine, lingua, id:'abc', appStore:''});
    const daily = await paginaDaily(new Request(origine+'/daily/scheda/'+lingua+'/abc/1/2')).text();
    for (const html of [sfida, daily]) {
      function meta(nome) {
        const tag = html.match(new RegExp('<meta (?:property|name)="'+nome+'" content="([^"]+)"'));
        assert.ok(tag, nome);
        return tag[1];
      }
      assert.ok(meta('og:locale').startsWith(lingua+'_'));
      for (const rete of ['og','twitter']) {
        for (const campo of ['title','description']) {
          const testo = meta(rete+':'+campo);
          assert.doesNotMatch(testo, /undefined|null|�/);
          assert.ok(testo.trim().length > 0 && testo.length <= 200);
        }
      }
      assert.equal(meta('og:image:alt'), 'Allusive');
      assert.equal(meta('twitter:image'), meta('og:image'));
      const url = new URL(meta('og:image'));
      assert.equal(url.origin, origine);
      assert.equal(url.pathname, '/anteprima-allusive.png');
      assert.equal(meta('twitter:card'), 'summary_large_image');
      assert.equal(meta('og:image:width'), '1200');
      assert.equal(meta('og:image:height'), '630');
      const png = readFileSync(new URL('..'+url.pathname, import.meta.url));
      assert.equal(png.toString('ascii', 1, 4), 'PNG');
      assert.equal(+meta('og:image:width'), png.readUInt32BE(16));
      assert.equal(+meta('og:image:height'), png.readUInt32BE(20));
    }
  });
}
