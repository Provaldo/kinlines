import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/backup/domain/backup_rules.dart';

void main() {
  test('file name has the local day', () {
    expect(
      backupFileName(DateTime(2026, 3, 5)),
      'kinlines-backup-2026-03-05.kinlinesbackup',
    );
  });

  group('BR-BACKUP-01 password', () {
    test('at least 8 characters, entered twice', () {
      expect(checkBackupPassword('short', 'short'), PasswordProblem.tooShort);
      expect(
        checkBackupPassword('long enough', 'long enough!'),
        PasswordProblem.mismatch,
      );
      expect(checkBackupPassword('long enough', 'long enough'), isNull);
      expect(checkBackupPassword('κωδικός1', 'κωδικός1'), isNull);
    });
  });

  group('BR-BACKUP-04 confirmation word', () {
    test('ignores case, accents and spaces', () {
      expect(confirmationMatches('replace', 'REPLACE'), isTrue);
      expect(confirmationMatches('  Replace ', 'REPLACE'), isTrue);
      expect(confirmationMatches('αντικατάσταση', 'ΑΝΤΙΚΑΤΑΣΤΑΣΗ'), isTrue);
      expect(confirmationMatches('διαγραφη', 'ΔΙΑΓΡΑΦΗ'), isTrue);
    });

    test('anything else does not match', () {
      expect(confirmationMatches('', 'REPLACE'), isFalse);
      expect(confirmationMatches('REPLAC', 'REPLACE'), isFalse);
      expect(confirmationMatches('DELETE', 'REPLACE'), isFalse);
    });
  });

  test('BR-BACKUP-05 security and device settings are device-only', () {
    expect(
      deviceOnlySettingKeys,
      containsAll([
        'app_lock_enabled',
        'hide_in_recents',
        'install_id',
        'last_backup_at',
      ]),
    );
    expect(deviceOnlySettingKeys, isNot(contains('reminder_time')));
    expect(deviceOnlySettingKeys, isNot(contains('phone_region')));
  });
}
