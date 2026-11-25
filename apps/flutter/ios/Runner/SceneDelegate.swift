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

/// F-012 / ADR-0020: covers the window with a plain view when the app is about
/// to leave the foreground, so the app switcher's snapshot shows no content.
/// Turned on from Dart over `app.circles/device` (`setHideInRecents`).
final class PrivacyCover {
  static let shared = PrivacyCover()

  private var enabled = false
  private var cover: UIView?

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "app.circles/device", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      switch call.method {
      case "setHideInRecents":
        self.enabled = (call.arguments as? Bool) ?? false
        if !self.enabled { self.hide() }
        result(nil)
      default:
        // simCountry is Android only (ADR-0018): Dart falls back to the locale.
        result(FlutterMethodNotImplemented)
      }
    }
    let center = NotificationCenter.default
    center.addObserver(
      forName: UIScene.willDeactivateNotification, object: nil, queue: .main
    ) { [weak self] note in
      self?.show(in: note.object as? UIWindowScene)
    }
    center.addObserver(
      forName: UIScene.didActivateNotification, object: nil, queue: .main
    ) { [weak self] _ in
      self?.hide()
    }
  }

  private func show(in scene: UIWindowScene?) {
    guard enabled, cover == nil,
      let window = scene?.windows.first(where: { $0.isKeyWindow }) ?? scene?.windows.first
    else { return }
    let view = UIView(frame: window.bounds)
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.backgroundColor = .systemBackground
    let icon = UIImageView(image: UIImage(systemName: "lock.fill"))
    icon.tintColor = .secondaryLabel
    icon.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(icon)
    NSLayoutConstraint.activate([
      icon.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      icon.centerYAnchor.constraint(equalTo: view.centerYAnchor),
      icon.widthAnchor.constraint(equalToConstant: 48),
      icon.heightAnchor.constraint(equalToConstant: 48),
    ])
    window.addSubview(view)
    cover = view
  }

  private func hide() {
    cover?.removeFromSuperview()
    cover = nil
  }
}
