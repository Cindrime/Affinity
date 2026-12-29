import '../widget/scultura_3d.dart';
import '../widget/scena_musica.dart';
import '../widget/condividi.dart' show condividi;
import '../widget/home/sala_celeste.dart' show DidascaliaCeleste;
import '../widget/sigillo_stellare.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../widget/palco_party.dart';
import '../servizi/grafica_nuova.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/aehtra_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/tastiera.dart';
import 'party_dati.dart';
import 'tempo_locale.dart';
import '../servizi/lingua.dart';
import '../servizi/listino.dart';
import '../servizi/modi.dart' show PremioModo;
import '../servizi/posizione_lingua.dart';
import '../servizi/aspetto_remoto.dart';
import '../widget/movimento.dart' show movimentoRidotto;

part 'party_momenti.dart';

// Gli stessi colori accompagnano la scelta e la presentazione del round.
Color _accentoParty(String tipo) => switch (tipo) {
  'telepatia' => const Color(0xFFC8ACFF),
  'bomba' => const Color(0xFFFFB374),
  'impostore' => const Color(0xFFFF8FA3),
  'caos' => const Color(0xFFF3A6FF),
  'finale' => kOro,
  _ => kCiano,
};

/// Un partecipante della serata (si gioca su un solo telefono che passa di mano).
class GiocatoreParty {
  final String nome, ritratto;
  int punti = 0;
  bool scudo = false;
  String migliore = '';
  double migliorePct = 0;
  int bombe = 0, telepatia = 0;
  /// Squadra (0 Sole, 1 Luna) quando si gioca a squadre; -1 tutti contro tutti.
  int squadra = -1;
  /// Dati per la pagella di fine serata.
  int risposte = 0, trovate = 0;
  double sommaPct = 0;
  GiocatoreParty(this.nome, this.ritratto);

  double get media => risposte == 0 ? 0 : sommaPct / risposte;

  void segna(String parola, double pct) {
    risposte++;
    sommaPct += pct;
    if (pct > migliorePct && pct < 100) {
      migliorePct = pct;
      migliore = parola;
    }
  }
}

/// Impostazioni della serata.
class ImpostazioniParty {
  List<GiocatoreParty> giocatori = [];
  final momenti = MomentiParty();
  List<String> round = ['classic', 'telepatia', 'bomba', 'caos', 'finale'];
  int secondi = 20;
  double difficolta = 0; // spostamento sul livello: -150 facile, 0 normale, +150 difficile
  /// Due squadre (Sole e Luna) che si alternano: serve un numero pari di giocatori, almeno 4.
  bool squadre = false;

  /// I posti ruotano, i colori delle squadre e le regole restano identici.
  /// Si ricreano i giocatori per non riportare punti, scudi e pagelle.
  ImpostazioniParty rivincita() => ImpostazioniParty()
    ..round = [...round]
    ..secondi = secondi
    ..difficolta = difficolta
    ..squadre = squadre
    ..giocatori = [
      for (final g in [...giocatori.skip(1), ...giocatori.take(1)])
        GiocatoreParty(g.nome, g.ritratto)..squadra = g.squadra,
    ];
}

/// Nomi delle due squadre.
List<String> get nomiSquadre => [
  tr('☀️ Sole').replaceFirst('☀️ ', ''),
  tr('🌙 Luna').replaceFirst('🌙 ', ''),
];

/// Punti di una squadra: la somma dei suoi giocatori.
int puntiSquadra(ImpostazioniParty imp, int s) =>
    imp.giocatori.where((g) => g.squadra == s).fold(0, (t, g) => t + g.punti);

/// Squadre attive solo con 4 o 6 giocatori.
bool squadrePossibili(int giocatori) => giocatori == 4 || giocatori == 6;

// ================================================================ impostazione

class SchermataParty extends StatefulWidget {
  final Gioco gioco;
  const SchermataParty({super.key, required this.gioco});
  @override
  State<SchermataParty> createState() => _SchermataPartyState();
}

class _SchermataPartyState extends State<SchermataParty> with ScenaMusica<SchermataParty> {
  @override
  String get scenaMusica => 'party';

  final _imp = ImpostazioniParty();
  final _nomi = <TextEditingController>[TextEditingController(text: tr('Giocatore 1')), TextEditingController(text: tr('Giocatore 2'))];
  final _ritratti = <String>[Ritratto.tutti[0].id, Ritratto.tutti[1 % Ritratto.tutti.length].id];

  static List<(String, String)> get _tuttiRound => [
    ('classic', tr('Classica')),
    ('telepatia', tr('Telepatia')),
    ('bomba', tr('Bomba')),
    ('impostore', tr('Impostore')),
    ('caos', tr('Caos totale')),
    ('finale', tr('Gran finale')),
  ];

  static List<(String, String, IconData, Color)> get ritmi => [
    (tr('Rapido'),'arena',Icons.bolt_rounded,Color(0xFFFFC67E)),
    (tr('Cosmico'),'osservatorio',Icons.auto_awesome_rounded,Color(0xFF81E5FA)),
    (tr('Caos'),'carte',Icons.casino_rounded,Color(0xFFEEA6D8)),
  ];

  List<String> _roundPreset(String nome) => [
    if (nome!=tr('Caos')) ...['classic','telepatia'],
    if (nome!=tr('Rapido')) 'bomba',
    if (nome==tr('Cosmico') && _nomi.length>=3) 'impostore',
    if (nome!=tr('Rapido')) 'caos',
    'finale',
  ];
  bool _scelto(String nome) {
    final round=_roundPreset(nome);
    return _imp.secondi==(nome==tr('Rapido')?15:20) && _imp.round.length==round.length && round.every(_imp.round.contains);
  }
  void _preset(String nome) => setState(() {
    _imp.round=_roundPreset(nome);
    _imp.secondi=nome==tr('Rapido')?15:20;
  });

  @override
  void dispose() {
    for (final c in _nomi) {
      c.dispose();
    }
    super.dispose();
  }

