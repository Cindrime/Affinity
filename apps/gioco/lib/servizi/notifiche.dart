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
    if (ora == null) {
      await p.remove(_chiave);
    } else {
      await p.setInt(_chiave, ora);
    }
    if (_prova) return true;
    try {
      await _prepara();
      await _plugin.cancel(1);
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
