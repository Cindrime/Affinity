import test from 'node:test';
import assert from 'node:assert/strict';
import {paginaSfida} from '../eco/imbuto.js';

test('Sfida · titolo e descrizione Open Graph in sei lingue',()=>{
  const titoli=new Set(),descrizioni=new Set();
  for(const lingua of ['it','en','es','fr','de','pt']){
    const html=paginaSfida({id:'demo',lingua,origine:'https://example.org',appStore:''});
    const campo=k=>html.match(new RegExp('property="og:'+k+'" content="([^"]+)"'))[1]
      .replace(/&(?:amp|lt|gt|quot|#39);/g,'_');
    const titolo=campo('title'),descrizione=campo('description');
    assert.ok(titolo.includes('Allusive'));
    assert.ok([...titolo].length<=60,lingua);
    assert.ok([...descrizione].length<=160,lingua);
    assert.equal(campo('url'),'https://example.org/e/demo');
    titoli.add(titolo);
    descrizioni.add(descrizione);
  }
  assert.equal(titoli.size,6);
  assert.equal(descrizioni.size,6);
});