  bool _avviata = false;
  void _inizia() {
    if (_avviata || _imp.round.isEmpty) return;
    _imp.giocatori = [
      for (var i = 0; i < _nomi.length; i++)
        GiocatoreParty(_nomi[i].text.trim().isEmpty ? tr('Giocatore {i}', {'i': i + 1}) : _nomi[i].text.trim().characters.take(14).toString(),
            _ritratti[i]),
    ];
    // a squadre i giocatori si alternano (Sole, Luna, Sole...): così anche i turni si alternano
    if (_imp.squadre && squadrePossibili(_imp.giocatori.length)) {
      for (var i = 0; i < _imp.giocatori.length; i++) {
        _imp.giocatori[i].squadra = i % 2;
      }
    } else {
      _imp.squadre = false;
    }
    final round = [for (final r in _tuttiRound) if (_imp.round.contains(r.$1)) r.$1];
    if (_imp.giocatori.length < 3) round.remove('impostore');
    if (round.isEmpty) return;
    _avviata = true;
    _imp.round = round;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => _Serata(gioco: widget.gioco, imp: _imp)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'party', accento: const Color(0xFFFA87D4),
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
              TestataScena(arte: 'party', child: Row(children: [
                IconButton(tooltip: tr('Indietro'), onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back_rounded, color: kOroChiaro)),
                Expanded(child: Semantics(header: true, child: Text(tr('Party'), style: serif(24, color: kAvorio)))),
              ])),
              const SizedBox(height: 34),
              DidascaliaCeleste(tr('Un telefono sul tavolo')),
              const SizedBox(height: 5),
              Text(tr('La vostra serata'), textAlign: TextAlign.center, style: serif(31, color: kAvorio)),
              const SizedBox(height: 4),
              Text(tr('Da 2 a 6 giocatori su un solo telefono'), textAlign: TextAlign.center, style: const TextStyle(color: kTesto)),
              const SizedBox(height:16),
              _SezioneParty(titolo:tr('Scegli il ritmo'),emblema:Emblema.atlante,children:[
                LayoutBuilder(builder:(context,box) {
                  final colonne=MediaQuery.textScalerOf(context).scale(14)>20 || box.maxWidth<300 ? 1 : 3;
                  return Wrap(spacing:6,runSpacing:6,children:[
                    for(final r in ritmi) SizedBox(width:(box.maxWidth-6*(colonne-1))/colonne,
                      child:_CartaRitmo(nome:r.$1,arte:r.$2,icona:r.$3,colore:r.$4,
                        scelto:_scelto(r.$1),tocca:()=>_preset(r.$1)))
                  ]);
                }),
              ]),
              _SezioneParty(titolo:tr('Giocatori'),emblema:Emblema.festa,children:[
                LayoutBuilder(builder:(context,box) {
                  final colonne=MediaQuery.textScalerOf(context).scale(14)>22 || box.maxWidth<300 ? 1 : 2;
                  return Wrap(spacing:8,runSpacing:8,children:[
                    for(var i=0;i<_nomi.length;i++) SizedBox(width:(box.maxWidth-8*(colonne-1))/colonne,
                      child:Container(decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),
                        border:Border.all(color:kFiletto),
                        gradient:const RadialGradient(center:Alignment.topCenter,radius:1.25,
                          colors:[Color(0xFF353A66),Color(0xFF1A1E3C),Color(0xFF12152D)])),
                        child:Stack(children:[
                          Padding(padding:const EdgeInsets.fromLTRB(5,12,5,4),child:Column(children:[
                            Center(child:Tooltip(message:tr('Cambia ritratto di {text}', {'text': _nomi[i].text}),child:InkWell(
                              customBorder:const CircleBorder(),onTap:()=>setState(() {
                                final scelte=Ritratto.tutti;
                                final k=scelte.indexWhere((r)=>r.id==_ritratti[i]);
                                _ritratti[i]=scelte[(k+1)%scelte.length].id;
                              }),child:AvatarCornice(cornice:'nessuna',ritratto:_ritratti[i],dimensione:56)))),
                            TextField(controller:_nomi[i],maxLength:14,textAlign:TextAlign.center,
                              onChanged: (_) => setState(() {}),
                              style:const TextStyle(color:kTesto,fontSize:14,fontWeight:FontWeight.w600),
                              decoration:InputDecoration(counterText:'',isDense:true,filled:false,
                                hintText:tr('Nome'),contentPadding:const EdgeInsets.symmetric(vertical:12),
                                enabledBorder:InputBorder.none,
                                focusedBorder:const UnderlineInputBorder(borderSide:BorderSide(color:kCiano)))),
                          ])),
                          if(_nomi.length>2) Positioned(right:0,top:0,child:IconButton(
                            style: IconButton.styleFrom(minimumSize: const Size.square(48)),
                            tooltip:tr('Rimuovi giocatore'),icon:const Icon(Icons.close_rounded,size:16,color:kOroChiaro),
                            onPressed:()=>setState(() {
                              _nomi.removeAt(i).dispose(); _ritratti.removeAt(i);
                              if (_nomi.length < 3) {
                                _imp.round.remove('impostore');
                                if (_imp.round.isEmpty) _imp.round.add('classic');
                              }
                            }))),
                        ])))
                  ]);
                }),
              if (_nomi.length < 6)
                TextButton.icon(
                  onPressed: () => setState(() {
                    final cosmico = _scelto(tr('Cosmico'));
                    var numero = _nomi.length + 1;
                    String nome() => tr('Giocatore {nomi}', {'nomi': numero});
                    while (_nomi.any((c) => c.text.trim() == nome())) {
                      numero++;
                    }
                    _nomi.add(TextEditingController(text: nome()));
                    if (cosmico) _imp.round = _roundPreset(tr('Cosmico'));
                    _ritratti.add(Ritratto.tutti[(_nomi.length * 3) % Ritratto.tutti.length].id);
                  }),
                  icon: const Icon(Icons.person_add_alt, color: kOroChiaro),
                  label: Text(tr('Aggiungi giocatore'), style: TextStyle(color: kOroChiaro)),
                ),
              ]),
              _SezioneParty(titolo:tr('Round della serata'),emblema:Emblema.arena,children:[
                LayoutBuilder(builder:(context,box) {
                  final colonne=box.maxWidth<240 || MediaQuery.textScalerOf(context).scale(14)>18 ? 1 : 2;
                  return Wrap(spacing:7,runSpacing:7,children:[
                    for (final (i,r) in _tuttiRound.indexed)
                      SizedBox(width:(box.maxWidth-(colonne-1)*7)/colonne,child:_SceltaRound(
                        nome:r.$2,tinta:_accentoParty(r.$1),icona:const [Icons.auto_stories_rounded,Icons.psychology_rounded,Icons.timer_rounded,
                          Icons.theater_comedy_rounded,Icons.casino_rounded,Icons.stars_rounded][i],
                        scelto:_imp.round.contains(r.$1),bloccato:r.$1=='impostore' && _nomi.length<3,
                        tocca:()=>setState(() {
                          if (_imp.round.length == 1 && _imp.round.single == r.$1) return;
                          if (!_imp.round.remove(r.$1)) _imp.round.add(r.$1);
                        }))),
                  ]);
                }),
                if (_nomi.length<3) Padding(padding:EdgeInsets.only(top:8),
                  child:Text(tr('Impostore si sblocca con 3 giocatori.'),style:TextStyle(color:kSmorto,fontSize:12))),
              ]),
              _SezioneParty(titolo:tr('Regole del tavolo'),emblema:Emblema.scudo,children:[
                Row(children:[
                  Expanded(child:Text(tr('Tempo per turno'),style:TextStyle(color:kTesto))),
                  IconButton(tooltip:tr('Riduci di 5 secondi'),onPressed:_imp.secondi<=10 ? null :
                    ()=>setState(()=>_imp.secondi-=5),icon:const Icon(Icons.remove_circle_outline_rounded)),
                  Text('${_imp.secondi} s',style:serif(20,color:kOroChiaro)),
                  IconButton(tooltip:tr('Aumenta di 5 secondi'),onPressed:_imp.secondi>=40 ? null :
                    ()=>setState(()=>_imp.secondi+=5),icon:const Icon(Icons.add_circle_outline_rounded)),
                ]),
                const Divider(color:kBordoTasto),
                Text(tr('Difficoltà'),style:TextStyle(color:kTesto)),
                Wrap(spacing:6,runSpacing:4,children:[
                  for (final (valore,nome) in [(-150.0,tr('Facile')),(0.0,tr('Normale')),(150.0,tr('Difficile'))])
                    ChoiceChip(label:Text(nome),selected:_imp.difficolta==valore,
                      onSelected:(_)=>setState(()=>_imp.difficolta=valore)),
                ]),
                const Divider(color:kBordoTasto),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _imp.squadre && squadrePossibili(_nomi.length),
                  title: Text(tr('A squadre: Sole contro Luna'), style: TextStyle(color: kTesto)),
                  subtitle: Text(squadrePossibili(_nomi.length)
                      ? tr('Giocatori 1, 3, 5 con il Sole · 2, 4, 6 con la Luna. Vince la squadra con più punti.')
                      : tr('Serve un numero pari di giocatori: 4 o 6.'),
                      style: const TextStyle(color: kSmorto, fontSize: 12)),
                  onChanged: squadrePossibili(_nomi.length) ? (v) => setState(() => _imp.squadre = v) : null,
                ),
              ]),
              const SizedBox(height: 18),
              Pannello(child: Row(children: [
                const Icon(Icons.route_outlined, color: kCiano, size: 25),
                const SizedBox(width: 10),
                Expanded(child: Text(tr('{nomi} giocatori · {round} round · {secondi}s per turno', {'nomi': _nomi.length, 'round': _imp.round.length, 'secondi': _imp.secondi}),
                    style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700))),
              ])),
              const SizedBox(height: 12),
              PulsanteOro(tr('Inizia la serata'), onTap: _inizia),
            ]),
          ),
        ),
      );
}

// ================================================================ la serata (sequenza dei round)

class _SezioneParty extends StatelessWidget {
  final String titolo;
  final Emblema emblema;
  final List<Widget> children;
  const _SezioneParty({required this.titolo,required this.emblema,required this.children});
  @override
  Widget build(BuildContext context) => Container(
    margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.fromLTRB(14,12,14,14),
    decoration:BoxDecoration(borderRadius:BorderRadius.circular(18),border:Border.all(color:kFiletto),
      gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
        colors:[Color(0xF01E2243),Color(0xF0141832),Color(0xF0131630)])),
    child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[SigilloStellare(emblema,kOroChiaro,29),const SizedBox(width:9),
        Expanded(child:Text(titolo,style:serif(21,color:kOroChiaro)))]),
      const SizedBox(height:10),...children]));
}

class _CartaRitmo extends StatelessWidget {
  final String nome,arte;
  final IconData icona;
  final Color colore;
  final bool scelto;
  final VoidCallback tocca;
  const _CartaRitmo({required this.nome,required this.arte,required this.icona,required this.colore,required this.scelto,required this.tocca});
  @override
  Widget build(BuildContext context) => Semantics(button:true,selected:scelto,
    child:Material(color:kInchiostro,clipBehavior:Clip.antiAlias,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13),side:BorderSide(color:scelto?kOroVivo:kFiletto,width:scelto?1.6:1)),
      borderOnForeground:true,
      child:InkWell(onTap:tocca,child:Stack(children:[
        Positioned.fill(child:Image.asset(kImgArte(arte),fit:BoxFit.cover)),
        const Positioned.fill(child:DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(
          begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x18141632),Color(0xFF131329)])))),
        Padding(padding:const EdgeInsets.fromLTRB(5,8,5,8),child:Column(children:[
          Align(alignment:Alignment.centerRight,child:Icon(scelto?Icons.check_circle:Icons.circle_outlined,
            color:scelto?kOroVivo:kSmorto,size:14)),const SizedBox(height:14),
          Icon(icona,color:kOroVivo,size:19),const SizedBox(height:5),
          FittedBox(fit:BoxFit.scaleDown,child:Text(nome,maxLines:1,style:serif(19,color:kAvorio))),
        ])),
      ]))));
}

