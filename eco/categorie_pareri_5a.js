import base from './categorie_pareri_5a.json' with {type:'json'};

export async function categoriePareri(st) {
  const stato = await st.get('categorie-pareri:v1') ?? base;
  return stato.attivo === true && base.version === 1 ? base.categorie : null;
}

export function categoriaParere(categorie, id) {
  return typeof id === 'string' && Object.hasOwn(categorie,id) ? id : 'altro';
}
