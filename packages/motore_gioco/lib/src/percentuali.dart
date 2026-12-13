import 'dart:convert';
import 'package:archive/archive.dart' show GZipDecoder;
import 'dart:typed_data';

/// Righe precalcolate dal Worker, nello stesso ordine del vocabolario mobile.
class Percentuali {
  final Uint8List archivio;
  late final int parole;
  late final Map<String,int> extra;
  late final int _inizio;
  late final Map<String, dynamic> _righe;
  late final String firma;

  /// Versione dell'archivio (CRC + misura, da strumenti/prepara_percentuali.mjs). Null negli archivi
  /// di prima del 13/12/2026. È quella che il server mette nel manifesto di /api/affinita/archivio.
  late final String? contenuto;
  late final Set<String> idsEditoriali;
  final _recenti = <String, ByteData>{};

  Map<String, dynamic> _motivi = const {};

  Map<String, dynamic> _relazioni = const {};

  /// L'intestazione JSON in testa all'archivio (senza leggere le righe).
  static Map<String, dynamic> intestazione(Uint8List archivio) {
    if (archivio.length < 4) throw const FormatException('Archivio percentuali troppo corto');
    final n = ByteData.sublistView(archivio).getUint32(0, Endian.little);
    if (n <= 0 || 4 + n > archivio.length) throw const FormatException('Archivio percentuali rovinato');
    return Map<String, dynamic>.from(jsonDecode(utf8.decode(Uint8List.sublistView(archivio, 4, 4 + n))) as Map);
  }

  Percentuali(this.archivio, int base, [Uint8List? motivi]) {
    final n = ByteData.sublistView(archivio).getUint32(0, Endian.little);
    final j = intestazione(archivio);
    if (j['versione'] != 1) throw const FormatException('Archivio percentuali incompatibile');
    contenuto = j['contenuto'] as String?;
    final aggiunte = List<String>.from(j['extra'] as List);
    parole = base + aggiunte.length;
    extra = {for (var i=0; i<aggiunte.length; i++) aggiunte[i]: base+i};
    _inizio = 4+n;
    _righe = j['righe'] as Map<String, dynamic>;
    firma = j['vocabolario'] as String;
    if (motivi != null) {
      final dati = jsonDecode(utf8.decode(GZipDecoder().decodeBytes(motivi))) as Map;
      if (dati['firma'] == firma) {
        _motivi = dati['motivi'] as Map<String, dynamic>;
        _relazioni = dati['relazioni'] as Map<String, dynamic>? ?? const {};
      }
    }
    idsEditoriali = Set<String>.from(j['ids'] as List);
  }