class _SceltaRound extends StatelessWidget {
  final String nome;
  final IconData icona;
  final bool scelto,bloccato;
  final Color tinta;
  final VoidCallback tocca;
  const _SceltaRound({required this.tinta,required this.nome,required this.icona,required this.scelto,required this.bloccato,required this.tocca});
  @override
  Widget build(BuildContext context) => Semantics(button:true,selected:scelto,enabled:!bloccato,
    child:Material(color:scelto?const Color(0xFF242645):const Color(0xFF13162E),
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(11),side:BorderSide(color:scelto?kOroVivo:const Color(0x33E1C287))),
      child:InkWell(onTap:bloccato?null:tocca,child:Padding(padding:const EdgeInsets.symmetric(vertical:13,horizontal:6),
        child:Row(children:[Icon(icona,color:scelto?kOroVivo:kSmorto,size:16),const SizedBox(width:4),
          Expanded(child:Text(nome,style:TextStyle(fontSize:13,color:scelto?kTesto:kSmorto))),
          Icon(bloccato?Icons.lock_outline:scelto?Icons.check_rounded:Icons.add_rounded,size:14,color:scelto?kOroVivo:kSmorto)])))));
}

class _Serata extends StatefulWidget {
  final Gioco gioco;
  final ImpostazioniParty imp;
  final Set<String> evitate;
  const _Serata({required this.gioco, required this.imp, this.evitate = const {}});
  @override
  State<_Serata> createState() => _SerataState();
}

class _SerataState extends State<_Serata> with ScenaMusica<_Serata> {
  @override
  String get scenaMusica => _classifica ? 'party' : const {'telepatia', 'impostore', 'finale'}.contains(_tipo) ? _tipo : 'party';

  int _round = 0;
  bool _presentazione = true, _classifica = false;
  final _rnd = math.Random();

  ImpostazioniParty get imp => widget.imp;
  String get _tipo => imp.round[_round];

  late final _giaUsate = {...widget.evitate};
  Enigma? _corrente;
  Enigma _enigma({double extra = 0}) {
    var e = widget.gioco.enigmaPerTe(spostamento: imp.difficolta + extra);
    for (var i = 0; i < 10 && _giaUsate.contains(e.parola); i++) {
      e = widget.gioco.enigmaPerTe(spostamento: imp.difficolta + extra);
    }
    // A catalogo quasi esaurito può rimanere una sola parola nel gruppo
    // preferito. In quel caso cerca una soluzione non ancora mostrata.
    if (_giaUsate.contains(e.parola)) {
      final g = widget.gioco;
      e = g.catalogo.liberi.where((x) => !g.catalogoFermi.contains(x.id) &&
          !_giaUsate.contains(x.parola)).firstOrNull ?? e;
    }
    _giaUsate.add(e.parola);
    return e;
  }

  // Una parola premiata per vicinanza non può diventare la soluzione
  // successiva. A catalogo esaurito si chiude il round senza penalità.
  Enigma? _enigmaBomba(Set<String> escluse) {
    final g = widget.gioco;
    bool valido(Enigma e) => !g.catalogoFermi.contains(e.id) &&
        e.indizi.isNotEmpty && !escluse.contains(normalizza(e.parola));
    final riserva = g.catalogo.liberi.where(valido).firstOrNull;
    if (riserva == null) return null;
    final e = _enigma();
    if (valido(e)) return e;
    _giaUsate.add(riserva.parola);
    return riserva;
  }

  void _fineRound() {
    if (_classifica) return;
    imp.momenti.chiudiRound(imp);
    setState(() => _classifica = true);
  }

  void _prossimo() {
    if (!_classifica) return;
    if (_round + 1 >= imp.round.length) {
      _classifica = false;
      Effetti.suono('corona');
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => _Podio(gioco: widget.gioco, imp: imp, evitate: _giaUsate)));
      return;
    }
    setState(() {
      _corrente = null;
      _round++;
      _presentazione = true;
      _classifica = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Widget corpo;
    if (_presentazione) {
      final p = presentazioni[_tipo]!;
      corpo = _Annuncio(
        sopra: tr('ROUND {numero} DI {totale}', {'numero': _round + 1, 'totale': imp.round.length}),
        titolo: tr(p.$1),
        testo: tr(p.$2),
        pulsante: tr('Via!'),
        progresso: (_round, imp.round.length),
        banner: _tipo == 'classic' ? 'classica' : _tipo,
        onTap: () {
          if (!_presentazione) return;
          imp.momenti.apriRound(imp, _round + 1);
          Effetti.suono('party_round');
          setState(() => _presentazione = false);
        },
      );
    } else if (_classifica && _round + 1 == imp.round.length &&
        imp.momenti.scene.isNotEmpty && AspettoRemoto.funzione('momenti_party')) {
      corpo = FinaleParty(scene: imp.momenti.scene, podio: _prossimo);
    } else if (_classifica) {
      corpo = _Classifica(imp: imp, indice: _round, onAvanti: _prossimo);
    } else {
      corpo = switch (_tipo) {
        'telepatia' => _RoundTelepatia(key: ValueKey('t$_round'), gioco: widget.gioco, imp: imp, onFine: _fineRound, rnd: _rnd),
        'bomba' => _RoundBomba(key: ValueKey('b$_round'), gioco: widget.gioco, imp: imp, nuovo: _enigmaBomba, onFine: _fineRound, rnd: _rnd),
        'impostore' => _RoundImpostore(key: ValueKey('i$_round'), gioco: widget.gioco, imp: imp, enigma: _corrente ??= _enigma(extra: -100), onFine: _fineRound, rnd: _rnd),
        'caos' => _RoundClassic(key: ValueKey('c$_round'), gioco: widget.gioco, imp: imp, enigma: _corrente ??= _enigma(), onFine: _fineRound, caos: true, rnd: _rnd, nuovo: _enigma),
        'finale' => _RoundClassic(key: ValueKey('f$_round'), gioco: widget.gioco, imp: imp, enigma: _corrente ??= _enigma(extra: 120), onFine: _fineRound, finale: true, rnd: _rnd, nuovo: _enigma),
        _ => _RoundClassic(key: ValueKey('k$_round'), gioco: widget.gioco, imp: imp, enigma: _corrente ??= _enigma(), onFine: _fineRound, rnd: _rnd, nuovo: _enigma),
      };
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (fatto, _) async {
        if (fatto) return;
        final esci = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            backgroundColor: const Color(0xFF141832),
            title: Text(tr('Chiudere la serata?'), style: serif(20)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Continua'), style: TextStyle(color: kSmorto))),
              TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Chiudi'), style: TextStyle(color: kOroChiaro))),
            ],
          ),
        );
        if (esci == true && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(body: Cosmo(scena: 'party', 
        accento: _accentoParty(_tipo),
        child: SafeArea(child: corpo))),
    );
  }
}

// ================================================================ pezzi comuni

/// Ritratto leggero renderizzato dallo stesso modello 3D del tabellone.
/// La regia animata rimane sullo schermo condiviso.
class RitrattoMiraParty extends StatelessWidget {
  const RitrattoMiraParty({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/grafica/personaggi/mira_party.webp',
    fit: BoxFit.contain,
    alignment: Alignment.bottomCenter,
    cacheHeight: (144 * MediaQuery.devicePixelRatioOf(context)).ceil(),
    excludeFromSemantics: true,
  );
}

class _Avanzamento extends StatelessWidget {
  final int indice, totale;
  const _Avanzamento(this.indice, this.totale);

  @override
  Widget build(BuildContext context) => Row(children: [
    for (var i = 0; i < totale; i++)
      Expanded(child: Container(
        height: 3,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          color: i == indice ? kOroChiaro : i < indice ? kCiano : kBordoTasto,
        ),
      )),
  ]);
}

class _Annuncio extends StatelessWidget {
  final String sopra, titolo, testo, pulsante;
  final VoidCallback onTap;
  final Widget? extra;
  /// Banner del round (pacchetto Studio): sta in cima al riquadro, sotto la conduttrice.
  final String? banner;
  final (int, int)? progresso;
  const _Annuncio(
      {required this.sopra, required this.titolo, required this.testo, required this.pulsante, required this.onTap, this.extra, this.banner, this.progresso});
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.all(18),
          child: Pannello(
            raggio: 24,
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                height: 120,
                width: double.infinity,
                child: Stack(alignment: Alignment.bottomCenter, children: [
                  if (banner != null)
                    Positioned.fill(top: 30, child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(GraficaNuova.banner(banner!), fit: BoxFit.cover,
                        alignment: Alignment.centerRight, excludeFromSemantics: true),
                    )),
                  Positioned.fill(child: PalcoParty(
                    colore: _accentoParty(banner ?? 'finale'),
                    child: Align(
                      alignment: banner == null ? Alignment.center : const Alignment(-.84, 0),
                      child: const RitrattoMiraParty(),
                    ),
                  )),
                ]),
              ),
              const SizedBox(height: 8),
              if (progresso case (final indice, final totale)) ...[
                _Avanzamento(indice, totale),
                const SizedBox(height: 10),
              ],
              Text(sopra, textAlign: TextAlign.center, style: TextStyle(color: _accentoParty(banner ?? 'finale'), letterSpacing: 1.5, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              if (titolo.isNotEmpty)
                Semantics(header: true, child: Text(titolo, textAlign: TextAlign.center, style: serif(28, color: kOroChiaro)))
              else
                const Icon(Icons.flare_rounded, color: Color(0xFFFFB374), size: 28),
              const SizedBox(height: 10),
              if (banner != null) ...[
                const Text('Mira', style: TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 2),
              ],
              Text(Lingua.cita(testo),
                  textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 16, fontStyle: FontStyle.italic, height: 1.4)),
              if (extra != null) ...[const SizedBox(height: 12), extra!],
              const SizedBox(height: 18),
              PulsanteOro(pulsante, onTap: onTap),
            ]),
          ),
        ),
      );
}

