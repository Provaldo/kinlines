/// The phone's address book, read-only (ADR-0016). Plain data, no plugin
/// types, so features and tests don't depend on `flutter_contacts`.
library;

/// Whether Circles may read contacts.
enum ContactsAccess {
  granted,

  /// Never asked (or "ask every time"): the OS dialog can be shown.
  notAsked,

  /// Refused; the OS may still show the dialog once more (Android).
  denied,

  /// Only the system settings can change it.
  blocked,
}

/// Messaging apps that attach entries to a phone contact (Android).
enum PhoneApp { whatsapp, viber, signal, telegram }

/// Phone / email labels, reduced to what Circles stores.
enum PhoneLabel { mobile, home, work, other }

/// A row of the import list: enough to show and search it.
class PhoneContactSummary {
  const new({required this.id, required this.displayName, this.firstNumber});

  final String id;
  final String displayName;
  final String? firstNumber;
}

class PhoneNumber {
  const new(this.number, {this.label, this.isPrimary = false});

  /// As stored in the phone.
  final String number;
  final PhoneLabel? label;
  final bool isPrimary;
}

class PhoneEmail {
  const new(this.address, {this.label, this.isPrimary = false});

  final String address;
  final PhoneLabel? label;
  final bool isPrimary;
}

/// One phone contact with what F-010 copies (BR-CONTACT-01).
class PhoneContact {
  const new({
    required this.id,
    required this.displayName,
    this.firstName,
    this.lastName,
    this.nickname,
    this.numbers = const [],
    this.emails = const [],
    this.apps = const {},
    this.birthday,
  });

  final String id;
  final String displayName;
  final String? firstName;
  final String? lastName;
  final String? nickname;
  final List<PhoneNumber> numbers;
  final List<PhoneEmail> emails;

  /// Messaging apps linked to the contact → the number each uses, or null
  /// when it can't be read (ADR-0016 spike).
  final Map<PhoneApp, String?> apps;

  /// `(month, day, year?)`.
  final ({int month, int day, int? year})? birthday;
}

abstract interface class ContactsSource {
  Future<ContactsAccess> access();

  /// Shows the OS permission dialog (when the OS still allows it).
  Future<ContactsAccess> requestAccess();

  /// Opens Circles' page in the system settings.
  Future<void> openSettings();

  /// Every contact with a name, A–Z. Requires [ContactsAccess.granted].
  Future<List<PhoneContactSummary>> list();

  /// One contact in full, or null if it no longer exists or access is gone.
  Future<PhoneContact?> get(String id);
}
