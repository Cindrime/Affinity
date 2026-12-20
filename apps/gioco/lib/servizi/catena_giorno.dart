import 'package:motore_gioco/motore_gioco.dart';

import 'frase_giorno.dart';

/// Stessa sfida da mezzanotte a mezzanotte a Roma, anche senza rete.
/// Si fissa alla partenza: il cronometro può proseguire nel giorno dopo.
class CatenaGiorno {
  final String giorno;
  final String partenza;
  const CatenaGiorno._(this.giorno, this.partenza);

  factory CatenaGiorno.inizio(DateTime ora) {
    final giorno = dataRoma(ora);
    // Contiamo le date, non le ore trascorse tra due mezzanotti locali.
    final data = DateTime.parse('${giorno}T00:00:00Z');
    final n = data.difference(DateTime.utc(2026)).inDays;
    return CatenaGiorno._(giorno, partenze[n % partenze.length]);
  }

  /// Si traduce per ID senza riordinare per parola o includere gli scaricati.
  /// Una copia incompleta può giocare in modalità libera, fuori classifica.
  String? parola(Catalogo catalogo, Sasd motore) {
    final e = catalogo.perId(partenza);
    if (e == null ||
        !e.disponibileIn(catalogo.lingua) ||
        e.parola.contains(' ') ||
        !motore.conosce(e.parola)) return null;
    return e.parola;
  }

  bool corrisponde(Map? dati) =>
      dati?['giorno'] == giorno && dati?['partenza'] == partenza;

  Map<String, String> toJson() => {'giorno': giorno, 'partenza': partenza};

  // Rotazione condivisa, indipendente dall'ordine e dalla dimensione del
  // catalogo. Queste partenze hanno almeno tre continuazioni valide tra le
  // parole incluse in ciascuno dei sei dizionari (catena_giorno_test).
  static const partenze = [
    'gen-0081176623181d6a7881', // candela
    'gen-0167fa89102534468ef0', // bicchiere
    'gen-01b569a9993053bf381b', // forchetta
    'gen-0743d2ce2c51e1a524e3', // pioggia
    'gen-0ff55f053bcd0d4a10af', // biscotto
    'gen-105ff44f17f79acbc69a', // orso
    'gen-121b32739510ece13f1e', // zebra
    'gen-137c37e2f716947e1b9c', // pentola
    'gen-16c7ae40cedb67f35488', // cioccolato
    'gen-198ab01e782d7167afa9', // formaggio
    'gen-21548bbda9d80674bda6', // aeroporto
    'gen-231dede6d33d8037e6f0', // farina
    'gen-284b3a1befdc4a95f53c', // uva
    'gen-294b4296ea60c7684637', // sedia
    'gen-2eec504c4ee87e4fe264', // autobus
    'gen-3172eee1073f180411a4', // limone
    'gen-3afe1552197839ba561a', // nebbia
    'gen-3e21805407b5a238ec5b', // coccinella
    'gen-424c65f08676e7e2fe89', // imbuto
    'gen-4861e8edda4abb4c87d3', // miele
    'gen-4ad3a448c41bd90a1eeb', // valigia
    'gen-52ec8ce504b0af2c4709', // fungo
    'gen-57b9e2c17936408eddbc', // lampada
    'gen-57bf8369c8fce571e919', // elefante
    'gen-581d2e1415f3564af1a6', // tromba
    'gen-592d334da5c2869bf20b', // lampone
    'gen-5b3dacb5c940d33d016a', // portafoglio
    'gen-6173105770dccca83f6a', // ciliegia
    'gen-64d50a288be4d8f12f5b', // pettine
    'gen-6668a2fb3c9ff40d16b6', // melanzana
    'gen-667e8729c70e0b14f5a2', // forbici
    'gen-6792bc54e98fafee8860', // caffè
    'gen-6c408fc510f05547e3dc', // asciugamano
    'gen-6d4639ec9751901f6648', // tamburo
    'gen-711d25c076fa4e13eaf3', // violino
    'gen-77a32118ee9af00203a7', // zanzara
    'gen-78c607087a5ab4470a1a', // orologio
    'gen-7db8843fa8cb8d0d2ed8', // aereo
    'gen-7ea02e7929f4776bafb6', // tavolo
    'gen-8107c3ece10fdb221371', // cipolla
    'gen-8276e931b155234f7eba', // lievito
    'gen-82ac14a9f4f62601cd44', // letto
    'gen-90533265dc77f668c23f', // lattuga
    'gen-979b8d35aaff4e56237f', // formica
    'gen-985bd4292d28cf79f5f9', // riso
    'gen-996c9ca2ada1c005cf2f', // tartaruga
    'gen-9c68b05c3103fc607536', // neve
    'gen-9eb1c8a412b75e179be8', // frittata
    'gen-a162531af12d7e10b238', // yogurt
    'gen-a4501cfb7ba5d19647f4', // torta
    'gen-a83166a9fc1ecbd92c84', // spaghetti
    'gen-b1907d5b0f4950a1c814', // specchio
    'gen-b340fdc451c5b72398b1', // camion
    'gen-b59172982ae5f5f6199b', // fragola
    'gen-b82722095a19b43aeaea', // anguria
    'gen-bdbe4d95cc13d1a9c559', // scoiattolo
    'gen-c0e6c1b531a05eb565c5', // farfalla
    'gen-c58a2bc4279670845b66', // latte
    'gen-c84aff1f124b05fd113a', // nuvola
    'gen-c8c8d10b03329288752b', // chitarra
    'gen-d204680823c1a7f58442', // trattore
    'gen-d290eb845eba75bea12f', // ragno
    'gen-d2ea81c6916d91034fe9', // pane
    'gen-d6bb09e8d22c458495d0', // cuscino
    'gen-d7ee9d963cb98c21ed0e', // aglio
    'gen-e2951b577398a69eaa50', // sapone
    'gen-e4d177f07a22dee72451', // carota
    'p003', // automobile
  ];
}
