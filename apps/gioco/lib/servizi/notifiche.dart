import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'lingua.dart';

/// Idea 79: una sola notifica al giorno, all'ora scelta dal giocatore (o nessuna).
/// È locale: la programma il telefono, il server non sa nulla.
class Notifiche {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _pronto = false;
  static final bool _prova = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  static const _chiave = 'affinity-notifica-ora';

  /// Ora scelta (0-23), o null se spenta.
  static int? ora(SharedPreferences p) => p.getInt(_chiave);

  static Future<void> _prepara() async {
    if (_pronto) return;
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Europe/Rome'));
    } catch (_) {}
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
    ));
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
      final ora0 = tz.TZDateTime.now(tz.local);
      var quando = tz.TZDateTime(tz.local, ora0.year, ora0.month, ora0.day, ora);
      if (!quando.isAfter(ora0)) quando = quando.add(const Duration(days: 1));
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
      var i = 0;
      for (final e in giorni.entries) {
        final d = DateTime.parse(e.key);
        final quando = tz.TZDateTime(tz.local, d.year, d.month, d.day, h);
        if (quando.isAfter(tz.TZDateTime.now(tz.local))) {
          await _plugin.zonedSchedule(_idSerie + i, tr('Allusive'), e.value, quando, dettagli,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime);
        }
        i++;
      }
      // dal giorno dopo l'ultimo: il promemoria di sempre, ogni giorno alla stessa ora
      final d = DateTime.parse(_piuGiorni(oggi, inizio + _giorniSerie));
      await _plugin.zonedSchedule(1, tr('Allusive'), tr('Il Daily di oggi ti aspetta: una parola nuova scelta da Surrexi.'),
          tz.TZDateTime(tz.local, d.year, d.month, d.day, h), dettagli,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time);
      await p.setString('affinity-notifica-serie', firma);
    } catch (_) {}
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
    if (!await imposta(p, ora(p) ?? 19)) await p.remove(_chiave);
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
      final ora0 = tz.TZDateTime.now(tz.local);
      var quando = tz.TZDateTime(tz.local, ora0.year, ora0.month, ora0.day, 20, 50);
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