  /// Vero se ogni riga sta dentro l'archivio e le prime e ultime si decomprimono alla misura giusta
  /// (controllo di un archivio scaricato prima di usarlo).
  bool get sano {
    try {
      final fine = archivio.length - _inizio;
      for (final v in _righe.values) {
        final l = v as List;
        final da = l[0] as int, n = l[1] as int;
        if (da < 0 || n <= 0 || da + n > fine) return false;
      }
      final chiavi = _righe.keys.toList();
      for (final p in {if (chiavi.isNotEmpty) chiavi.first, if (chiavi.isNotEmpty) chiavi.last}) {
        final l = _righe[p] as List;
        final start = _inizio + (l[0] as int);
        if (GZipDecoder().decodeBytes(Uint8List.sublistView(archivio, start, start + (l[1] as int))).length != 2 * parole) return false;
      }
      return chiavi.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// CRC-32 (come zip/gzip) in esadecimale di 8 cifre: lo stesso di strumenti/archivio_affinita.mjs.
  static String crc32(List<Uint8List> pezzi) {
    var c = 0xffffffff;
    for (final p in pezzi) {
      for (var i = 0; i < p.length; i++) {
        c = _tabella[(c ^ p[i]) & 255] ^ (c >> 8);
      }
    }
    return ((c ^ 0xffffffff) & 0xffffffff).toRadixString(16).padLeft(8, '0');
  }

  static final Uint32List _tabella = () {
    final t = Uint32List(256);
    for (var n = 0; n < 256; n++) {
      var c = n;
      for (var k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? 0xedb88320 ^ (c >> 1) : c >> 1;
      }
      t[n] = c;
    }
    return t;
  }();

  /// Una spiegazione dopo la partita richiede la coppia revisionata nel senso dell'enigma.
  String? spiegaLegame(String id, String soluzione, String parola) {
    if (!idsEditoriali.contains(id)) return null;
    final tipo = (_relazioni[soluzione] as Map?)?[parola];
    if (tipo == null) return null;
    if (soluzione == 'violino' && parola == 'archetto' && tipo == 'strumento') {
      return 'L’archetto sfrega le corde del violino e le fa vibrare.';
    }
    return switch (tipo) {
      'parte' || 'componente' => '«$parola» indica una parte di «$soluzione».',
      'materiale' || 'materia' || 'tessuto' => '«$parola» è un materiale con cui si può realizzare «$soluzione».',
      'contenuto' || 'carico' => '«$soluzione» può contenere o trasportare «$parola».',
      'ingrediente' => '«$parola» è un ingrediente usato per preparare «$soluzione».',
      'habitat' || 'rifugio' => '«$parola» è un luogo in cui si può trovare «$soluzione».',
      'strumento' || 'attrezzatura' => '«$parola» e «$soluzione» si usano insieme.',
      'variante' => '«$parola» indica un tipo particolare di «$soluzione».',
      'piccolo' => '«$parola» è il nome del piccolo di «$soluzione».',
      'scopo' => '«$parola» e «$soluzione» servono allo stesso scopo.',
      'contenitore' => '«$parola» può contenere «$soluzione».',
      'suono' => '«$parola» è il suono associato a «$soluzione».',
      _ => null,
    };
  }

  // Solo coppie direzionali revisionate per il significato del catalogo.
  String? legame(String id, String soluzione, String tentativo) {
    if (!idsEditoriali.contains(id)) return null;
    final tipo = (_relazioni[soluzione] as Map? ?? const {})[tentativo];
    return switch (tipo) {
      'variante' => 'Hai trovato un tipo più specifico',
      'scopo' => 'Serve allo stesso scopo',
      'piccolo' => 'Hai trovato il suo piccolo',
      'famiglia' => 'Hai trovato la famiglia a cui appartiene',
      'parte' || 'componente' => 'Hai trovato una sua parte',
      'materiale' || 'materia' || 'tessuto' => 'Hai trovato un materiale di cui è fatto',
      'contenuto' || 'carico' => 'Hai trovato qualcosa che può contenere',
      'habitat' || 'rifugio' => 'Hai trovato il luogo in cui vive',
      'ingrediente' => 'Hai trovato un ingrediente',
      'misura' => 'Hai trovato ciò che misura',
      'suono' => 'Hai riconosciuto il suo suono',
      'strumento' || 'attrezzatura' => 'Hai trovato uno strumento usato insieme',
      'rivestimento' => 'Hai trovato ciò che lo riveste',
      'produttore' => 'Hai trovato chi lo produce',
      'origine' => 'Hai trovato la sua origine',
      'contenitore' => 'Hai trovato ciò che lo contiene',
      _ => null,
    };
  }

  String? motivo(String soluzione, int indice) {
    final coppie = _motivi[soluzione] as List?;
    if (coppie == null) return null;
    var da = 0, a = coppie.length;
    while (da < a) {
      final m = (da + a) ~/ 2, codice = coppie[m] as int;
      final parola = codice ~/ 4;
      if (parola == indice) {
        return const ['Stesso contesto', 'Legame diretto', 'Categoria vicina', 'Significati vicini'][codice % 4];
      }
      if (parola < indice) { da = m + 1; } else { a = m; }
    }
    return null;
  }

  bool contiene(String parola) => _recenti.containsKey(parola) || _righe.containsKey(parola);

  void aggiungi(String parola, Uint8List dati) {
    if (dati.length != 2 * parole) throw const FormatException('Riga percentuali incompleta');
    if (_recenti.length >= 8) _recenti.remove(_recenti.keys.first);
    _recenti[parola] = ByteData.sublistView(dati);
  }

  double? leggi(String parola, int tentativo) {
    if (!_recenti.containsKey(parola)) {
      final loc = _righe[parola] as List?;
      if (loc == null) return null;
      final start = _inizio + (loc[0] as int);
      final blob = Uint8List.sublistView(archivio,start,start+(loc[1] as int));
      aggiungi(parola, Uint8List.fromList(GZipDecoder().decodeBytes(blob)));
    }
    return _recenti[parola]!.getUint16(2*tentativo,Endian.little) / 100;
  }
}
