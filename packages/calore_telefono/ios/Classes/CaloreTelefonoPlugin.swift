import AVFoundation
import Flutter
import UIKit

/// Dice al gioco se l'iPhone è in Risparmio energetico o si sta scaldando,
/// così Allusive passa da solo alla grafica Eco finché non torna fresco.
public class CaloreTelefonoPlugin: NSObject, FlutterPlugin {
  private var canale: FlutterMethodChannel?
  private var audio: FlutterMethodChannel?
  private var canalePush: FlutterMethodChannel?
  private var attesaToken: FlutterResult?
  private var riserva = false

  public static func register(with registrar: FlutterPluginRegistrar) {
    let canale = FlutterMethodChannel(name: "allusive/calore", binaryMessenger: registrar.messenger())
    let istanza = CaloreTelefonoPlugin()
    istanza.canale = canale
    registrar.addMethodCallDelegate(istanza, channel: canale)
    // Notifiche mandate dal pannello admin (dicembre 2026): token APNs dell'iPhone, canale allusive/push.
    let push = FlutterMethodChannel(name: "allusive/push", binaryMessenger: registrar.messenger())
    istanza.canalePush = push
    registrar.addMethodCallDelegate(istanza, channel: push)
    registrar.addApplicationDelegate(istanza)
    // Solo notifiche. Categoria, attivazione e silenzioso restano al lettore.
    istanza.audio = FlutterMethodChannel(name: "allusive/sessione_audio", binaryMessenger: registrar.messenger())
    NotificationCenter.default.addObserver(istanza, selector: #selector(interruzione(_:)),
      name: AVAudioSession.interruptionNotification, object: nil)
    NotificationCenter.default.addObserver(istanza, selector: #selector(uscitaAudio(_:)),
      name: AVAudioSession.routeChangeNotification, object: nil)
    NotificationCenter.default.addObserver(istanza, selector: #selector(cambiato),
      name: ProcessInfo.thermalStateDidChangeNotification, object: nil)
    NotificationCenter.default.addObserver(istanza, selector: #selector(cambiato),
      name: Notification.Name.NSProcessInfoPowerStateDidChange, object: nil)
    UIDevice.current.isBatteryMonitoringEnabled = true
    for name in [UIDevice.batteryLevelDidChangeNotification, UIDevice.batteryStateDidChangeNotification] {
      NotificationCenter.default.addObserver(istanza, selector: #selector(cambiato),
        name: name, object: nil)
    }
  }

  @objc private func interruzione(_ nota: Notification) {
    guard let valore = nota.userInfo?[AVAudioSessionInterruptionTypeKey] as? NSNumber,
          let evento = AVAudioSession.InterruptionType(rawValue: valore.uintValue) else { return }
    // Al risveglio iOS può comunicare in ritardo la semplice sospensione
    // del processo. Questa pausa è già gestita dal ciclo di vita Flutter.
    if (nota.userInfo?[AVAudioSessionInterruptionWasSuspendedKey] as? NSNumber)?.boolValue == true { return }
    let opzioni = (nota.userInfo?[AVAudioSessionInterruptionOptionKey] as? NSNumber)?.uintValue ?? 0
    let riprendi = AVAudioSession.InterruptionOptions(rawValue: opzioni).contains(.shouldResume)
    DispatchQueue.main.async { [weak self] in
      self?.audio?.invokeMethod(evento == .began ? "iniziata" : "terminata", arguments: riprendi)
    }
  }

  @objc private func uscitaAudio(_ nota: Notification) {
    guard let motivo = nota.userInfo?[AVAudioSessionRouteChangeReasonKey] as? NSNumber,
          motivo.uintValue == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue else { return }
    DispatchQueue.main.async { [weak self] in
      self?.audio?.invokeMethod("scollegata", arguments: nil)
    }
  }

  private func stato() -> [String: Any] {
    let info = ProcessInfo.processInfo
    // Nessun dato di carica esce dal dispositivo. Isteresi per evitare
    // continui smontaggi del visore intorno al 15%. −1 = livello ignoto.
    let telefono = UIDevice.current
    let livello = telefono.batteryLevel
    riserva = telefono.batteryState == .unplugged && livello >= 0 &&
      (riserva ? livello < 0.20 : livello <= 0.15)
    // 0 normale, 1 tiepido, 2 caldo, 3 critico
    return ["termico": info.thermalState.rawValue, "risparmio": info.isLowPowerModeEnabled, "riserva": riserva]
  }

  @objc private func cambiato() {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      self.canale?.invokeMethod("cambiato", arguments: self.stato())
    }
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    if call.method == "stato" {
      result(stato())
    } else if call.method == "modello" {
      // codice del modello (es. "iPhone16,2"), per i pareri dei giocatori nel pannello admin
      var u = utsname()
      uname(&u)
      let codice = withUnsafePointer(to: &u.machine) {
        $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
      }
      result(["codice": codice, "ios": UIDevice.current.systemVersion])
    } else if call.method == "fuso" {
      // fuso orario del telefono (es. "America/New_York"): il promemoria del Daily parte nell'ora del giocatore
      result(TimeZone.current.identifier)
    } else if call.method == "tokenPush" {
      // il permesso l'ha già chiesto il gioco: qui solo la registrazione presso Apple
      attesaToken?(nil)
      attesaToken = result
      DispatchQueue.main.async { UIApplication.shared.registerForRemoteNotifications() }
    } else {
      result(FlutterMethodNotImplemented)
    }
  }

  public func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    attesaToken?(token)
    attesaToken = nil
  }

  public func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
    // succede con le build senza il permesso push di Apple (installate a mano): nessun token
    attesaToken?(nil)
    attesaToken = nil
  }
}
