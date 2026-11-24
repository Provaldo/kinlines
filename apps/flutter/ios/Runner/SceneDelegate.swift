import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  // F-015 / ADR-0019: a .vcf opened with Circles (cold start or while running).
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    for context in connectionOptions.urlContexts {
      IncomingCards.shared.open(context.url)
    }
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    super.scene(scene, openURLContexts: URLContexts)
    for context in URLContexts {
      IncomingCards.shared.open(context.url)
    }
  }
}

/// The `app.circles/incoming` channel (iOS side). Only the file's text goes to
/// Dart; nothing is logged or sent anywhere.
final class IncomingCards {
  static let shared = IncomingCards()

  private var channel: FlutterMethodChannel?
  private var pending: String?
  private var dartReady = false

  /// A contact file is small; cap what we read.
  private let maxBytes = 1_000_000

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "app.circles/incoming", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      if call.method == "initial" {
        self.dartReady = true
        result(self.pending)
        self.pending = nil
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
  }

  func open(_ url: URL) {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    guard let data = try? Data(contentsOf: url), data.count <= maxBytes,
      let text = String(data: data, encoding: .utf8)
    else { return }
    if dartReady, let channel {
      channel.invokeMethod("received", arguments: text)
    } else {
      pending = text
    }
  }
}
