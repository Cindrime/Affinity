import 'diagnostica.dart' show Diagnostica;
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, ValueNotifier;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'lingua.dart';

enum DestinazioneLocale { daily, serale }

/// Idea 79: una sola notifica al giorno, all'ora scelta dal giocatore (o nessuna).
/// È locale: la programma il telefono, il server non sa nulla.
class Notifiche {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _pronto = false;
  static final bool _prova = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  static const _chiave = 'affinity-notifica-ora';
  static const _chiaveFuso = 'affinity-notifica-fuso';

  /// Promemoria del Daily: mai di notte. Fuori da 8:00-21:59 (ora del telefono) si usa le 19:00.
  static const oraPredefinita = 19, primaOraGiorno = 8, ultimaOraGiorno = 21;
  static int oraSicura(int? ora) =>
      ora == null || ora < primaOraGiorno || ora > ultimaOraGiorno ? oraPredefinita : ora;

  /// Prossimo promemoria del Daily all'ora [ora] nel fuso [luogo] del giocatore (oggi se non è passata).
  static tz.TZDateTime prossimoPromemoria(tz.Location luogo, int ora, {DateTime? adesso}) {
    final ora0 = adesso == null ? tz.TZDateTime.now(luogo) : tz.TZDateTime.from(adesso, luogo);
    var quando = tz.TZDateTime(luogo, ora0.year, ora0.month, ora0.day, oraSicura(ora));
    if (!quando.isAfter(ora0)) quando = tz.TZDateTime(luogo, ora0.year, ora0.month, ora0.day + 1, oraSicura(ora));
    return quando;
  }

  /// Fuso del telefono senza nome IANA (Android, o iOS se il canale non risponde): un fuso con lo stesso
  /// scarto da UTC adesso. Roma se coincide, così in Italia non cambia nulla.
  static tz.Location fusoDaScarto(Duration scarto, {DateTime? adesso}) {
    final ms = (adesso ?? DateTime.now()).millisecondsSinceEpoch;
    bool uguale(tz.Location l) => l.timeZone(ms).offset == scarto.inMilliseconds;
    final roma = tz.getLocation('Europe/Rome');
    if (uguale(roma)) return roma;
    for (final l in tz.timeZoneDatabase.locations.values) {
      if (l.name.contains('/') && !l.name.startsWith('Etc/') && uguale(l)) return l;
    }
    return tz.UTC;
  }

  /// Fuso IANA del telefono (es. «America/New_York»), dal canale iOS del gioco.
  static Future<tz.Location> _fusoTelefono() async {
    try {
      final nome = await const MethodChannel('allusive/calore').invokeMethod<String>('fuso');
      if (nome != null && nome.isNotEmpty) return tz.getLocation(nome);
    } catch (_) { /* Si usa il fuso di riserva se il sistema non fornisce il nome. */ }
    return fusoDaScarto(DateTime.now().timeZoneOffset);
  }

  /// Ora scelta (0-23), o null se spenta.
  static int? ora(SharedPreferences p) => p.getInt(_chiave);

  // Gli ID sono presenti anche nei promemoria già programmati senza payload.
  static final apertura = ValueNotifier<DestinazioneLocale?>(null);

  static void tocco(int? id) {
    if (id == 2) {
      apertura.value = DestinazioneLocale.serale;
    } else if (id == 1 || (id != null && id >= _idSerie && id < _idSerie + _giorniSerie)) {
      apertura.value = DestinazioneLocale.daily;
    }
  }

  static Future<void> avvio(SharedPreferences p) async {
    if (kIsWeb || _prova || !(Platform.isIOS || Platform.isAndroid)) return;
    try {
      await _prepara();
      final dettagli = await _plugin.getNotificationAppLaunchDetails();
      if (dettagli?.didNotificationLaunchApp == true && apertura.value == null) {
        tocco(dettagli?.notificationResponse?.id);
      }
    } catch (_) {
      // Il plugin può essere indisponibile. L'avvio deve proseguire.
    }
    await allineaFuso(p);
  }

