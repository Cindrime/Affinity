import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'dart:async';
import '../servizi/effetti.dart';
import '../servizi/voce.dart';
import '../servizi/lingua.dart';
import 'package:motore_gioco/motore_gioco.dart' show senzaAccenti;

/// Tastiera interna di Allusive, disposta come quella dell'iPhone (dicembre 2026, richiesta dei giocatori):
/// tasti più alti che larghi, seconda riga rientrata, microfono e cancella ai lati della terza riga,
/// spazio largo e «Invia» in basso. Le lettere accentate si scelgono tenendo premuta la lettera
/// (come su iOS): così non serve più la riga fissa degli accenti e i tasti restano grandi.
class Tastiera extends StatelessWidget {
  final void Function(String lettera) onLettera;
  final VoidCallback onCancella;
  final VoidCallback onInvio;
  final bool attiva;
  final bool ampia;
  /// Altezza massima di un tasto, decisa dalla partita in base allo spazio libero (null = solo in base alla larghezza).
  final double? altezzaTasto;

  /// Attaccata al fondo dello schermo come quella di sistema: senza cornice, da bordo a bordo,
  /// con lo spazio della barra Home sotto ([margineBasso]).
  final bool aFondo;
  final double margineBasso;

  /// Parola dettata con il microfono: la riceve e la invia; restituisce false per smettere di ascoltare.
  /// Se manca, la parola entra lettera per lettera con [onLettera] e parte [onInvio].
  final bool Function(String parola)? onDettata;
  const Tastiera({super.key, required this.onLettera, required this.onCancella, required this.onInvio, this.attiva = true, this.ampia = false, this.onDettata, this.altezzaTasto, this.aFondo = false, this.margineBasso = 0});

  static const _righe = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
  /// Le lettere accentate della lingua del gioco (6 lingue, dicembre 2026): in inglese nessuna.
  /// Si raggiungono tenendo premuta la lettera base (vedi [varianti]).
  static const accentiPerLingua = {
    'it': ['à', 'è', 'é', 'ì', 'ò', 'ù', "'"],
    'en': <String>[],
    'es': ['á', 'é', 'í', 'ó', 'ú', 'ñ', 'ü'],
    'pt': ['á', 'â', 'ã', 'à', 'ç', 'é', 'ê', 'í', 'ó', 'ô', 'õ', 'ú'],
    'fr': ['é', 'è', 'ê', 'à', 'â', 'ç', 'î', 'ï', 'ô', 'û', 'ù', 'ë', 'œ', "'"],
    'de': ['ä', 'ö', 'ü', 'ß'],
  };

  /// Per ogni lettera, le sue varianti accentate nella lingua [lingua] (pressione lunga).
  static final _perLingua = <String, Map<String, List<String>>>{};

  static Map<String, List<String>> varianti(String lingua) {
    final codice = accentiPerLingua.containsKey(lingua) ? lingua : 'it';
    return _perLingua.putIfAbsent(codice, () => _preparaVarianti(codice));
  }

  static Map<String, List<String>> _preparaVarianti(String lingua) {
    final m = <String, List<String>>{};
    for (final a in accentiPerLingua[lingua] ?? accentiPerLingua['it']!) {
      if (a == "'") continue;
      m.putIfAbsent(senzaAccenti(a)[0], () => []).add(a);
    }
    return Map.unmodifiable({
      for (final e in m.entries) e.key: List<String>.unmodifiable(e.value),
    });
  }

  /// Le lingue con l'apostrofo hanno un tasto apostrofo accanto allo spazio.
  static bool get conApostrofo => _accenti.contains("'");

  /// Righe di tasti: sempre 4, come sull'iPhone (gli accenti non occupano più una riga).
  static int get righeTasti => 4;
  static List<String> get _accenti => accentiPerLingua[Lingua.codice.value] ?? accentiPerLingua['it']!;

  /// Altezza di un tasto rispetto alla larghezza (iPhone: circa 42 × 32 punti).
  static const proporzione = 1.32;

