import baseEventiJson from "./eventi_5a.json" with { type: "json" };
import baseSfidaJson from "./sfida_diretta.json" with { type: "json" };
import {leggiRegola} from './regole_versionate_5a.js';
export const baseEventi = leggiRegola('eventi_5a', baseEventiJson);
export const baseSfida = leggiRegola('sfida_diretta', baseSfidaJson);
