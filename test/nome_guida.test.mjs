// La guida si chiama Mira (26/12/2026): i testi già salvati col nome Surrexi si mostrano con quello nuovo.
import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { conNomeMira } from "../eco/nome_guida.js";
import { paginaInLingua } from "../eco/diario_lingue.js";

test("nome della guida: i testi salvati si aggiornano mentre si mostrano, i nickname no", () => {
  assert.equal(conNomeMira("Diario di Surrexi: SURREXI, «Surrexi». Surrexis Tagebuch"), "Diario di Mira: MIRA, «Mira». Miras Tagebuch");
  assert.equal(conNomeMira("@Surrexi e surrexi2 e xSurrexi"), "@Surrexi e surrexi2 e xSurrexi");
  assert.equal(conNomeMira(undefined), undefined);
  const p = { titolo: "Io, Surrexi", testo: "Sono Surrexi.", lingue: { en: { titolo: "I, Surrexi", testo: "I am Surrexi." } } };
  assert.deepEqual(paginaInLingua(p, "en"), { titolo: "I, Mira", testo: "I am Mira.", lingua: "en" });
  assert.deepEqual(paginaInLingua(p, "it"), { titolo: "Io, Mira", testo: "Sono Mira.", lingua: "it" });
  assert.equal(p.testo, "Sono Surrexi.", "il testo salvato non cambia");
});

test("nome della guida: Surrexi non torna nei testi che si vedono", () => {
  const radice = new URL("../", import.meta.url);
  const lingue = readdirSync(new URL("apps/gioco/assets/lingue/", radice)).filter((f) => f.endsWith(".json")).map((f) => "apps/gioco/assets/lingue/" + f);
  const legali = ["", "en/", "es/", "pt/", "fr/", "de/"].flatMap((l) => ["privacy.html", "termini.html", "supporto.html"].map((f) => "legale/" + l + f));
  for (const f of [...lingue, ...legali, "eco/config.js", "eco/interruttori.js", "eco/risposte_pronte.js", "app.webmanifest"]) {
    let t; try { t = readFileSync(new URL(f, radice), "utf8"); } catch (e) { continue; }
    assert.doesNotMatch(t, /(?<![\w])(?:Surrexi|SURREXI)(?![\w])/, f);
  }
});