/// «Passa il telefono a …»: nasconde quello che non deve vedere chi prende il telefono.
class _Passa extends StatelessWidget {
  final GiocatoreParty a;
  final String? nota;
  final VoidCallback onPronto;
  const _Passa({required this.a, required this.onPronto, this.nota});
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tr('PASSA IL TELEFONO A'), style: TextStyle(color: kSmorto, letterSpacing: 2, fontSize: 12)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kBordoOro),
                gradient: const LinearGradient(colors: [Color(0xFF524373), kInchiostro]),
                boxShadow: [BoxShadow(color: kOro.withValues(alpha: .2), blurRadius: 28)]),
              child: AvatarCornice(cornice: 'nessuna', ritratto: a.ritratto, dimensione: 110),
            ),
            const SizedBox(height: 10),
            Semantics(header: true, child: Text(a.nome, style: serif(32), textAlign: TextAlign.center)),
            if (nota != null) ...[
              const SizedBox(height: 8),
              Text(nota!, textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, height: 1.35)),
            ],
            const SizedBox(height: 22),
            PulsanteOro(tr('Sono {nome}, vai', {'nome': a.nome}), onTap: onPronto),
          ]),
        ),
      );
}

/// Barra del tempo del turno (si ferma da sola allo scadere).
class _Tempo extends StatefulWidget {
  final int secondi;
  final VoidCallback onScaduto;
  final bool nascosto;
  const _Tempo({super.key, required this.secondi, required this.onScaduto, this.nascosto = false});
  @override
  State<_Tempo> createState() => _TempoState();
}

class _TempoState extends State<_Tempo> {
  late int _resta = widget.secondi;
  late final TempoLocale _t;
  @override
  void initState() {
    super.initState();
    _t = TempoLocale(widget.secondi, (restano) {
      if (!mounted) return;
      if (!widget.nascosto) setState(() => _resta = restano);
      if (restano == 0) {
        widget.onScaduto();
        return;
      }
      if (restano <= 3 && ModalRoute.isCurrentOf(context) == true) {
        Effetti.vibra(1);
        Effetti.suono('party_tick');
      }
    }, segreto: widget.nascosto);
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.nascosto
      ? DecoratedBox(
          decoration: ShapeDecoration(color: const Color(0xED2A1430),
            shape: StadiumBorder(side: BorderSide(color: const Color(0xFFFF9B9B).withValues(alpha: .55)))),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            child: Text(tr('💣 tic… tac…').replaceFirst('💣 ', ''), style: const TextStyle(color: Color(0xFFFF9B9B), fontSize: 16, fontWeight: FontWeight.w800))))
      : Row(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                  semanticsLabel: tr('Tempo per turno'),
                  value: (_resta / widget.secondi).clamp(0, 1).toDouble(),
                  minHeight: 8,
                  color: _resta <= 5 ? const Color(0xFFFF7A7A) : kOro,
                  backgroundColor: const Color(0x33FFFFFF)),
            ),
          ),
          const SizedBox(width: 10),
          Text('${math.max(0, _resta)} s', style: TextStyle(color: _resta <= 5 ? const Color(0xFFFF7A7A) : kOroChiaro, fontWeight: FontWeight.w800)),
        ]);
}

/// La barra in cima a un round: nome della prova, di chi è il turno e, sotto, il tempo.
class _BarraRound extends StatelessWidget {
  final String titolo;
  final String? turno, nota;
  final Color colore;
  final Widget? sotto;
  const _BarraRound(this.titolo, {this.turno, this.nota, this.sotto, this.colore = kOroChiaro});
  @override
  Widget build(BuildContext context) => SuperficieCeleste(
    padding: const EdgeInsets.fromLTRB(15, 10, 15, 11),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(alignment: turno == null ? WrapAlignment.center : WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 2, children: [
          Semantics(header: true, child: Text(titolo, textAlign: TextAlign.center, style: serif(19, color: colore))),
          if (turno != null) Text(turno!, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
        ]),
      if (nota != null) Text(nota!, style: const TextStyle(color: Color(0xFFFFC46B), fontWeight: FontWeight.w700)),
      if (sotto != null) Padding(padding: const EdgeInsets.only(top: 8), child: sotto),
    ]),
  );
}

/// Gli indizi del round in una sola carta notte, come nella partita: l'ultimo è il più grande.
class _CartaIndizi extends StatelessWidget {
  final List<String> indizi;
  final List<Widget> prima, dopo;
  const _CartaIndizi(this.indizi, {this.prima = const [], this.dopo = const []});
  @override
  Widget build(BuildContext context) => Align(alignment: Alignment.topCenter, child: SuperficieCeleste(
    raggio: 20, padding: EdgeInsets.zero,
    child: ListView(shrinkWrap: true, primary: false, padding: const EdgeInsets.fromLTRB(18, 13, 18, 14), children: [
      ...prima,
      for (final (i, testo) in indizi.indexed)
        Padding(
          padding: EdgeInsets.only(bottom: i == indizi.length - 1 ? 0 : 7),
          child: Text('${i + 1}. $testo', textAlign: i == indizi.length - 1 ? TextAlign.center : TextAlign.start,
            style: i == indizi.length - 1
              ? serif(21, color: const Color(0xFFFFF3DB), spacing: 0, weight: FontWeight.w600).copyWith(height: 1.2)
              : const TextStyle(color: kTesto, fontSize: 15, height: 1.3)),
        ),
      ...dopo,
    ]),
  ));
}

/// Casella di testo + tastiera del gioco.
class _Scrivi extends StatefulWidget {
  final String suggerimento;
  final void Function(String parola) onInvio;
  const _Scrivi({required this.suggerimento, required this.onInvio});
  @override
  State<_Scrivi> createState() => _ScriviState();
}

class _ScriviState extends State<_Scrivi> {
  String _t = '';
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          height: 50,
          width: double.infinity,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
              color: const Color(0xFF141832), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF8A7049))),
          child: _t.isEmpty
              ? Text(widget.suggerimento, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kSmorto, fontSize: 16))
              : SingleChildScrollView(scrollDirection: Axis.horizontal, reverse: true,
                  child: Text(_t, style: const TextStyle(color: kTesto, fontSize: 18))),
        ),
        const SizedBox(height: 8),
        Tastiera(
          onLettera: (l) => setState(() {
            if (_t.length < 40) _t += l;
          }),
          onCancella: () => setState(() {
            if (_t.isNotEmpty) _t = _t.substring(0, _t.length - 1);
          }),
          onInvio: () {
            final w = _t.trim();
            if (w.isEmpty) return;
            setState(() => _t = '');
            widget.onInvio(w);
          },
        ),
      ]);
}

// ================================================================ Classic / Caos totale / Gran finale

class _RoundClassic extends StatefulWidget {
  final Gioco gioco;
  final ImpostazioniParty imp;
  final Enigma enigma;
  final VoidCallback onFine;
  final bool caos, finale;
  final math.Random rnd;
  final Enigma Function() nuovo;
  const _RoundClassic(
      {super.key,
      required this.gioco,
      required this.imp,
      required this.enigma,
      required this.onFine,
      required this.rnd,
      required this.nuovo,
      this.caos = false,
      this.finale = false});
  @override
  State<_RoundClassic> createState() => _RoundClassicState();
}

class _RoundClassicState extends State<_RoundClassic> {
  late Enigma _e = widget.enigma;
  int _turno = 0, _giro = 0, _chiave = 0;
  bool _passa = true, _finito = false, _invertito = false, _bonus75 = false;
  EventoCaos _evento = EventoCaos.nessuno;
  final List<(String, String, double)> _risposte = [];
  String? _esito;

  List<GiocatoreParty> get _g => widget.imp.giocatori;
  GiocatoreParty get _chi => _g[_turno];
  int get _indizi => math.min(_e.indizi.length, 1 + _giro);