  static Future<void> _prepara() async {
    if (_pronto) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
    ), onDidReceiveNotificationResponse: (risposta) => tocco(risposta.id));
    _pronto = true;
  }

  /// Imposta (o spegne con null) la notifica giornaliera. Restituisce false se il permesso è negato.
  static Future<bool> imposta(SharedPreferences p, int? ora) async {
    if (kIsWeb) return false;
    await p.remove('affinity-notifica-serie');
    if (ora == null) {
      await p.remove(_chiave);
    } else {
      await p.setInt(_chiave, ora);
    }
    if (_prova) return true;
    try {
      await _prepara();
      await _plugin.cancel(1);
      for (var i = 0; i < _giorniSerie; i++) {
        await _plugin.cancel(_idSerie + i);
      }
      if (ora == null) return true;
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      final okIos = await ios?.requestPermissions(alert: true, sound: true) ?? true;
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final okAndroid = await android?.requestNotificationsPermission() ?? true;
      if (!okIos || !okAndroid) return false;
      // nel fuso del giocatore (prima era sempre Roma: le 19 italiane sono le 3 di notte a Tokyo)
      final luogo = await _fusoTelefono();
      final quando = prossimoPromemoria(luogo, ora);
      await p.setString(_chiaveFuso, luogo.name);
      await _plugin.zonedSchedule(
        1,
        tr('Allusive'),
        tr('Il Daily di oggi ti aspetta: una parola nuova scelta da Surrexi.'),
        quando,
        NotificationDetails(
          android: AndroidNotificationDetails('daily', tr('Daily'), channelDescription: tr('Una notifica al giorno per il Daily')),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Salvaserie (13/12/2026): invece di una frase sempre uguale, il promemoria dei prossimi 7 giorni
  /// dice a che punto è la serie (calcolato oggi come se il giocatore non tornasse prima). Se il Daily
  /// di oggi è già fatto, oggi non suona. Dopo i 7 giorni resta il promemoria di sempre, ogni giorno.
  /// Si riprogramma a ogni apertura e dopo ogni Daily, quindi il testo non resta mai indietro.
  static const _idSerie = 101, _giorniSerie = 7;

  /// Ultimo programma fatto (per le prove e per non rifarlo uguale): giorno → testo.
  static Map<String, String> ultimoProgramma = const {};

  static Future<void> programmaSerie(SharedPreferences p,
      {required String oggi, required bool fattoOggi, required String Function(String giorno) testo, DateTime? adesso}) async {
    if (kIsWeb) return;
    final h = ora(p);
    if (h == null) return;
    final ora0 = adesso ?? DateTime.now();
    final inizio = fattoOggi || ora0.hour >= h ? 1 : 0;
    final giorni = {for (var i = 0; i < _giorniSerie; i++) _piuGiorni(oggi, inizio + i): ''};
    for (final g in giorni.keys) {
      giorni[g] = testo(g);
    }
    final firma = '$h|${giorni.entries.map((e) => '${e.key}=${e.value}').join('|')}';
    if (p.getString('affinity-notifica-serie') == firma) return;
    ultimoProgramma = giorni;
    if (_prova) {
      await p.setString('affinity-notifica-serie', firma);
      return;
    }
    try {
      await _prepara();
      await _plugin.cancel(1);
      for (var i = 0; i < _giorniSerie; i++) {
        await _plugin.cancel(_idSerie + i);
      }
      final dettagli = NotificationDetails(
        android: AndroidNotificationDetails('daily', tr('Daily'), channelDescription: tr('Una notifica al giorno per il Daily')),
        iOS: const DarwinNotificationDetails(),
      );
      // nel fuso del telefono, come il promemoria di sempre (tz.local qui sarebbe UTC)
      final luogo = await _fusoTelefono();
      await p.setString(_chiaveFuso, luogo.name);
      var i = 0;
      for (final e in giorni.entries) {
        final d = DateTime.parse(e.key);
        final quando = tz.TZDateTime(luogo, d.year, d.month, d.day, oraSicura(h));
        if (quando.isAfter(tz.TZDateTime.now(luogo))) {
          await _plugin.zonedSchedule(_idSerie + i, tr('Allusive'), e.value, quando, dettagli,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime);
        }
        i++;
      }
      // dal giorno dopo l'ultimo: il promemoria di sempre, ogni giorno alla stessa ora
      final d = DateTime.parse(_piuGiorni(oggi, inizio + _giorniSerie));
      await _plugin.zonedSchedule(1, tr('Allusive'), tr('Il Daily di oggi ti aspetta: una parola nuova scelta da Surrexi.'),
          tz.TZDateTime(luogo, d.year, d.month, d.day, oraSicura(h)), dettagli,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time);
      await p.setString('affinity-notifica-serie', firma);
    } catch (_) { Diagnostica.recuperoLocale('Pianificazione del promemoria della serie non riuscita'); }
  }

  static String _piuGiorni(String g, int n) {
    final d = DateTime.parse('${g}T12:00:00Z').add(Duration(days: n));
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static const _chiaveChiesta = 'affinity-notifica-chiesta';

  /// Andrei (8/12/2026): nessuna voce nel gioco. Alla fine del primo Daily giocato si chiede una
  /// sola volta il permesso di iOS; se c'è, il promemoria del Daily parte alle 19:00 locali (o
  /// all'ora già scelta in passato). Spegnerla o cambiarla si fa dalle impostazioni dell'iPhone.
  static Future<void> dopoDaily(SharedPreferences p) async {
    if (kIsWeb || (p.getBool(_chiaveChiesta) ?? false)) return;
    await p.setBool(_chiaveChiesta, true);
    if (!await imposta(p, ora(p) ?? oraPredefinita)) await p.remove(_chiave);
  }

  /// All'apertura: se il promemoria del Daily è acceso ma era programmato in un altro fuso (le versioni
  /// vecchie usavano sempre Roma, o il giocatore ha viaggiato), lo riprogramma nel fuso di adesso.
  static Future<void> allineaFuso(SharedPreferences p) async {
    if (kIsWeb || _prova) return;
    final o = ora(p);
    if (o == null) return;
    try {
      await _prepara();
      final luogo = await _fusoTelefono();
      if (p.getString(_chiaveFuso) == luogo.name && oraSicura(o) == o) return;
      await imposta(p, oraSicura(o));
    } catch (_) { Diagnostica.recuperoLocale('Ripristino del promemoria non riuscito'); }
  }

  /// Token APNs dell'iPhone per le notifiche mandate dal pannello admin (null se Apple non lo dà,
  /// per esempio nelle build installate a mano senza il permesso push).
  static Future<String?> tokenPush() async {
    if (kIsWeb || _prova || !Platform.isIOS) return null;
    try {
      return await const MethodChannel('allusive/push').invokeMethod<String>('tokenPush').timeout(const Duration(seconds: 20));
    } catch (_) {
      return null;
    }
  }

  // ---- Torneo serale: avviso alle 20:50, ogni giorno, solo se il giocatore lo chiede (notifica 2).
  static const _chiaveSerale = 'affinity-avviso-serale';

  static bool avvisoSerale(SharedPreferences p) => p.getBool(_chiaveSerale) ?? false;

  /// Accende o spegne l'avviso del torneo serale. Restituisce false se il permesso è negato.
  static Future<bool> impostaSerale(SharedPreferences p, bool acceso) async {
    if (kIsWeb) return false;
    await p.setBool(_chiaveSerale, acceso);
    if (_prova) return true;
    try {
      await _prepara();
      await _plugin.cancel(2);
      if (!acceso) return true;
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      final okIos = await ios?.requestPermissions(alert: true, sound: true) ?? true;
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final okAndroid = await android?.requestNotificationsPermission() ?? true;
      if (!okIos || !okAndroid) {
        await p.setBool(_chiaveSerale, false);
        return false;
      }
      // il torneo serale è alle 21 italiane per tutti: l'avviso resta sull'ora di Roma
      final roma = tz.getLocation('Europe/Rome');
      final ora0 = tz.TZDateTime.now(roma);
      var quando = tz.TZDateTime(roma, ora0.year, ora0.month, ora0.day, 20, 50);
      if (!quando.isAfter(ora0)) quando = quando.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        2,
        tr('Torneo serale'),
        tr('Tra 10 minuti si apre il torneo serale di Allusive: 5 enigmi, mezz\'ora, premi ai primi 3.'),
        quando,
        NotificationDetails(
          android: AndroidNotificationDetails('serale', tr('Torneo serale'), channelDescription: tr('Avviso 10 minuti prima del torneo serale')),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

class PreferenzePush {
  static const tipi = ['daily','tornei','amici'];
  final Future<(Map<String,dynamic>?, String?)> Function(String, Map<String,dynamic>?) richiesta;
  PreferenzePush(this.richiesta);

  Future<Map<String,bool>?> leggi([Map<String,bool>? modifica]) async {
    try {
      final (j, errore) = await richiesta('/api/acc/preferenze-notifiche',modifica);
      if (errore!=null || j==null || j['attivo']==false || tipi.any((k)=>j[k] is! bool)) return null;
      return {for(final k in tipi) k:j[k] as bool};
    } catch (_) {
      return null;
    }
  }

  static Future<bool> disattivate() async {
    if(kIsWeb || Notifiche._prova) return false;
    try {
      await Notifiche._prepara();
      if(Platform.isIOS){
        final ios=Notifiche._plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
        return (await ios?.checkPermissions())?.isEnabled==false;
      }
      if(Platform.isAndroid){
        final android=Notifiche._plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        return await android?.areNotificationsEnabled()==false;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  static Future<bool> apriImpostazioni() async {
    if(kIsWeb || !Platform.isIOS) return false;
    try {
      return await launchUrl(Uri.parse('app-settings:'),mode:LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
