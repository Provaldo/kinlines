import 'package:kinlines/core/platform/contacts_source.dart';

/// In-memory phone address book for widget tests (no plugin).
class FakeContactsSource implements ContactsSource {
  new({
    this.current = ContactsAccess.granted,
    this.onRequest = ContactsAccess.granted,
    List<PhoneContact> contacts = const [],
  }) {
    for (final c in contacts) {
      this.contacts[c.id] = c;
    }
  }

  ContactsAccess current;

  /// What the OS dialog answers.
  ContactsAccess onRequest;
  final contacts = <String, PhoneContact>{};
  int requests = 0;
  int settingsOpened = 0;
  int listCalls = 0;

  @override
  Future<ContactsAccess> access() async => current;

  @override
  Future<ContactsAccess> requestAccess() async {
    requests++;
    return current = onRequest;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<List<PhoneContactSummary>> list() async {
    listCalls++;
    if (current != ContactsAccess.granted) return const [];
    return [
      for (final c in contacts.values)
        PhoneContactSummary(
          id: c.id,
          displayName: c.displayName,
          firstNumber: c.numbers.firstOrNull?.number,
        ),
    ]..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  @override
  Future<PhoneContact?> get(String id) async =>
      current == ContactsAccess.granted ? contacts[id] : null;
}