  void _nuovoTurno() {
    _evento = widget.caos ? EventoCaos.values[widget.rnd.nextInt(EventoCaos.values.length)] : EventoCaos.nessuno;
    if (_evento == EventoCaos.invertito) _invertito = !_invertito;
    if (_evento == EventoCaos.scudo) _chi.scudo = true;
    if (_evento == EventoCaos.cambioEnigma) {
      _e = widget.nuovo();
      _risposte.clear();
      _giro = 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _nuovoTurno();
  }

  int get _secondi => _evento == EventoCaos.tempoDimezzato ? math.max(5, widget.imp.secondi ~/ 2) : widget.imp.secondi;

  bool _valutando = false;
  Future<void> _risposta(String? parola) async {
    if (_finito || _passa || _valutando || _esito != null) return;
    _valutando = true;
    final a = parola == null ? null : await widget.gioco.valutaEnigma(_e, parola);
    _valutando = false;
    if (!mounted || _finito || _passa) return;
    final pct = a?.percentuale ?? 0;
    var punti = (pct / 10).round();
    String esito;
    if (parola == null) {
      esito = tr('Tempo scaduto!');
      punti = 0;
    } else if (a?.percentuale == null) {
      esito = tr('Non conosco «{parola}»', {'parola': parola});
      punti = 0;
    } else {
      esito = '${Lingua.cita(a!.parola)} · ${formattaPct(pct)}';
      _chi.segna(a.parola, pct);
      _risposte.insert(0, (_chi.nome, a.parola, pct));
    }
    final primo = ([..._g]..sort((x, y) => y.punti.compareTo(x.punti))).first;
    switch (_evento) {
      case EventoCaos.doppio:
        punti *= 2;
      case EventoCaos.jackpot when pct >= 70:
        punti += 150;
      case EventoCaos.soglia when pct < 50:
        punti = 0;
      case EventoCaos.ruba when pct >= 60 && primo != _chi:
        primo.punti -= 30;
        punti += 30;
      case EventoCaos.rimonta when _g.every((x) => x.punti >= _chi.punti):
        punti *= 3;
      case EventoCaos.sfida when primo != _chi:
        if (pct >= primo.migliorePct) {
          punti += 50;
        } else {
          primo.punti += 50;
        }
      default:
        break;
    }
    if (widget.finale) {
      punti *= 2;
      if (pct >= 75 && !_bonus75) {
        _bonus75 = true;
        punti += 200;
        esito += tr(' · bonus 200!');
      }
    }
    final risolto = a?.esatta == true;
    if (a?.percentuale != null) {
      widget.imp.momenti.tentativo(_chi, pct, risolto, primo: _risposte.length == 1);
    }
    if (risolto) {
      _chi.trovate++;
      punti += widget.finale ? 300 : 100;
      esito = tr('{nome} ha trovato «{parola}»! +{finale}', {'nome': _chi.nome, 'parola': _e.parola, 'finale': punti});
      Effetti.suono('trovata');
      Effetti.vibra(3);
    } else if (pct >= 60) {
      Effetti.suono('vicino');
    }
    _chi.punti += punti;
    setState(() {
      _esito = risolto ? esito : '$esito  (+$punti)';
      if (risolto) _finito = true;
    });
    if (risolto) return;
    // giro successivo
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    setState(() {
      final passo = _invertito ? -1 : 1;
      _turno = (_turno + passo) % _g.length;
      if (_turno < 0) _turno += _g.length;
      if (_turno == 0) _giro++;
      if (_giro >= (widget.finale ? 6 : 5)) {
        _finito = true;
        _esito = tr('Nessuno l\'ha trovata: era «{parola}»', {'parola': _e.parola});
        return;
      }
      _esito = null;
      _passa = true;
      _chiave++;
      _nuovoTurno();
    });
  }

  void _chiudi() => widget.onFine();

  @override
  Widget build(BuildContext context) {
    if (_finito) {
      return _Annuncio(
          sopra: widget.finale ? tr('GRAN FINALE') : (widget.caos ? tr('CAOS TOTALE') : tr('Classica').toUpperCase()),
          titolo: _e.parola.toUpperCase(),
          testo: _esito ?? '',
          pulsante: tr('Classifica'),
          onTap: _chiudi);
    }
    if (_passa) {
      final ev = descrizioneCaos[_evento]!;
      return _Passa(
        a: _chi,
        nota: widget.caos ? '${tr(ev.$1)}: ${tr(ev.$2)}' : null,
        onPronto: () => setState(() => _passa = false),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(children: [
        _BarraRound(widget.finale ? tr('GRAN FINALE') : widget.caos ? tr('Caos').toUpperCase() : tr('Classica').toUpperCase(),
          turno: tr('Tocca a {nome}', {'nome': _chi.nome}),
          nota: widget.caos && _evento != EventoCaos.nessuno ? tr(descrizioneCaos[_evento]!.$1) : null,
          sotto: _Tempo(key: ValueKey(_chiave), secondi: _secondi, onScaduto: () => _risposta(null))),
        const SizedBox(height: 10),
        Expanded(child: _CartaIndizi(_e.indizi.take(_indizi).toList(), dopo: [
          if (_esito != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_esito!, textAlign: TextAlign.center,
            style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700, fontSize: 16))),
          if (_risposte.isNotEmpty) const Divider(height: 22),
          for (final r in _risposte.take(8))
            Text('${r.$1}: ${r.$2} · ${formattaPct(r.$3)}', textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 13.5)),
        ])),
        const SizedBox(height: 8),
        AbsorbPointer(absorbing: _esito != null, child: _Scrivi(suggerimento: tr('La tua parola…'), onInvio: _risposta)),
      ]),
    );
  }
}

// ================================================================ Telepatia

class _RoundTelepatia extends StatefulWidget {
  final Gioco gioco;
  final ImpostazioniParty imp;
  final VoidCallback onFine;
  final math.Random rnd;
  const _RoundTelepatia({super.key, required this.gioco, required this.imp, required this.onFine, required this.rnd});
  @override
  State<_RoundTelepatia> createState() => _RoundTelepatiaState();
}

class _RoundTelepatiaState extends State<_RoundTelepatia> {
  late final String _tema;
  final Map<GiocatoreParty, String> _risposte = {};
  int _turno = 0;
  bool _passa = true;
  String? _errore;
  Map<GiocatoreParty, int>? _punti;

  List<GiocatoreParty> get _g => widget.imp.giocatori;

  @override
  void initState() {
    super.initState();
    const temi = temiTelepatia;
    _tema = tr(temi[widget.rnd.nextInt(temi.length)]);
  }

  bool _valutando = false;
  Future<void> _risposta(String w) async {
    if (_passa || _valutando) return;
    if (widget.gioco.sasd.daCercare(w)) {
      _valutando = true;
      await widget.gioco.cercaParola(w);
      _valutando = false;
      if (!mounted || _passa) return;
    }
    final p = widget.gioco.sasd.forma(w) ?? normalizza(w);
    if (!widget.gioco.sasd.conosce(p)) {
      setState(() => _errore = tr('Non conosco «{p}»: prova un’altra parola', {'p': p}));
      return;
    }
    setState(() { _valutando = true; _errore = null; });
    final g = widget.gioco;
    final punti = <GiocatoreParty, double>{};
    for (final precedente in _risposte.entries) {
      final a = await g.valutaEnigma(g.perParola(precedente.value), p);
      if (!mounted) return;
      if (a.percentuale == null) {
        setState(() { _valutando = false; _errore = tr('Confronto non disponibile. Riprova tra poco.'); });
        return;
      }
      punti[precedente.key] = a.percentuale!;
    }
    final attuale = _g[_turno];
    _somme[attuale] = 0;
    for (final voce in punti.entries) {
      _somme[attuale] = _somme[attuale]! + voce.value;
      _somme[voce.key] = _somme[voce.key]! + voce.value;
    }
    _valutando = false;
    _risposte[_g[_turno]] = p;
    setState(() {
      _errore = null;
      _turno++;
      _passa = true;
      if (_turno >= _g.length) _calcola();
    });
  }

  final _somme = <GiocatoreParty, double>{};
  void _calcola() {
    widget.imp.momenti.telepatia(_risposte);
    _punti = {};
    for (final a in _g) {
      final p = (_somme[a]! / (_g.length - 1)).round();
      final identiche = _g.where((b) => b != a && _risposte[b] == _risposte[a]).length;
      _punti![a] = p + identiche * 50;
      a.punti += _punti![a]!;
      a.telepatia += _punti![a]!;
    }
  }

  Future<void> _chiudi() async {
    widget.onFine();
  }

  @override
  Widget build(BuildContext context) {
    if (_punti != null) {
      final ord = _punti!.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      return _Annuncio(
        sopra: tr('TELEPATIA'),
        titolo: tr('Le vostre menti…'),
        testo: _tema,
        pulsante: tr('Classifica'),
        onTap: _chiudi,
        extra: Column(children: [
          for (final e in ord)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Expanded(child: Text('${e.key.nome}: ${_risposte[e.key]}', style: const TextStyle(color: kTesto, fontSize: 15.5))),
                Text('+${e.value}', style: const TextStyle(color: kOro, fontWeight: FontWeight.w800)),
              ]),
            ),
        ]),
      );
    }
    if (_passa) {
      return _Passa(a: _g[_turno], nota: tr('Gli altri non guardano: la tua parola è segreta.'), onPronto: () => setState(() => _passa = false));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(children: [
        _BarraRound(tr('TELEPATIA'), turno: tr('Tocca a {nome}', {'nome': _g[_turno].nome})),
        Expanded(
          child: Center(
            child: SingleChildScrollView(primary: false, padding: const EdgeInsets.symmetric(vertical: 10),
              child: SizedBox(width: double.infinity, child: SuperficieCeleste(raggio: 20, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
                child: Text(_tema, textAlign: TextAlign.center, style: serif(24, color: kOroTitolo))))),
          ),
        ),
        if (_errore != null) Semantics(liveRegion: true, child: Text(_errore!, style: const TextStyle(color: kArancio))),
        if (_valutando) Semantics(liveRegion: true, child: Text(tr('Caricamento…'), style: const TextStyle(color: kCiano))),
        AbsorbPointer(absorbing: _valutando, child: _Scrivi(suggerimento: tr('La prima parola che pensi…'), onInvio: _risposta)),
      ]),
    );
  }
}