  @override
  Widget build(BuildContext context) {
    final varianti = Tastiera.varianti(Lingua.codice.value);
    final tastiera = Container(
      padding: aFondo
          ? EdgeInsets.fromLTRB(2, 7, 2, 4 + margineBasso)
          : EdgeInsets.fromLTRB(ampia ? 3 : 4, 6, ampia ? 3 : 4, 6),
      decoration: BoxDecoration(
        borderRadius: aFondo ? const BorderRadius.vertical(top: Radius.circular(14)) : BorderRadius.circular(18),
        border: aFondo
            ? const Border(top: BorderSide(color: Color(0x66E3C47C), width: .8))
            : Border.all(color: const Color(0xB8E3C47C), width: 1.15),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xF2262049), Color(0xF5141331), Color(0xF80B0C22)]),
        boxShadow: const [BoxShadow(color: Color(0x553F83C8), blurRadius: 18, offset: Offset(0, -2))],
      ),
      child: LayoutBuilder(builder: (c, box) {
        final u = box.maxWidth / 10;
        final alto = u * proporzione;
        final h = altezzaTasto == null ? alto.clamp(36.0, 58.0) : math.min(alto, altezzaTasto!.clamp(32.0, 58.0));
        final speciale = const LinearGradient(colors: [Color(0xFF285B69), Color(0xFF1E354B)]);
        Widget tasto(String t, VoidCallback f, {double flex = 1, IconData? icona, Gradient? sfondo, List<String> altre = const [], bool invio = false}) => SizedBox(
              width: u * flex,
              height: h + 10,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3.5),
                child: Semantics(button: true, enabled: attiva, excludeSemantics: true,
                  label: icona == Icons.backspace_outlined ? tr("Cancella") : icona == Icons.mic_none_rounded ? tr("Detta una parola") : t,
                  onTap: attiva ? f : null,
                  // VoiceOver non può tenere premuto: le lettere accentate sono azioni del tasto (scorri su/giù)
                  customSemanticsActions: attiva && altre.isNotEmpty
                      ? {for (final v in altre) CustomSemanticsAction(label: v): () => onLettera(v)}
                      : null,
                  hint: altre.isEmpty ? null : tr('Scorri su o giù per le lettere accentate'),
                  child: _Tasto(
                  attiva: attiva,
                  invio: invio,
                  ripeti: icona == Icons.backspace_outlined,
                  lettera: icona == null && t.length == 1 ? t : null,
                  varianti: altre,
                  onPremi: f,
                  onVariante: (v) {
                    onCancella();
                    onLettera(v);
                  },
                  sfondo: sfondo ?? (icona != null ? speciale : null),
                  luminosa: ampia,
                  child: icona != null
                      ? Icon(icona, color: Colors.white, size: h * .5)
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(t, maxLines: 1, style: TextStyle(
                            fontSize: t.length > 1 ? math.min(17, h * .4) : h * .56,
                            fontWeight: t.length > 1 ? FontWeight.w700 : FontWeight.w500,
                            color: invio ? const Color(0xFF24163F) : Colors.white,
                            shadows: invio ? null : const [Shadow(color: Color(0x99151931), blurRadius: 2)],
                          )),
                        ),
                )),
              ),
            );
        Widget lettera(String l) => tasto(l, () => onLettera(l), altre: varianti[l] ?? const []);
        Widget riga(List<Widget> t) => Row(mainAxisAlignment: MainAxisAlignment.center, children: t);
        void detta() {
          dettaParole(context, (w) {
            if (!attiva) return false;
            if (onDettata != null) return onDettata!(w);
            for (final l in w.split('')) {
              onLettera(l);
            }
            onInvio();
            return true;
          });
        }
        return Column(mainAxisSize: MainAxisSize.min, children: [
          riga([for (final l in _righe[0].split('')) lettera(l)]),
          riga([for (final l in _righe[1].split('')) lettera(l)]),
          riga([
            tasto('', detta, flex: 1.35, icona: Icons.mic_none_rounded),
            SizedBox(width: u * .15),
            for (final l in _righe[2].split('')) lettera(l),
            SizedBox(width: u * .15),
            tasto('', onCancella, flex: 1.35, icona: Icons.backspace_outlined),
          ]),
          riga([
            if (conApostrofo) tasto("'", () => onLettera("'"), flex: 1.5, sfondo: speciale),
            tasto(tr('spazio'), () => onLettera(' '), flex: conApostrofo ? 5.5 : 7),
            tasto(tr('Invia'), onInvio, flex: 3, invio: true, sfondo: const LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF0BE), Color(0xFFF3BA63)])),
          ]),
        ]);
      }),
    );
    if (!kIsWeb) return tastiera;
    return _TastieraFisica(
      attiva: attiva,
      onLettera: onLettera,
      onCancella: onCancella,
      onInvio: onInvio,
      accettata: (l) => RegExp(r"^[a-z' ]$").hasMatch(l) || _accenti.contains(l),
      child: tastiera,
    );
  }
}

