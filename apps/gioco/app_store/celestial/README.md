# Allusive · Celestial Edition per App Store

**60 immagini per iPhone da 6,9″** · JPEG sRGB, 1320 × 2868 px. Dieci immagini per lingua, ordinate da 01 a 10. Seleziona un’immagine per aprirla a piena risoluzione.

[Italiano](../screenshots/it) · [English](../screenshots/en-US) · [Español](../screenshots/es-ES) · [Português](../screenshots/pt-BR) · [Français](../screenshots/fr-FR) · [Deutsch](../screenshots/de-DE)

## Serie italiana

| 1 · Partita | 2 · Vittoria |
| --- | --- |
| [![Partita](../screenshots/it/01_parola.jpg)](../screenshots/it/01_parola.jpg) | [![Vittoria](../screenshots/it/02_stelle.jpg)](../screenshots/it/02_stelle.jpg) |

| 3 · Duello | 4 · Due contro due |
| --- | --- |
| [![Duello](../screenshots/it/03_duello.jpg)](../screenshots/it/03_duello.jpg) | [![Due contro due](../screenshots/it/04_squadre.jpg)](../screenshots/it/04_squadre.jpg) |

| 5 · Battaglia | 6 · Detective |
| --- | --- |
| [![Battaglia](../screenshots/it/05_battaglia.jpg)](../screenshots/it/05_battaglia.jpg) | [![Detective](../screenshots/it/06_detective.jpg)](../screenshots/it/06_detective.jpg) |

| 7 · Avventura | 8 · Party |
| --- | --- |
| [![Avventura](../screenshots/it/07_avventura.jpg)](../screenshots/it/07_avventura.jpg) | [![Party](../screenshots/it/08_party.jpg)](../screenshots/it/08_party.jpg) |

| 9 · Daily | 10 · Costellazioni |
| --- | --- |
| [![Daily](../screenshots/it/09_daily.jpg)](../screenshots/it/09_daily.jpg) | [![Costellazioni](../screenshots/it/10_costellazione.jpg)](../screenshots/it/10_costellazione.jpg) |

## Dove stanno e come si caricano

Le immagini provengono dai widget Flutter di Allusive alla revisione [84ebdffd](https://github.com/Cindrime/Affinity/commit/84ebdffd9c7b8a2f659ba53e90805d0ac568848f) con tema iOS, dimensioni logiche 440 × 956 e densità 3×, catturate in un test Flutter su Linux. La grafica promozionale aggiunge all’esterno della schermata il titolo tradotto, il marchio A e le illustrazioni del gioco. Saldi, nomi, ricompense, stanza, classifica e progressi sono esempi locali.

- Dal 25/12/2026 hanno preso il posto delle vecchie serie in [`app_store/screenshots`](../screenshots): le carica il job «scheda» di `pubblica-store`, solo quando esiste una versione modificabile su App Store Connect.
- en-GB ed es-MX ereditano en-US ed es-ES.
- Integrità: `shasum -a 256 -c SHA256SUMS` da questa cartella.

## Rigenerazione facoltativa

I JPEG sono già inclusi. Per ripetere le catture sulla versione desiderata, nella copia completa del progetto con dipendenze Flutter installate, posizionati in `apps/gioco`. Servono i cataloghi `data/motore`, `eco/saghe/eredita-del-corvo.json` e le copertine in `contenuti/grafica/detective` alla radice del repository. Il test usa un profilo temporaneo isolato.

```sh
for lingua in it en es pt fr de
do
  AFFINITY_LINGUA="$lingua" flutter test --no-pub test/store_assets/catture.dart || exit 1
done
node tool/store/impagina_celestial.cjs
```

Per l’impaginazione servono Node.js, Playwright e Chromium. La versione usata di Playwright è 1.62.1. Si può scegliere un browser locale con la variabile `CHROMIUM`. Gli scatti grezzi restano in `build/celestial`. I titoli in `tool/store/titoli_celestial.json` usano `|` come a capo. La composizione avviene localmente con `tool/store/celestial.html` e non richiede un account attivo. I fotogrammi possono variare con animazioni e suggerimenti di gioco. Dopo ogni rigenerazione ricontrollare le immagini e aggiornare `SHA256SUMS` da questa cartella con `shasum -a 256 ../screenshots/*/*.jpg > SHA256SUMS`.