// ================================================================ Bomba

class _RoundBomba extends StatefulWidget {
  final Gioco gioco;
  final ImpostazioniParty imp;
  final Enigma? Function(Set<String> escluse) nuovo;
  final VoidCallback onFine;
  final math.Random rnd;
  const _RoundBomba({super.key, required this.gioco, required this.imp, required this.nuovo, required this.onFine, required this.rnd});
  @override
  State<_RoundBomba> createState() => _RoundBombaState();
}

class _RoundBombaState extends State<_RoundBomba> {
  static const _soglie = [40, 50, 65, 75, 85, 90];
  int _turno = 0, _passaggi = 0, _bombe = 0, _chiave = 0;
  bool _passa = true, _esplosa = false;
  late int _miccia;
  final _premiate = <String>{};
  final _svelate = <String>{};
  Enigma? _enigma;
  String? _esito;

  // Anche quando la bomba esplode senza soluzione, la risposta viene
  // rivelata a tutti. Non riproporla nelle bombe successive.
  void _cambiaEnigma() {
    final precedente = _enigma;
    if (precedente != null) _svelate.add(normalizza(precedente.parola));
    _enigma = widget.nuovo({..._premiate, ..._svelate});
  }

  List<GiocatoreParty> get _g => widget.imp.giocatori;
  int get _soglia => _soglie[math.min(_passaggi, _soglie.length - 1)];

  @override
  void initState() {
    super.initState();
    _turno = widget.rnd.nextInt(_g.length);
    _cambiaEnigma();
    _miccia = 25 + widget.rnd.nextInt(30);
  }

  bool _valutando = false;
  Future<void> _risposta(String w) async {
    final enigma = _enigma;
    if (enigma == null || _esplosa || _passa || _valutando) return;
    final bomba = _chiave;
    final scritta = normalizza(w);
    if (_premiate.contains(scritta)) {
      _ripetuta();
      return;
    }
    _valutando = true;
    final Affinita a;
    try {
      a = await widget.gioco.valutaEnigma(enigma, w);
    } catch (_) {
      if (mounted && bomba == _chiave && !_esplosa) {
        setState(() => _esito = tr('Riprova'));
      }
      return;
    } finally {
      if (bomba == _chiave) _valutando = false;
    }
    if (!mounted || bomba != _chiave || _esplosa || _passa) return;
    // Anche la correzione di un refuso può ricondurre a una risposta premiata.
    final parola = normalizza(a.parola);
    if (_premiate.contains(parola)) {
      _ripetuta();
      return;
    }
    final pct = a.percentuale ?? 0;
    if (a.percentuale != null) _g[_turno].segna(a.parola, pct);
    if (pct >= _soglia || a.esatta) {
      Effetti.suono('vicino');
      _g[_turno].punti += 20;
      setState(() {
        _premiate.addAll([scritta, parola]);
        if (a.esatta) {
          _g[_turno].trovate++;
          _cambiaEnigma();
          _esito = tr('+20 punti · Nuovo enigma. La miccia continua!');
        } else {
          _esito = tr('+20 punti · La bomba passa!');
        }
        // Solo una nuova bomba cambia _chiave e ricrea il timer.
        _passaggi++;
        _turno = (_turno + 1) % _g.length;
        _passa = true;
      });
    } else {
      Effetti.vibra(1);
      setState(() => _esito = a.percentuale == null ? tr('Non conosco «{w}»', {'w': w}) : tr('«{parola}» {pct}: serve almeno {soglia}%', {'parola': a.parola, 'pct': formattaPct(pct), 'soglia': _soglia}));
    }
  }

  void _ripetuta() {
    setState(() => _esito = tr('Parola già premiata. Provane un’altra!'));
  }

  Future<void> _esplodi() async {
    if (_esplosa || _enigma == null) return;
    Effetti.vibra(3);
    Effetti.suono('persa');
    final chi = _g[_turno];
    final protetto = chi.scudo;
    chi.scudo = false;
    if (!protetto) chi.punti -= 50;
    chi.bombe++;
    setState(() {
      _esplosa = true;
      _esito = tr('💥 BOOM! La bomba è esplosa in mano a {nome}{testo}', {'nome': chi.nome, 'testo': protetto ? tr(' (lo scudo lo salva)') : ' · −50'}).replaceFirst('💥 ', '');
    });
  }

  void _avanti() {
    if (!_esplosa) return;
    _bombe++;
    if (_bombe >= 3) {
      widget.onFine();
      return;
    }
    setState(() {
      _cambiaEnigma();
      _valutando = false;
      _esplosa = false;
      _passaggi = 0;
      _miccia = 25 + widget.rnd.nextInt(30);
      _esito = null;
      _passa = true;
      _chiave++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final enigma = _enigma;
    if (enigma == null) {
      return _Annuncio(
        sopra: tr('BOMBA {numero} DI 3', {'numero': _bombe + 1}),
        titolo: '',
        testo: tr('Enigmi esauriti. Nessuna penalità per l’ultima bomba.'),
        pulsante: tr('Classifica'),
        onTap: widget.onFine,
      );
    }
    if (_esplosa) {
      return _Annuncio(
          sopra: tr('BOMBA {numero} DI 3', {'numero': _bombe + 1}),
          titolo: '',
          testo: tr('{esito}\nLa parola era «{parola}».', {'esito': _esito ?? '', 'parola': enigma.parola}),
          pulsante: _bombe >= 2 ? tr('Classifica') : tr('Nuova bomba'),
          onTap: _avanti);
    }
    return Stack(children: [
      // la miccia brucia anche mentre il telefono passa di mano
      Positioned(
          left: 0, right: 0, top: 0, child: Center(child: _Tempo(key: ValueKey('m$_chiave'), secondi: _miccia, nascosto: true, onScaduto: _esplodi))),
      if (_passa)
        _Passa(a: _g[_turno], nota: _esito ?? tr('Hai la bomba! Serve almeno {soglia}% per passarla.', {'soglia': _soglia}), onPronto: () => setState(() {
          _passa = false;
          _esito = null;
        }))
      else
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 46, 12, 8),
          child: Column(children: [
            _BarraRound(tr('💣 {nome} · serve {soglia}%', {'nome': _g[_turno].nome, 'soglia': _soglia}).replaceFirst('💣 ', ''), colore: const Color(0xFFFF9B9B)),
            const SizedBox(height: 10),
            Expanded(child: _CartaIndizi(enigma.indizi.take(2 + _passaggi ~/ 2).toList(), prima: [
              if (_esito != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Semantics(liveRegion: true, child: Text(_esito!,
                textAlign: TextAlign.center, style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700)))),
            ])),
            const SizedBox(height: 8),
            _Scrivi(suggerimento: tr('Veloce!'), onInvio: _risposta),
          ]),
        ),
    ]);
  }
}

// ================================================================ Impostore

class _RoundImpostore extends StatefulWidget {
  final Gioco gioco;
  final ImpostazioniParty imp;
  final Enigma enigma;
  final VoidCallback onFine;
  final math.Random rnd;
  const _RoundImpostore({super.key, required this.gioco, required this.imp, required this.enigma, required this.onFine, required this.rnd});
  @override
  State<_RoundImpostore> createState() => _RoundImpostoreState();
}

enum _FaseImp { mostra, associa, vota, rivela, indovina, fine }

class _RoundImpostoreState extends State<_RoundImpostore> {
  late final GiocatoreParty _impostore = widget.imp.giocatori[widget.rnd.nextInt(widget.imp.giocatori.length)];
  _FaseImp _fase = _FaseImp.mostra;
  int _turno = 0;
  bool _passa = true, _visto = false;
  final Map<GiocatoreParty, String> _assoc = {};
  final Map<GiocatoreParty, int> _voti = {};
  String? _errore, _esito;

  List<GiocatoreParty> get _g => widget.imp.giocatori;
  String get _parola => widget.enigma.parola;

  void _avanti() {
    setState(() {
      _turno++;
      _passa = true;
      _visto = false;
      _errore = null;
      if (_turno >= _g.length) {
        _turno = 0;
        _fase = switch (_fase) { _FaseImp.mostra => _FaseImp.associa, _FaseImp.associa => _FaseImp.vota, _ => _FaseImp.rivela };
        if (_fase == _FaseImp.rivela) _rivela();
      }
    });
  }

  void _associa(String w) {
    final p = widget.gioco.sasd.forma(w) ?? normalizza(w);
    if (!widget.gioco.sasd.conosce(p)) {
      setState(() => _errore = tr('Non conosco «{p}»', {'p': p}));
      return;
    }
    if (!AehtraGioco.nonSvela(p, _parola, widget.enigma.forme)) {
      setState(() => _errore = tr('Non puoi dire la parola!'));
      return;
    }
    _assoc[_g[_turno]] = p;
    _avanti();
  }

  void _vota(GiocatoreParty v) {
    _voti[v] = (_voti[v] ?? 0) + 1;
    _avanti();
  }

