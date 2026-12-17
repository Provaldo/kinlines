import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/settings/domain/privacy_policy.dart';

void main() {
  test('the policy page in the app language; English otherwise', () {
    expect(
      privacyPolicyUri('en').toString(),
      'https://provaldo.github.io/kinlines/privacy/',
    );
    expect(
      privacyPolicyUri('el').toString(),
      'https://provaldo.github.io/kinlines/el/privacy/',
    );
    expect(privacyPolicyUri('de'), privacyPolicyUri('en'));
  });
}
