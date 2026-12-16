import Flutter
import UIKit
import UniformTypeIdentifiers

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

/// The `app.kinlines/incoming` channel (iOS side). Only the file's text goes to
/// Dart; nothing is logged or sent anywhere.
final class IncomingCards {
  static let shared = IncomingCards()

  private var channel: FlutterMethodChannel?
  private var pending: String?
  private var dartReady = false

  /// A contact file is small; cap what we read.
  private let maxBytes = 1_000_000

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "app.kinlines/incoming", binaryMessenger: messenger)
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
/// Turned on from Dart over `app.kinlines/device` (`setHideInRecents`).
final class PrivacyCover {
  static let shared = PrivacyCover()

  private var enabled = false
  private var cover: UIView?

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "app.kinlines/device", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      switch call.method {
      case "appVersion":
        // F-017: the installed version, e.g. "0.1.0 (1)".
        let info = Bundle.main.infoDictionary
        let name = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        result("\(name) (\(build))")
      case "osVersion":
        // F-025: the OS for crash reports, e.g. "iOS 18.2". No model, no build id.
        result("iOS \(UIDevice.current.systemVersion)")
      case "setHideInRecents":
        self.enabled = (call.arguments as? Bool) ?? false
        if !self.enabled { self.hide() }
        result(nil)
      case "installKeyPublic", "installKeySign", "installKeyDelete":
        // ADR-0024: the install key for signing usage reports.
        InstallKey.handle(call, result: result)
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

/// F-013 / ADR-0021: the `app.kinlines/files` channel (iOS side). The system
/// document picker saves a backup where the user chooses (Files, iCloud
/// Drive) or opens one; only that file is copied, nothing is sent anywhere.
final class BackupFiles: NSObject, UIDocumentPickerDelegate {
  static let shared = BackupFiles()

  private var pendingResult: FlutterResult?
  private var pickDir: URL?
  private var saving = false

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "app.kinlines/files", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      let args = call.arguments as? [String: Any]
      switch call.method {
      case "saveAs":
        guard let path = args?["path"] as? String, self.pendingResult == nil else {
          return result(FlutterError(code: "bad_args", message: nil, details: nil))
        }
        self.saving = true
        self.present(UIDocumentPickerViewController(
          forExporting: [URL(fileURLWithPath: path)], asCopy: true), result: result)
      case "pick":
        guard let dir = args?["dir"] as? String, self.pendingResult == nil else {
          return result(FlutterError(code: "bad_args", message: nil, details: nil))
        }
        self.saving = false
        self.pickDir = URL(fileURLWithPath: dir, isDirectory: true)
        self.present(UIDocumentPickerViewController(
          forOpeningContentTypes: [UTType.data], asCopy: true), result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func present(_ picker: UIDocumentPickerViewController, result: @escaping FlutterResult) {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }
    guard let root = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
      return result(FlutterError(code: "no_window", message: nil, details: nil))
    }
    pendingResult = result
    picker.delegate = self
    var top = root
    while let presented = top.presentedViewController { top = presented }
    top.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let result = pendingResult else { return }
    pendingResult = nil
    if saving {
      result(true)
      return
    }
    guard let url = urls.first, let dir = pickDir else { return result(nil) }
    do {
      try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
      let copy = dir.appendingPathComponent("picked-\(Int(Date().timeIntervalSince1970)).circlesbackup")
      try? FileManager.default.removeItem(at: copy)
      try FileManager.default.copyItem(at: url, to: copy)
      result(copy.path)
    } catch {
      result(FlutterError(code: "open_failed", message: nil, details: nil))
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    guard let result = pendingResult else { return }
    pendingResult = nil
    result(saving ? false : nil)
  }
}

/// ADR-0024: this install's ECDSA P-256 key for signing usage reports, made in the Secure
/// Enclave (a software keychain key on the simulator, which has none). The private key never
/// leaves the phone, is never backed up (ThisDeviceOnly) and is deleted with "Delete all data".
/// Only the public key (SPKI DER, base64) and signatures (DER, base64) reach Dart.
enum InstallKey {
  private static let tag = Data("app.kinlines.usage.install-key".utf8)
  private static let queue = DispatchQueue(label: "app.kinlines.install-key")
  /// SubjectPublicKeyInfo header for an uncompressed P-256 point (id-ecPublicKey, prime256v1).
  private static let spkiHeader: [UInt8] = [
    0x30, 0x59, 0x30, 0x13, 0x06, 0x07, 0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x02, 0x01, 0x06, 0x08,
    0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x03, 0x01, 0x07, 0x03, 0x42, 0x00,
  ]

  static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    queue.async {
      let value: Result<Any?, Error>
      switch call.method {
      case "installKeyPublic":
        value = Result { try publicKey() }
      case "installKeySign":
        guard let data = (call.arguments as? FlutterStandardTypedData)?.data else {
          DispatchQueue.main.async { result(FlutterError(code: "bad_args", message: nil, details: nil)) }
          return
        }
        value = Result { try sign(data) }
      default:
        value = Result { delete(); return nil }
      }
      DispatchQueue.main.async {
        switch value {
        case .success(let v): result(v)
        // The error's type only: no data, no key material.
        case .failure(let e): result(FlutterError(code: "install_key", message: String(describing: type(of: e)), details: nil))
        }
      }
    }
  }

  private struct KeyError: Error {}

  private static func existing() -> SecKey? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassKey,
      kSecAttrApplicationTag as String: tag,
      kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
      kSecReturnRef as String: true,
    ]
    var item: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let item else { return nil }
    return (item as! SecKey)
  }

  private static func create(secureEnclave: Bool) -> SecKey? {
    var flags: SecAccessControlCreateFlags = []
    if secureEnclave { flags.insert(.privateKeyUsage) }
    guard let access = SecAccessControlCreateWithFlags(
      nil, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly, flags, nil
    ) else { return nil }
    var attributes: [String: Any] = [
      kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
      kSecAttrKeySizeInBits as String: 256,
      kSecPrivateKeyAttrs as String: [
        kSecAttrIsPermanent as String: true,
        kSecAttrApplicationTag as String: tag,
        kSecAttrAccessControl as String: access,
      ] as [String: Any],
    ]
    if secureEnclave { attributes[kSecAttrTokenID as String] = kSecAttrTokenIDSecureEnclave }
    return SecKeyCreateRandomKey(attributes as CFDictionary, nil)
  }

  private static func privateKey() throws -> SecKey {
    if let key = existing() { return key }
    guard let key = create(secureEnclave: true) ?? create(secureEnclave: false) else { throw KeyError() }
    return key
  }

  private static func publicKey() throws -> String {
    guard let pub = SecKeyCopyPublicKey(try privateKey()),
          let raw = SecKeyCopyExternalRepresentation(pub, nil) as Data? else { throw KeyError() }
    return (Data(spkiHeader) + raw).base64EncodedString()
  }

  private static func sign(_ data: Data) throws -> String {
    guard let signature = SecKeyCreateSignature(
      try privateKey(), .ecdsaSignatureMessageX962SHA256, data as CFData, nil
    ) as Data? else { throw KeyError() }
    return signature.base64EncodedString()
  }

  private static func delete() {
    let query: [String: Any] = [kSecClass as String: kSecClassKey, kSecAttrApplicationTag as String: tag]
    SecItemDelete(query as CFDictionary)
  }
}
