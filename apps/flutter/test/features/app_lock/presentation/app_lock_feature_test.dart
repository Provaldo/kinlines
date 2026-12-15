import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/platform/authenticator.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/app_lock/domain/lock_settings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_app_lock.dart';
import '../../../helpers/fake_notification_service.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-012 acceptance tests on the whole app.
void main() {
  late DateTime now;
  late FakeLockRepository repo;
  late FakeAuthenticator auth;
  late FakePrivacyScreen privacy;

  setUp(() {
    now = DateTime(2026, 11, 25, 12);
    repo = FakeLockRepository();
    auth = FakeAuthenticator();
    privacy = FakePrivacyScreen();
  });

  Future<void> pump(
    WidgetTester tester, {
    String initialLocation = RoutePaths.people,
    FakePeopleRepository? people,
    FakeNotificationService? notifications,
  }) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      people: people,
      notifications: notifications,
      lock: repo,
      authenticator: auth,
      privacy: privacy,
      clock: Clock(() => now),
      initialLocation: initialLocation,
    );
  }

  Finder key(String k) => find.byKey(Key(k));

  Future<void> tapKey(WidgetTester tester, String k) async {
    await tester.tap(key(k));
    await tester.pumpAndSettle();
  }

  Future<void> enterPin(WidgetTester tester, String pin) async {
    for (final d in pin.split('')) {
      await tester.tap(key('pin-$d'));
      await tester.pump();
    }
    await tapKey(tester, 'pin-ok');
  }

  Future<void> leaveAndReturn(WidgetTester tester, Duration away) async {
    final b = tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = now.add(away);
    b
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  group('lock screen', () {
    testWidgets('AC3: lock on: the app opens on the lock screen and builds '
        'nothing behind it', (tester) async {
      repo = FakeLockRepository.locked();
      await pump(tester);
      expect(key('screen-lock'), findsOneWidget);
      expect(find.text('Kinlines is locked'), findsOneWidget);
      expect(key('screen-people'), findsNothing);
      expect(
        find.byKey(const Key('screen-people'), skipOffstage: false),
        findsNothing,
      );
      expect(privacy.hidden, isTrue);
      await expectMeetsA11yGuidelines(tester);
    });

    testWidgets('lock off: no lock screen', (tester) async {
      await pump(tester);
      expect(key('screen-lock'), findsNothing);
      expect(key('screen-people'), findsOneWidget);
    });

    testWidgets('AC6: the right PIN unlocks; a wrong one says how many '
        'tries are left', (tester) async {
      repo = FakeLockRepository.locked();
      await pump(tester);
      await enterPin(tester, '1357');
      expect(
        find.text('Wrong PIN. 4 tries left before a short wait.'),
        findsOneWidget,
      );
      expect(key('screen-lock'), findsOneWidget);

      await enterPin(tester, '2580');
      expect(key('screen-lock'), findsNothing);
      expect(key('screen-people'), findsOneWidget);
    });

    testWidgets('AC6: after 5 wrong PINs the pad waits 30 s', (tester) async {
      repo = FakeLockRepository.locked();
      await pump(tester);
      for (var i = 0; i < 5; i++) {
        await enterPin(tester, '1357');
      }
      expect(find.text('Too many tries. Try again in 0:30.'), findsOneWidget);
      await enterPin(tester, '2580'); // keys disabled: nothing happens
      expect(key('screen-lock'), findsOneWidget);

      now = now.add(const Duration(seconds: 31));
      await tester.pump(const Duration(seconds: 1));
      await enterPin(tester, '2580');
      expect(key('screen-lock'), findsNothing);
    });

    testWidgets('AC4: locks again after 1 minute away, on the same screen', (
      tester,
    ) async {
      repo = FakeLockRepository.locked();
      await pump(tester, initialLocation: RoutePaths.settings);
      await enterPin(tester, '2580');
      expect(key('screen-settings'), findsOneWidget);

      await leaveAndReturn(tester, const Duration(seconds: 30));
      expect(key('screen-lock'), findsNothing);

      await leaveAndReturn(tester, const Duration(minutes: 1));
      expect(key('screen-lock'), findsOneWidget);
      expect(key('screen-settings'), findsNothing); // offstage

      await enterPin(tester, '2580');
      expect(key('screen-settings'), findsOneWidget);
    });

    testWidgets('back while locked does not pop the hidden pages', (
      tester,
    ) async {
      repo = FakeLockRepository.locked(timeout: Duration.zero);
      await pump(tester, initialLocation: RoutePaths.settings);
      await enterPin(tester, '2580');
      await tapKey(tester, 'settings-security');
      await leaveAndReturn(tester, Duration.zero);

      expect(await tester.binding.handlePopRoute(), isFalse);
      await tester.pumpAndSettle();
      await enterPin(tester, '2580');
      expect(key('screen-security'), findsOneWidget);
    });

    testWidgets('AC5: fingerprint or face is asked for right away', (
      tester,
    ) async {
      repo = FakeLockRepository.locked(method: LockMethod.biometric);
      auth.biometrics = true;
      await pump(tester);
      expect(auth.prompts, [true]);
      expect(key('screen-lock'), findsNothing);
    });

    testWidgets('AC5: cancelling leaves the PIN pad and a biometrics button', (
      tester,
    ) async {
      repo = FakeLockRepository.locked(method: LockMethod.biometric);
      auth
        ..biometrics = true
        ..outcome = AuthOutcome.cancelled;
      await pump(tester);
      expect(key('screen-lock'), findsOneWidget);
      expect(key('btn-unlock-biometrics'), findsOneWidget);

      auth.outcome = AuthOutcome.success;
      await tapKey(tester, 'btn-unlock-biometrics');
      expect(key('screen-lock'), findsNothing);
    });

    testWidgets('AC8: Forgot PIN: phone screen lock, then a new PIN', (
      tester,
    ) async {
      repo = FakeLockRepository.locked();
      await pump(tester);
      await tapKey(tester, 'btn-forgot-pin');
      expect(auth.prompts, [false]);
      expect(find.text('Choose a new PIN'), findsOneWidget);
      await enterPin(tester, '1357');
      await enterPin(tester, '1357');
      expect(key('screen-lock'), findsNothing);
      expect(repo.pin, '1357');
    });

    testWidgets('back closes a dialog on the lock screen, not the app', (
      tester,
    ) async {
      repo = FakeLockRepository.locked();
      auth.screenLock = false;
      await pump(tester);
      await tapKey(tester, 'btn-forgot-pin');
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.text("Can't reset the PIN"), findsNothing);
      expect(key('screen-lock'), findsOneWidget);
      expect(await tester.binding.handlePopRoute(), isFalse);
    });

    testWidgets('AC8: no phone screen lock: explains there is no reset', (
      tester,
    ) async {
      repo = FakeLockRepository.locked();
      auth.screenLock = false;
      await pump(tester);
      await tapKey(tester, 'btn-forgot-pin');
      expect(find.text("Can't reset the PIN"), findsOneWidget);
      expect(auth.prompts, isEmpty);
    });

    testWidgets('AC11: a notification that opened the app shows the person '
        'after the unlock', (tester) async {
      repo = FakeLockRepository.locked();
      final people = FakePeopleRepository();
      final ann = people.seed('Ann');
      final notifications = FakeNotificationService(permitted: true)
        ..launch = ann.id;
      await pump(tester, people: people, notifications: notifications);
      expect(key('screen-lock'), findsOneWidget);
      await enterPin(tester, '2580');
      await settleAsync(tester);
      expect(key('screen-person-${ann.id}'), findsOneWidget);
    });

    testWidgets('AC11: a notification tapped while locked shows the person '
        'after the unlock', (tester) async {
      repo = FakeLockRepository.locked(timeout: Duration.zero);
      final people = FakePeopleRepository();
      final ann = people.seed('Ann');
      final notifications = FakeNotificationService(permitted: true);
      await pump(tester, people: people, notifications: notifications);
      await enterPin(tester, '2580');
      await leaveAndReturn(tester, Duration.zero);
      notifications.tap(ann.id);
      await settleAsync(tester);
      expect(key('screen-lock'), findsOneWidget);
      expect(key('screen-person-${ann.id}'), findsNothing);
      await enterPin(tester, '2580');
      await settleAsync(tester);
      expect(key('screen-person-${ann.id}'), findsOneWidget);
    });

    testWidgets('AC12: 200% text fits', (tester) async {
      repo = FakeLockRepository.locked(method: LockMethod.biometric);
      auth
        ..biometrics = true
        ..outcome = AuthOutcome.cancelled;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester);
      expect(tester.takeException(), isNull);
      expect(key('screen-lock'), findsOneWidget);
    });
  });

  group('Settings → Security', () {
    Future<void> openSecurity(WidgetTester tester) async {
      await pump(tester, initialLocation: RoutePaths.settings);
      if (repo.stored.enabled) await enterPin(tester, '2580');
      await tapKey(tester, 'settings-security');
    }

    testWidgets('the (i) on the row explains it and shows the state', (
      tester,
    ) async {
      await pump(tester, initialLocation: RoutePaths.settings);
      expect(find.text('App lock off'), findsNothing, reason: 'titles only');
      await tapKey(tester, 'settings-security-info');
      expect(find.text('Now: App lock off'), findsOneWidget);
      await tapKey(tester, 'settings-security-info-close');
    });

    testWidgets('AC1/AC2: turning it on: PIN twice, PIN only without '
        'biometrics, 1 minute, hidden in recents', (tester) async {
      await openSecurity(tester);
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'switch-app-lock');
      expect(key('screen-set-pin'), findsOneWidget);

      await enterPin(tester, '1234');
      expect(find.text('Choose a harder PIN'), findsOneWidget);
      await enterPin(tester, '2580');
      expect(find.text('Enter the PIN again'), findsOneWidget);
      await enterPin(tester, '2581');
      expect(find.text("The PINs don't match. Try again."), findsOneWidget);
      await enterPin(tester, '2580');
      await enterPin(tester, '2580');

      expect(key('screen-security'), findsOneWidget);
      expect(repo.pin, '2580');
      expect(
        repo.stored,
        const LockSettings(enabled: true, hideInRecents: true),
      );
      expect(privacy.hidden, isTrue);
      // AC2: biometrics not set up on this phone.
      final bio = tester.widget<RadioListTile<LockMethod>>(
        find.descendant(
          of: key('method-biometric'),
          matching: find.byType(RadioListTile<LockMethod>),
        ),
      );
      expect(bio.enabled, isFalse);
      expect(
        find.text("Set up fingerprint or face in your phone's settings first"),
        findsOneWidget,
      );
      await expectMeetsA11yGuidelines(tester);

      await pageBack(tester);
      await tester.pumpAndSettle();
      await tapKey(tester, 'settings-security-info');
      expect(find.text('Now: PIN only · 1 minute'), findsOneWidget);
    });

    testWidgets('AC1: with biometrics the user picks the method', (
      tester,
    ) async {
      auth.biometrics = true;
      await openSecurity(tester);
      await tapKey(tester, 'switch-app-lock');
      await enterPin(tester, '2580');
      await enterPin(tester, '2580');
      await tapKey(tester, 'choose-method-biometric');
      expect(repo.stored.method, LockMethod.biometric);
    });

    testWidgets('AC9: turning it off asks for the PIN first', (tester) async {
      repo = FakeLockRepository.locked();
      await openSecurity(tester);
      await tapKey(tester, 'switch-app-lock');
      expect(key('screen-confirm-identity'), findsOneWidget);

      await tapKey(tester, 'btn-close');
      expect(repo.stored.enabled, isTrue);

      await tapKey(tester, 'switch-app-lock');
      await enterPin(tester, '2580');
      expect(repo.stored.enabled, isFalse);
      expect(repo.pin, isNull);
    });

    testWidgets('AC9: changing the method and the PIN ask first', (
      tester,
    ) async {
      repo = FakeLockRepository.locked();
      auth.biometrics = true;
      await openSecurity(tester);

      await tapKey(tester, 'method-biometric');
      // The method is still PIN, so confirming asks for the PIN.
      expect(key('screen-confirm-identity'), findsOneWidget);
      await enterPin(tester, '2580');
      expect(repo.stored.method, LockMethod.biometric);

      await tapKey(tester, 'security-change-pin');
      // Now biometrics confirm right away.
      expect(auth.prompts.last, isTrue);
      expect(key('screen-set-pin'), findsOneWidget);
      await enterPin(tester, '1357');
      await enterPin(tester, '1357');
      expect(repo.pin, '1357');
    });

    testWidgets('Lock after: picks 5 minutes', (tester) async {
      repo = FakeLockRepository.locked();
      await openSecurity(tester);
      await tapKey(tester, 'security-lock-after');
      await tapKey(tester, 'timeout-300');
      expect(repo.stored.timeout, const Duration(minutes: 5));
      expect(find.text('5 minutes'), findsOneWidget);
    });

    testWidgets('AC7: biometrics gone: explains the PIN is used', (
      tester,
    ) async {
      repo = FakeLockRepository.locked(method: LockMethod.biometric);
      await openSecurity(tester);
      expect(key('security-biometric-fallback'), findsOneWidget);
    });

    testWidgets('hide in recents works without the lock', (tester) async {
      await openSecurity(tester);
      await tapKey(tester, 'switch-hide-recents');
      expect(privacy.hidden, isTrue);
      expect(repo.stored.hideInRecents, isTrue);
      expect(repo.stored.enabled, isFalse);
    });
  });
}
