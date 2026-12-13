import test from "node:test";
import assert from "node:assert/strict";
import {paginaSfida,LINGUE} from '../eco/imbuto.js';
test('anteprime di sfida leggibili e localizzate',()=>{
 const titoli=new Set();
 for(const lingua of LINGUE){
  const html=paginaSfida({id:'prova',lingua,origine:'https://cindrime.eu'});
  for(const [campo,max] of [['title',60],['description',160]]){
    const t=html.split('property="og:'+campo+'" content="')[1].split('"')[0].replace(/&[^;]+;/g,'x');
    assert.ok(t.length>0&&[...t].length<=max,lingua+' '+campo+' '+t.length);
    if(campo==='title') titoli.add(t);
  }
  assert.ok(html.includes('lang="'+lingua+'"'));
 }
 assert.equal(titoli.size,6);
});
