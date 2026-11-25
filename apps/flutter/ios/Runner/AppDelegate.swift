import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Reminders (F-007): lets flutter_local_notifications show and route taps.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // F-015: .vcf files opened with Circles (see SceneDelegate.swift).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CirclesIncomingCards") {
      IncomingCards.shared.attach(messenger: registrar.messenger())
    }
    // F-012 / ADR-0020: "Hide content in recent apps" (see SceneDelegate.swift).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CirclesDevice") {
      PrivacyCover.shared.attach(messenger: registrar.messenger())
    }
    // F-013 / ADR-0021: saving and opening backup files (see SceneDelegate.swift).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CirclesBackupFiles") {
      BackupFiles.shared.attach(messenger: registrar.messenger())
    }
  }
}
