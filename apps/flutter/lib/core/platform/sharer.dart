/// The phone's share sheet (ADR-0019). Plain interface so features and tests
/// don't depend on `share_plus`.
abstract interface class Sharer {
  /// Shares a contact card as a `.vcf` file named [fileName] together with
  /// [text] (for apps that only take text, e.g. SMS).
  Future<void> shareCard({
    required String vcard,
    required String fileName,
    required String text,
  });

  /// Shares plain [text] (F-017: the usage summary).
  Future<void> shareText(String text);
}