  bool _preso = false;
  void _rivela() {
    final max = _voti.values.fold<int>(0, math.max);
    final piuVotati = [for (final e in _voti.entries) if (e.value == max) e.key];
    _preso = piuVotati.length == 1 && piuVotati.first == _impostore;
    if (_preso) {
      for (final x in _g) {
        if (x != _impostore) x.punti += 50;
      }
      _esito = tr('Preso! {nome} era l\'impostore. Ora può salvarsi indovinando la parola.', {'nome': _impostore.nome});
    } else {
      widget.imp.momenti.impostore(_impostore);
      _impostore.punti += 100;
      _esito = tr('L\'impostore era {nome} e l\'ha fatta franca! +100', {'nome': _impostore.nome});
    }
  }

  void _indovina(String w) {
    final a = widget.gioco.sasd.valuta(widget.enigma, w);
    if (a.esatta) {
      _impostore.punti += 100;
      _esito = tr('{nome} ha indovinato «{parola}»: +100!', {'nome': _impostore.nome, 'parola': _parola});
    } else {
      _esito = tr('«{parola}» non è la parola: era «{parola2}».', {'parola': a.parola, 'parola2': _parola});
    }
    setState(() => _fase = _FaseImp.fine);
  }

  Future<void> _chiudi() async {
    widget.onFine();
  }

  Widget _elencoAssociazioni() => _assoc.isEmpty ? const SizedBox.shrink() : SizedBox(width: double.infinity, child: SuperficieCeleste(child: Column(children: [
        for (final e in _assoc.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text('${e.key.nome}: ${e.value}', style: const TextStyle(color: kTesto, fontSize: 16)),
          ),
      ])));

  @override
  Widget build(BuildContext context) {
    final chi = _g[_turno];
    switch (_fase) {
      case _FaseImp.rivela:
        return _Annuncio(
          sopra: tr('IMPOSTORE'),
          titolo: _preso ? tr('Scoperto!') : tr('Fatta franca!'),
          testo: _esito!,
          pulsante: _preso ? tr('Passa il telefono all\'impostore') : tr('Classifica'),
          onTap: () => _preso ? setState(() => _fase = _FaseImp.indovina) : widget.onFine(),
        );
      case _FaseImp.indovina:
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            _BarraRound(tr('{nome}, qual era la parola?', {'nome': _impostore.nome})),
            const SizedBox(height: 10),
            Expanded(child: SingleChildScrollView(child: _elencoAssociazioni())),
            _Scrivi(suggerimento: tr('La parola segreta…'), onInvio: _indovina),
          ]),
        );
      case _FaseImp.fine:
        return _Annuncio(sopra: tr('IMPOSTORE'), titolo: _parola.toUpperCase(), testo: _esito!, pulsante: tr('Classifica'), onTap: _chiudi);
      default:
        break;
    }
    if (_passa) {
      return _Passa(
        a: chi,
        nota: switch (_fase) {
          _FaseImp.mostra => tr('Guarda il tuo ruolo senza farlo vedere.'),
          _FaseImp.associa => tr('Scrivi un\'associazione con la parola.'),
          _ => tr('Vota in segreto chi è l\'impostore.'),
        },
        onPronto: () => setState(() => _passa = false),
      );
    }
    switch (_fase) {
      case _FaseImp.mostra:
        final imp = chi == _impostore;
        return _Annuncio(
          sopra: tr('IL TUO RUOLO'),
          titolo: _visto ? (imp ? tr('Sei l\'impostore') : _parola.toUpperCase()) : tr('Tocca per vedere'),
          testo: _visto
              ? (imp ? tr('Non conosci la parola: ascolta gli altri e fingi.') : tr('Questa è la parola. Non farti scoprire dall\'impostore.'))
              : tr('Assicurati che nessuno guardi.'),
          pulsante: _visto ? tr('Fatto, passa avanti') : tr('Mostra'),
          onTap: () => _visto ? _avanti() : setState(() => _visto = true),
        );
      case _FaseImp.associa:
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            _BarraRound(tr('{nome}, la tua associazione', {'nome': chi.nome})),
            const SizedBox(height: 8),
            Expanded(child: SingleChildScrollView(child: _elencoAssociazioni())),
            if (_errore != null) Semantics(liveRegion: true, child: Text(_errore!, style: const TextStyle(color: kArancio))),
            _Scrivi(suggerimento: tr('Una parola…'), onInvio: _associa),
          ]),
        );
      default:
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            _BarraRound(tr('{nome}, chi è l\'impostore?', {'nome': chi.nome})),
            const SizedBox(height: 10),
            _elencoAssociazioni(),
            const SizedBox(height: 14),
            for (final x in _g)
              if (x != chi)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PulsanteOro(x.nome, altezza: 46, dimensione: 16, onTap: () => _vota(x)),
                ),
          ]),
        );
    }
  }
}

// ================================================================ classifica e podio

// Il punteggio determina il posto anche a parità. Lo stesso criterio vale
// dopo ogni manche e sul podio finale.
int _posto(List<GiocatoreParty> ordine, int i) =>
    ordine.indexWhere((g) => g.punti == ordine[i].punti) + 1;

class _Classifica extends StatelessWidget {
  final ImpostazioniParty imp;
  final int indice;
  bool get ultimo => indice + 1 == imp.round.length;
  final VoidCallback onAvanti;
  const _Classifica({required this.imp, required this.indice, required this.onAvanti});

  @override
  Widget build(BuildContext context) {
    final ord = [...imp.giocatori]..sort((a, b) => b.punti.compareTo(a.punti));
    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(18),
        child: Pannello(
          raggio: 22,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _Avanzamento(indice, imp.round.length),
            const SizedBox(height: 10),
            Semantics(header: true, child: Text(tr('Classifica'), style: serif(26))),
            Text(tr('ROUND {numero} DI {totale}', {'numero': indice + 1, 'totale': imp.round.length}),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: kSmorto)),
            const SizedBox(height: 10),
            if (imp.squadre) ...[
              Row(children: [
                for (final s in [0, 1])
                  Expanded(child: Column(children: [
                    Text(nomiSquadre[s], style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                    Text('${puntiSquadra(imp, s)}', style: serif(24, color: kOro)),
                  ])),
              ]),
              const Divider(color: kBordoTasto),
            ],
            for (var i = 0; i < ord.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(width: 34, child: _posto(ord, i) <= 3 ? MedagliaPodio(_posto(ord, i), lato: 26)
                    : Text(etichettaPosizione(_posto(ord, i), Lingua.codice.value), style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700))),
                  AvatarCornice(cornice: 'nessuna', ritratto: ord[i].ritratto, dimensione: 34),
                  const SizedBox(width: 10),
                  Expanded(child: Text(imp.squadre ? '${ord[i].nome} · ${nomiSquadre[ord[i].squadra]}' : ord[i].nome,
                      style: TextStyle(color: _posto(ord, i) == 1 ? kOroChiaro : kTesto, fontWeight: _posto(ord, i) == 1 ? FontWeight.w700 : FontWeight.w500, fontSize: 16))),
                  ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .23),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('${ord[i].punti}', style: serif(18, color: kOro), textAlign: TextAlign.end),
                      if (imp.momenti.variazione(ord[i]) case final delta when delta != 0)
                        Text(delta > 0 ? '+$delta' : '$delta',
                            semanticsLabel: tr('Punti del round: {n}', {'n': delta}),
                            style: TextStyle(color: delta > 0 ? kCiano : const Color(0xFFFF9B9B),
                                fontSize: 12, fontWeight: FontWeight.bold)),
                    ])),
                ]),
              ),
            const SizedBox(height: 14),
            if (!ultimo) Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(tr(presentazioni[imp.round[indice + 1]]!.$1), textAlign: TextAlign.center,
                  style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700))),
            PulsanteOro(ultimo ? tr('Il podio!') : tr('Prossimo round'), onTap: onAvanti),
          ]),
        ),
      ),
    );
  }
}

/// Icone vettoriali anche nei browser che non incorporano un font emoji.
class _VoceFesta extends StatelessWidget {
  final IconData icona;
  final String testo;
  final bool titolo;
  const _VoceFesta(this.icona, this.testo, {this.titolo = false});

  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icona, color: kOro, size: titolo ? 20 : 16),
    const SizedBox(width: 7),
    Expanded(child: Text(testo, style: titolo ? serif(20, color: kOroChiaro)
        : const TextStyle(color: kTesto, height: 1.5))),
  ]);
}

class _Podio extends StatefulWidget {
  final Gioco gioco;
  final ImpostazioniParty imp;
  final Set<String> evitate;
  const _Podio({required this.gioco, required this.imp, required this.evitate});
  @override
  State<_Podio> createState() => _PodioState();
}

class _PodioState extends State<_Podio> with ScenaMusica<_Podio> {
  @override
  String get scenaMusica => 'premiazione';

  ImpostazioniParty get imp => widget.imp;
  bool _chiusura = false;

