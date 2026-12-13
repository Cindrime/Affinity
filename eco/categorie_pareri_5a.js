import {categorie_pareri_5a as base} from './cataloghi_lotti_5a.js';

export async function categoriePareri(st) {
  const stato = await st.get('categorie-pareri:v1') ?? base;
  return stato.attivo === true && base.version === 1 ? base.categorie : null;
}

export function categoriaParere(categorie, id) {
  return typeof id === 'string' && Object.hasOwn(categorie,id) ? id : 'altro';
}
