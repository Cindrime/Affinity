# Testi da verificare nell’interfaccia

Esegui `node tool/controlla_stringhe.mjs` dalla radice. Servono Node e Python 3.
Il comando elenca i numeri di riga relativi ad `apps/gioco`. Due occorrenze
sulla stessa riga contano separatamente.

La prima scansione ha trovato 316 candidati. Trenta etichette di uso frequente,
tra cui Annulla, Salva e le conferme di eliminazione, ora usano le traduzioni
già presenti nei cinque cataloghi. L’elenco sotto fotografa la seconda scansione.

Lo script esamina il primo argomento letterale di `Text` con lo scanner Dart
del progetto. Esclude commenti, interpolazioni senza testo, stringhe raw,
stringhe triple e righe con `// no-tr`. Non rileva il testo creato altrove.
Verifica ogni candidato prima di cambiarlo, perché potrebbe essere un nome
proprio o un termine tecnico.

## Righe da rivedere

Trovati 286 candidati in 11 file.

- `lib/schermate/admin.dart` (174)
  - 298, 344, 415, 431, 432, 456, 457, 461, 496, 503, 505, 507, 509, 511, 513
  - 514, 516, 532, 553, 569, 571, 604, 607, 611, 624, 625, 632, 633, 639, 646
  - 837, 866, 872, 878, 1020, 1044, 1045, 1049, 1100, 1183, 1197, 1209, 1291, 1296, 1325
  - 1697, 1699, 1784, 1826, 1881, 1885, 2010, 2020, 2046, 2062, 2088, 2113, 2169, 2251, 2257
  - 2263, 2270, 2271, 2278, 2293, 2294, 2298, 2324, 2375, 2377, 2395, 2397, 2467, 2583, 2620
  - 2629, 2689, 2695, 2706, 2727, 2752, 2757, 2767, 2778, 2827, 2829, 3037, 3038, 3041, 3042
  - 3067, 3130, 3169, 3173, 3190, 3197, 3207, 3329, 3359, 3361, 3363, 3369, 3468, 3470, 3500
  - 3502, 3585, 3587, 3594, 3595, 3605, 3606, 3610, 3631, 3632, 3649, 3651, 3655, 3716, 3717
  - 3762, 3788, 3801, 4065, 4097, 4111, 4186, 4259, 4294, 4303, 4308, 4317, 4326, 4332, 4342
  - 4469, 4475, 4484, 4495, 4546, 4551, 4557, 4579, 4582, 4588, 4675, 4683, 4685, 4689, 4693
  - 4708, 4873, 4909, 4987, 4992, 4993, 4996, 4998, 5009, 5013, 5017, 5020, 5024, 5037, 5041
  - 5053, 5063, 5087, 5146, 5150, 5221, 5223, 5227, 5288

- `lib/schermate/admin_aspetto.dart` (24)
  - 134, 359, 364, 384, 385, 401, 406, 414, 450, 541, 545, 547, 558, 565, 588
  - 602, 609, 653, 735, 737, 741, 766, 770, 773

- `lib/schermate/admin_copertine.dart` (11)
  - 115, 117, 134, 137, 198, 204, 232, 242, 259, 274, 285

- `lib/schermate/admin_diagnostica.dart` (2)
  - 321, 328

- `lib/schermate/admin_eta.dart` (2)
  - 21, 61

- `lib/schermate/admin_interruttori.dart` (7)
  - 74, 126, 128, 212, 220, 254, 282

- `lib/schermate/admin_revisione.dart` (11)
  - 83, 88, 113, 142, 243, 248, 286, 293, 356, 436, 453

- `lib/schermate/admin_studio.dart` (39)
  - 92, 257, 262, 263, 264, 265, 266, 269, 394, 397, 450, 484, 653, 700, 701
  - 720, 727, 831, 847, 1004, 1032, 1037, 1049, 1050, 1061, 1062, 1063, 1171, 1172, 1205
  - 1224, 1225, 1240, 1422, 1439, 1440, 1467, 1522, 1524

- `lib/schermate/amici.dart` (1)
  - 560

- `lib/widget/pannello_conferma_email.dart` (9)
  - 66, 75, 77, 80, 81, 95, 97, 103, 136

- `lib/widget/pannello_pubblicita.dart` (6)
  - 95, 97, 138, 147, 165, 169
