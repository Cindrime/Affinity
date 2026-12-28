// Coordinate del visore, indipendenti dalle unità dei 160 modelli.
// La base rimane ferma mentre il premio si posa. Nessun aggiornamento per frame.
export function allestisci(T,mesh) {
  const oggetto=mesh.children[0];
  const box=new T.Box3().setFromObject(mesh,true);
  // Trasforma anche l'offset del centro, incluse le sculture asimmetriche.
  const scala=Math.min(.92,1.58/Math.max(.001,box.max.y-box.min.y));
  oggetto.scale.multiplyScalar(scala);
  oggetto.position.multiplyScalar(scala);
  oggetto.position.y+=(-.72-box.min.y*scala)/mesh.scale.x;
  const teca=new T.Group();
  teca.position.y=-.83;
  teca.rotation.x=.21;
  const bronzo=new T.MeshStandardMaterial({color:0xe9aa5a,metalness:.78,roughness:.27});
  const notte=new T.MeshStandardMaterial({color:0x191c45,metalness:.56,roughness:.32});
  const luce=new T.MeshBasicMaterial({color:0xffe6af});
  function disco(y,r,h,mat,base=r) {
    const m=new T.Mesh(new T.CylinderGeometry(r,base,h,56),mat);
    m.position.y=y;
    teca.add(m);
  }
  disco(-.067,.78,.062,notte,.83);
  disco(-.032,.78,.016,bronzo,.81);
  disco(.022,.72,.093,notte,.77);
  disco(.079,.74,.026,bronzo,.72);
  disco(.098,.69,.018,notte);
  // Ombra di contatto radiale su un solo disco, senza shadow map.
  const ombra=new T.Mesh(new T.CircleGeometry(.56,36),new T.ShaderMaterial({
    transparent:true,depthWrite:false,
    vertexShader:`varying vec2 pos;
      void main(){pos=uv-.5;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`,
    fragmentShader:`varying vec2 pos;
      void main(){gl_FragColor=vec4(.025,.01,.095,.8*(1.-smoothstep(.05,.5,length(pos))));}`
  }));
  ombra.rotation.x=-Math.PI/2;
  ombra.position.y=.112;
  teca.add(ombra);
  const anello=new T.Mesh(new T.TorusGeometry(.61,.009,5,64),luce);
  anello.rotation.x=Math.PI/2;
  anello.position.y=.11;
  teca.add(anello);
  const gemma=new T.Mesh(new T.OctahedronGeometry(.073),luce);
  gemma.position.set(0,.01,.77);
  gemma.scale.set(.74,1.3,.51);
  teca.add(gemma);
  return teca;
}