  Future<void> _chiudi({bool rivincita = false}) async {
    if (_chiusura || ModalRoute.isCurrentOf(context) == false) return;
    setState(() => _chiusura = true);
    final g = widget.gioco;
    final sessione = (g.account.token, g.account.codice);
    final online = g.account.registrato && g.account.economiaAttiva;
    final premio = await PremioModo.riscuoti(g, 'party-fine', 30);
    if (!mounted || ModalRoute.isCurrentOf(context) == false) return;
    if (online && sessione == (g.account.token, g.account.codice)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(premio.testo())));
    }
    if (rivincita) {
      final prossima = imp.rivincita();
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) =>
          _Serata(gioco: widget.gioco, imp: prossima, evitate: widget.evitate)));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ord = [...imp.giocatori]..sort((a, b) => b.punti.compareTo(a.punti));
    final migliore = [...imp.giocatori]..sort((a, b) => b.migliorePct.compareTo(a.migliorePct));
    final telepate = [...imp.giocatori]..sort((a, b) => b.telepatia.compareTo(a.telepatia));
    final bombarolo = [...imp.giocatori]..sort((a, b) => b.bombe.compareTo(a.bombe));
    final String vincitore;
    if (imp.squadre) {
      final a = puntiSquadra(imp, 0), b = puntiSquadra(imp, 1);
      vincitore = a == b ? tr('Pareggio tra Sole e Luna!') : tr('Vince la squadra {b}!', {'b': nomiSquadre[a > b ? 0 : 1]});
    } else {
      vincitore = ord[0].punti == ord[1].punti ? tr('Pareggio!') : tr('Vince {nome}!', {'nome': ord.first.nome});
    }
    return Scaffold(
      body: Cosmo(scena: 'party', lettura: true,
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.all(18), children: [
            PalcoParty(
              colore: kOroChiaro, podio: true,
              child: Center(child: SizedBox.square(dimension: 96, child: Scultura3D(
                percorso: 'assets/grafica/coppe/coppa_party_oro.webp',
                stile: Stile3D.premio,
                alternativa: Image.asset('assets/grafica/coppe/coppa_party_oro.webp',
                  width: 96, height: 96, excludeFromSemantics: true,
                  cacheHeight: (96 * MediaQuery.devicePixelRatioOf(context)).ceil(),
                  errorBuilder: (_, __, ___) => const Icon(Icons.emoji_events, size: 60, color: kOro)),
              ))),
            ),
            Semantics(header: true, child: Text(vincitore, textAlign: TextAlign.center,
                style: serif(30, color: kOroChiaro))),
            if (imp.squadre)
              Text('${nomiSquadre[0]} ${puntiSquadra(imp, 0)} · ${puntiSquadra(imp, 1)} ${nomiSquadre[1]}',
                  textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontSize: 16)),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final pos in const [1, 0, 2])
                if (pos < ord.length)
                  Expanded(
                    child: Column(children: [
                      AvatarCornice(cornice: 'nessuna', ritratto: ord[pos].ritratto, dimensione: _posto(ord, pos) == 1 ? 74 : 56),
                      Text(ord[pos].nome, textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                      Text('${ord[pos].punti}', style: const TextStyle(color: kOro)),
                      const SizedBox(height: 4),
                      Container(
                        height: const [88.0, 66.0, 52.0][_posto(ord, pos) - 1],
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                            colors: [const [Color(0x99E9C88D), Color(0x99C9CCE0), Color(0x99D09A6A)][_posto(ord, pos) - 1], kInchiostro]),
                          border: Border.all(color: kBordoOro),
                        ),
                        alignment: Alignment.center,
                        child: MedagliaPodio(_posto(ord, pos), lato: _posto(ord, pos) == 1 ? 44 : 34),
                      ),
                    ]),
                  ),
            ]),
            const SizedBox(height: 18),
            Pannello(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (migliore.first.migliore.isNotEmpty)
                  _VoceFesta(Icons.auto_awesome_rounded, tr('✨ Miglior risposta: «{migliore}» di {nome} ({migliorePct})', {'migliore': migliore.first.migliore, 'nome': migliore.first.nome, 'migliorePct': formattaPct(migliore.first.migliorePct)}).replaceFirst('✨ ', '')),
                if (telepate.first.telepatia > 0) _VoceFesta(Icons.psychology_rounded, tr('🧠 Mente telepatica: {nome}', {'nome': telepate.first.nome}).replaceFirst('🧠 ', '')),
                if (bombarolo.first.bombe > 0) _VoceFesta(Icons.timer_rounded, tr('💣 Calamita per bombe: {nome}', {'nome': bombarolo.first.nome}).replaceFirst('💣 ', '')),
                for (var i = 0; i < ord.length; i++) Text(tr('{i}° {nome} · {punti} punti', {'i': _posto(ord, i), 'nome': ord[i].nome, 'punti': ord[i].punti}), style: const TextStyle(color: kSmorto, height: 1.5)),
              ]),
            ),
            const SizedBox(height: 14),
            PagellaParty(imp: imp),
            const SizedBox(height: 10),
            Center(child: Builder(builder: (c) => TextButton.icon(
              icon: const Icon(Icons.ios_share_rounded, size: 18),
              label: Text(tr('Condividi')),
              // Condividi il risultato del tavolo, mai gli indizi o i tentativi.
              onPressed: _chiusura ? null : () => condividi(c,
                  ['Allusive Party', vincitore,
                    if (imp.squadre) '${nomiSquadre[0]} ${puntiSquadra(imp, 0)} · ${puntiSquadra(imp, 1)} ${nomiSquadre[1]}',
                    for (var i = 0; i < ord.length; i++)
                      tr('{i}° {nome} · {punti} punti', {'i': _posto(ord, i), 'nome': ord[i].nome, 'punti': ord[i].punti}),
                  ].join('\n')),
            ))),
            const SizedBox(height: 6),
            // Online il bonus può essere già esaurito su un altro dispositivo.
            PulsanteOro(widget.gioco.account.registrato && widget.gioco.account.economiaAttiva
                ? tr('Fine serata (+30 monete)').split(' (').first
                : tr('Fine serata (+30 monete)').replaceFirst('30', '${Listino.premio('party-fine', 30)}'),
                onTap: _chiusura ? null : _chiudi),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _chiusura ? null : () => _chiudi(rivincita: true),
              icon: const Icon(Icons.replay_rounded, size: 18),
              label: Text(tr('Rivincita con lo stesso gruppo'), textAlign: TextAlign.center),
            ),
          ]),
        ),
      ),
    );
  }
}


/// Una riga della pagella: chi, quanto vale in media, e il suo titolo della serata.
class VocePagella {
  final GiocatoreParty g;
  final String titolo, motivo;
  const VocePagella(this.g, this.titolo, this.motivo);
}

/// Assegna a ciascuno un titolo diverso, partendo dal suo punto più forte.
List<VocePagella> pagella(List<GiocatoreParty> giocatori) {
  final liberi = [...giocatori];
  final out = <VocePagella>[];
  void dai(String titolo, String Function(GiocatoreParty) motivo, double Function(GiocatoreParty) valore, {double minimo = 0.0001}) {
    if (liberi.isEmpty) return;
    final c = [...liberi]..sort((a, b) => valore(b).compareTo(valore(a)));
    if (valore(c.first) < minimo) return;
    liberi.remove(c.first);
    out.add(VocePagella(c.first, titolo, motivo(c.first)));
  }
  dai(tr('Il Poeta'), (g) => tr('la parola più vicina: «{migliore}» ({migliorePct})', {'migliore': g.migliore, 'migliorePct': formattaPct(g.migliorePct)}), (g) => g.migliorePct);
  dai(tr('Il Detective'), (g) => tr('{trovate} parole trovate', {'trovate': g.trovate}), (g) => g.trovate.toDouble());
  dai(tr('Il Costante'), (g) => tr('media del {media} in {risposte} risposte', {'media': formattaPct(g.media), 'risposte': g.risposte}), (g) => g.media);
  dai(tr('La Mente Telepatica'), (g) => tr('{telepatia} punti in Telepatia', {'telepatia': g.telepatia}), (g) => g.telepatia.toDouble());
  dai(tr('Il Chiacchierone'), (g) => tr('{risposte} parole provate', {'risposte': g.risposte}), (g) => g.risposte.toDouble());
  dai(tr('La Calamita per bombe'), (g) => tr('{bombe} bombe esplose in mano', {'bombe': g.bombe}), (g) => g.bombe.toDouble());
  for (final g in liberi) {
    out.add(VocePagella(g, tr('Lo Spirito Libero'), g.risposte == 0 ? tr('ha giocato di stile') : tr('media del {media}', {'media': formattaPct(g.media)})));
  }
  // nell'ordine in cui sono seduti al tavolo
  out.sort((a, b) => giocatori.indexOf(a.g).compareTo(giocatori.indexOf(b.g)));
  return out;
}

/// La pagella di fine serata: un titolo e due numeri per ogni giocatore.
class PagellaParty extends StatelessWidget {
  final ImpostazioniParty imp;
  const PagellaParty({super.key, required this.imp});
  @override
  Widget build(BuildContext context) => Pannello(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _VoceFesta(Icons.workspace_premium_outlined,
              tr('📜 Pagella della serata').replaceFirst('📜 ', ''), titolo: true),
          const SizedBox(height: 8),
          for (final v in pagella(imp.giocatori))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                AvatarCornice(cornice: 'nessuna', ritratto: v.g.ritratto, dimensione: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${v.g.nome} · ${v.titolo}', style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                    Text(v.motivo, style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                  ]),
                ),
                Text(v.g.risposte == 0 ? '–' : formattaPct(v.g.media), style: serif(16, color: kOro)),
              ]),
            ),
        ]),
      );
}
