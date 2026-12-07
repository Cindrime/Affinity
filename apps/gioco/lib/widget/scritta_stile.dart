import 'package:flutter/material.dart';
import '../servizi/aspetto_remoto.dart';
import '../tema.dart';

/// Stile grafico di una scritta scelto dal pannello «Scritta» (7/12/2026): le parole restano, cambiano
/// colori (sfumatura dall'alto in basso), bagliore, carattere ed effetto (neve, brillii, stelle…).
/// Tutto fermo: niente animazioni, così non scalda il telefono.
class StileScritta {
  final String nome, carattere, effetto;
  final List<Color> colori;
  final Color? bagliore;
  const StileScritta({required this.nome, required this.colori, this.bagliore, this.carattere = 'serif', this.effetto = 'nessuno'});

  static Color? _colore(Object? x) {
    final s = '$x';
    if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(s)) return null;
    return Color(0xFF000000 | int.parse(s.substring(1), radix: 16));
  }

  static StileScritta? da(Object? x) {
    if (x is! Map) return null;
    final colori = <Color>[for (final c in (x['colori'] as List? ?? const [])) if (_colore(c) case final k?) k];
    if (colori.isEmpty) return null;
    if (colori.length == 1) colori.add(colori.first);
    return StileScritta(
      nome: '${x['nome'] ?? 'Stile'}',
      colori: colori,
      bagliore: _colore(x['bagliore']),
      carattere: x['carattere'] == 'sans' ? 'sans' : 'serif',
      effetto: '${x['effetto'] ?? 'nessuno'}',
    );
  }

  /// Lo stile pubblicato per una scritta del gioco, se c'è.
  static StileScritta? di(String chiave) => da(AspettoRemoto.voceScritta(chiave)?['stile']);

  IconData? get simbolo => switch (effetto) {
        'neve' => Icons.ac_unit_rounded,
        'brillii' => Icons.auto_awesome,
        'stelle' => Icons.star_rounded,
        'cuori' => Icons.favorite_rounded,
        'fiamme' => Icons.local_fire_department_rounded,
        'foglie' => Icons.eco_rounded,
        _ => null,
      };
}

/// Una scritta col suo stile (se l'admin ne ha scelto uno), altrimenti un Text normale con [style].
class ScrittaStile extends StatelessWidget {
  final String testo;
  final TextStyle style;
  final String? chiave;
  final StileScritta? stile; // per l'anteprima nel pannello
  final TextAlign? textAlign;
  final int? maxLines;
  final Key? chiaveTesto;
  const ScrittaStile(this.testo, {super.key, required this.style, this.chiave, this.stile, this.textAlign, this.maxLines, this.chiaveTesto});

  @override
  Widget build(BuildContext context) {
    final s = stile ?? (chiave == null ? null : StileScritta.di(chiave!));
    if (s == null) return Text(testo, key: chiaveTesto, style: style, textAlign: textAlign, maxLines: maxLines, softWrap: maxLines != 1);
    final dim = style.fontSize ?? 16;
    final base = (s.carattere == 'sans'
            ? style.copyWith(fontFamily: 'AffinitySans', fontFamilyFallback: const ['Helvetica', 'sans-serif'], fontWeight: FontWeight.w800)
            : style.copyWith(fontFamily: 'AffinitySerif', fontWeight: FontWeight.w700))
        .copyWith(
      color: Colors.white,
      shadows: [
        if (s.bagliore != null) Shadow(color: s.bagliore!.withValues(alpha: .85), blurRadius: dim * .55),
        Shadow(color: const Color(0xCC000000), blurRadius: 2, offset: Offset(0, dim * .04)),
      ],
    );
    final scritta = ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: s.colori).createShader(r),
      child: Text(testo, key: chiaveTesto, style: base, textAlign: textAlign, maxLines: maxLines, softWrap: maxLines != 1),
    );
    final icona = s.simbolo;
    if (icona == null) return scritta;
    final colore = (s.bagliore ?? s.colori.first).withValues(alpha: .95);
    final ombre = [Shadow(color: (s.bagliore ?? kOro).withValues(alpha: .7), blurRadius: dim * .3)];
    Widget segno(double f) => Icon(icona, size: dim * f, color: colore, shadows: ombre);
    return Stack(clipBehavior: Clip.none, children: [
      Padding(padding: EdgeInsets.symmetric(horizontal: dim * .32, vertical: dim * .12), child: scritta),
      Positioned(left: 0, top: 0, child: segno(.42)),
      Positioned(right: 0, bottom: 0, child: segno(.42)),
      Positioned(right: dim * .18, top: -dim * .06, child: segno(.26)),
      Positioned(left: dim * .2, bottom: -dim * .04, child: segno(.26)),
    ]);
  }
}