/// Tastiera del computer (gioco nel browser). Ascolta i tasti per tutta la schermata, non solo quando
/// la tastiera ha il focus: prima, dopo aver toccato «Indizio» (o un altro pulsante) le lettere andavano
/// al pulsante e Invio lo ripremeva, comprando un altro indizio (QA 7/12, visto in Solo, Lampo, Tutorial, duelli).
class _TastieraFisica extends StatefulWidget {
  final bool attiva;
  final void Function(String lettera) onLettera;
  final VoidCallback onCancella, onInvio;
  final bool Function(String lettera) accettata;
  final Widget child;
  const _TastieraFisica({required this.attiva, required this.onLettera, required this.onCancella, required this.onInvio,
    required this.accettata, required this.child});
  @override
  State<_TastieraFisica> createState() => _TastieraFisicaState();
}

class _TastieraFisicaState extends State<_TastieraFisica> {
  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(_tasto);
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_tasto);
    super.dispose();
  }

  /// Prima del focus: se la tastiera usa il tasto, il pulsante che ha il focus non lo riceve.
  KeyEventResult _tasto(KeyEvent evento) {
    const no = KeyEventResult.ignored;
    if (!mounted || !widget.attiva || evento is KeyUpEvent || ModalRoute.of(context)?.isCurrent != true) return no;
    // un campo di testo vero (chat, nome, ricerca…) tiene i suoi tasti
    final f = FocusManager.instance.primaryFocus?.context;
    if (f != null && (f.widget is EditableText || f.findAncestorWidgetOfExactType<EditableText>() != null)) return no;
    final hw = HardwareKeyboard.instance;
    if (hw.isControlPressed || hw.isMetaPressed || hw.isAltPressed) return no;
    if (evento.logicalKey == LogicalKeyboardKey.backspace) {
      Effetti.tasto();
      widget.onCancella();
    } else if (evento.logicalKey == LogicalKeyboardKey.enter || evento.logicalKey == LogicalKeyboardKey.numpadEnter) {
      if (evento is KeyDownEvent) {
        Effetti.tasto(invio: true);
        widget.onInvio();
      }
    } else {
      final lettera = evento.character?.toLowerCase();
      if (lettera == null || !widget.accettata(lettera)) return no;
      Effetti.tasto();
      widget.onLettera(lettera);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Un tasto che risponde appena il dito tocca lo schermo (non quando si alza),
/// con un lampo di colore immediato. La cancellazione si ripete tenendo premuto.
/// Le lettere mostrano la letterina ingrandita sopra il dito, come sull'iPhone; tenendole premute
/// compaiono le varianti accentate: si scorre e si lascia sulla lettera voluta.
class _Tasto extends StatefulWidget {
  final bool attiva, ripeti, luminosa, invio;
  final VoidCallback onPremi;
  final void Function(String variante) onVariante;
  final String? lettera;
  final List<String> varianti;
  final Gradient? sfondo;
  final Widget child;
  const _Tasto({required this.attiva, required this.ripeti, required this.luminosa, required this.invio, required this.onPremi, required this.child,
    required this.onVariante, this.lettera, this.varianti = const [], this.sfondo});
  @override
  State<_Tasto> createState() => _TastoState();
}

class _TastoState extends State<_Tasto> {
  bool _giu = false;
  Timer? _attesa, _ripeti;
  OverlayEntry? _bolla;
  /// Varianti aperte (pressione lunga) e quella sotto il dito (-1 = nessuna, si resta sulla lettera base).
  bool _aperte = false;
  int _scelta = -1;
  double _xBolla = 0, _largoVariante = 0;

  void _premi() {
    if (!mounted || !widget.attiva) return;
    Effetti.tasto(invio: widget.invio);
    widget.onPremi();
  }

  void _chiudiBolla() {
    _bolla?.remove();
    _bolla = null;
  }

  void _mostraBolla() {
    _chiudiBolla();
    final overlay = Overlay.maybeOf(context);
    final box = context.findRenderObject() as RenderBox?;
    final lettera = widget.lettera;
    if (overlay == null || box == null || !box.hasSize || lettera == null) return;
    final origine = box.localToGlobal(Offset.zero, ancestor: overlay.context.findRenderObject());
    final w = box.size.width, h = box.size.height;
    final schermo = (overlay.context.findRenderObject() as RenderBox).size.width;
    final voci = _aperte ? widget.varianti : [lettera];
    _largoVariante = math.max(w, 34);
    final larga = _aperte ? _largoVariante * voci.length + 8 : w * 1.5;
    _xBolla = (origine.dx + w / 2 - larga / 2).clamp(2.0, math.max(2.0, schermo - larga - 2));
    _bolla = OverlayEntry(builder: (_) => Positioned(
      left: _xBolla, top: origine.dy - h * 1.15 - 6, width: larga, height: h * 1.15,
      child: IgnorePointer(child: Material(
        color: const Color(0xFF3A3166),
        elevation: 8,
        shadowColor: const Color(0xAA000000),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Color(0xCCFFF0C7), width: .8)),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: _aperte ? 4 : 0),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < voci.length; i++)
              Container(
                width: _aperte ? _largoVariante : null,
                margin: const EdgeInsets.symmetric(vertical: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: _aperte && i == _scelta ? const Color(0xFF7C5CD6) : null, borderRadius: BorderRadius.circular(7)),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(voci[i],
                  style: TextStyle(fontSize: h * .62, fontWeight: FontWeight.w500, color: Colors.white))),
              ),
          ]),
        ),
      )),
    ));
    overlay.insert(_bolla!);
  }

  void _muovi(Offset globale) {
    if (!_aperte || _bolla == null) return;
    final overlay = Overlay.maybeOf(context);
    final base = overlay?.context.findRenderObject() as RenderBox?;
    final x = (base?.globalToLocal(globale) ?? globale).dx - _xBolla - 4;
    final i = (x / _largoVariante).floor();
    final nuova = i >= 0 && i < widget.varianti.length ? i : -1;
    if (nuova != _scelta) {
      _scelta = nuova;
      if (nuova >= 0) Effetti.vibra(0);
      _bolla!.markNeedsBuild();
    }
  }

  void _su() {
    _attesa?.cancel();
    _ripeti?.cancel();
    if (_aperte && _scelta >= 0 && widget.attiva) widget.onVariante(widget.varianti[_scelta]);
    _aperte = false;
    _scelta = -1;
    _chiudiBolla();
    if (_giu && mounted) setState(() => _giu = false);
  }

  @override
  void didUpdateWidget(covariant _Tasto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attiva && !widget.attiva) {
      _attesa?.cancel();
      _ripeti?.cancel();
      _aperte = false;
      _chiudiBolla();
      _giu = false;
    }
  }

  @override
  void dispose() {
    _attesa?.cancel();
    _ripeti?.cancel();
    _chiudiBolla();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: widget.attiva
            ? (_) {
                setState(() => _giu = true);
                _premi();
                if (widget.lettera != null) _mostraBolla();
                if (widget.ripeti) {
                  _attesa = Timer(const Duration(milliseconds: 400), () {
                    _ripeti = Timer.periodic(const Duration(milliseconds: 70), (_) => _premi());
                  });
                } else if (widget.varianti.isNotEmpty) {
                  _attesa = Timer(const Duration(milliseconds: 380), () {
                    if (!mounted || !_giu) return;
                    _aperte = true;
                    _scelta = 0;
                    Effetti.vibra(0);
                    _mostraBolla();
                  });
                }
              }
            : null,
        onPointerMove: (e) => _muovi(e.position),
        onPointerUp: (_) => _su(),
        onPointerCancel: (_) {
          _scelta = -1;
          _su();
        },
        child: AnimatedScale(
        scale: _giu && !MediaQuery.disableAnimationsOf(context) && !MediaQuery.accessibleNavigationOf(context) ? .95 : 1,
        duration: Duration(milliseconds: _giu ? 45 : 95),
        curve: Curves.easeOutCubic,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: widget.sfondo == null && !widget.luminosa
                ? (_giu ? const Color(0xFF59498D) : const Color(0xFF33405A))
                : null,
            gradient: widget.sfondo ?? (widget.luminosa
                ? LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _giu
                    ? const [Color(0xFF526BA3), Color(0xFF4A3F85)]
                    : const [Color(0xFF3E5073), Color(0xFF293452)])
                : null),
            border: Border.all(color: widget.sfondo == null ? (_giu ? const Color(0xFFFFF0C7) : const Color(0x557D71B7)) : const Color(0x88FFF0C7), width: _giu ? 1.2 : .6),
            boxShadow: _giu ? null : const [BoxShadow(color: Color(0xCC05060F), offset: Offset(0, 1.6))],
          ),
          foregroundDecoration: _giu && widget.sfondo != null
              ? BoxDecoration(borderRadius: BorderRadius.circular(8), color: const Color(0x33FFFFFF))
              : null,
          alignment: Alignment.center,
          child: widget.child,
        ),
        ),
      );
}
