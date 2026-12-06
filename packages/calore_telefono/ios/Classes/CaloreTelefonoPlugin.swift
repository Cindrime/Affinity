import Flutter
import UIKit

/// Dice al gioco se l'iPhone è in Risparmio energetico o si sta scaldando,
/// così Allusive passa da solo alla grafica Eco finché non torna fresco.
public class CaloreTelefonoPlugin: NSObject, FlutterPlugin {
  private var canale: FlutterMethodChannel?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let canale = FlutterMethodChannel(name: "allusive/calore", binaryMessenger: registrar.messenger())
    let istanza = CaloreTelefonoPlugin()
    istanza.canale = canale
    registrar.addMethodCallDelegate(istanza, channel: canale)
    NotificationCenter.default.addObserver(istanza, selector: #selector(cambiato),
      name: ProcessInfo.thermalStateDidChangeNotification, object: nil)
    NotificationCenter.default.addObserver(istanza, selector: #selector(cambiato),
      name: Notification.Name.NSProcessInfoPowerStateDidChange, object: nil)
  }

  private func stato() -> [String: Any] {
    let info = ProcessInfo.processInfo
    // 0 normale, 1 tiepido, 2 caldo, 3 critico
    return ["termico": info.thermalState.rawValue, "risparmio": info.isLowPowerModeEnabled]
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
    } else {
      result(FlutterMethodNotImplemented)
    }
  }
}
