import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/quick_actions/domain/quick_action.dart';
import 'package:kinlines/features/quick_actions/domain/quick_action_links.dart';
import 'package:kinlines/features/quick_actions/domain/quick_action_rules.dart';

ContactMethod _m(
  ContactKind kind,
  String value, {
  String? label,
  bool primary = false,
}) => ContactMethod(
  id: '$kind-$value',
  personId: 'p',
  kind: kind,
  value: value,
  label: label,
  isPrimary: primary,
);

void main() {
  final everything = QuickActionKind.values.toSet();

  group('QuickActionLinks (ADR-0017)', () {
    const links = QuickActionLinks();

    test('call, SMS and email', () {
      expect(
        links.open(QuickActionKind.call, '+306912345678').toString(),
        'tel:+306912345678',
      );
      expect(
        links.open(QuickActionKind.sms, '+306912345678').toString(),
        'sms:+306912345678',
      );
      expect(
        links.open(QuickActionKind.email, 'ann@example.com').toString(),
        'mailto:ann@example.com',
      );
    });

    test('number apps use international numbers', () {
      expect(
        links.open(QuickActionKind.whatsapp, '+306912345678').toString(),
        'https://wa.me/306912345678',
      );
      expect(
        links.open(QuickActionKind.viber, '+306912345678').toString(),
        'viber://chat?number=%2B306912345678',
      );
      expect(
        links.open(QuickActionKind.signal, '+306912345678').toString(),
        'https://signal.me/#p/+306912345678',
      );
      expect(
        links.open(QuickActionKind.telegram, '+306912345678').toString(),
        'tg://resolve?phone=306912345678',
      );
    });

    test(
      'handles: Telegram username, Instagram, Messenger, Facebook, LinkedIn',
      () {
        expect(
          links.open(QuickActionKind.telegram, 'ann_k').toString(),
          'tg://resolve?domain=ann_k',
        );
        expect(
          links.open(QuickActionKind.instagram, '@ann.k').toString(),
          'https://ig.me/m/ann.k',
        );
        expect(
          links.open(QuickActionKind.messenger, 'ann.k').toString(),
          'https://m.me/ann.k',
        );
        expect(
          links.open(QuickActionKind.facebook, 'ann.k').toString(),
          'https://www.facebook.com/ann.k',
        );
        expect(
          links.open(QuickActionKind.linkedin, 'ann-k').toString(),
          'https://www.linkedin.com/in/ann-k',
        );
      },
    );

    test('a pasted profile link is opened as is', () {
      expect(
        links
            .open(
              QuickActionKind.linkedin,
              'https://www.linkedin.com/in/ann-k/',
            )
            .toString(),
        'https://www.linkedin.com/in/ann-k/',
      );
      expect(
        links.open(QuickActionKind.instagram, 'instagram.com/ann.k').toString(),
        'https://instagram.com/ann.k',
      );
    });

    test('detection uses the app own scheme', () {
      expect(links.detect(QuickActionKind.whatsapp).scheme, 'whatsapp');
      expect(links.detect(QuickActionKind.signal).scheme, 'sgnl');
      expect(links.detect(QuickActionKind.messenger).scheme, 'fb-messenger');
      expect(links.detect(QuickActionKind.call).scheme, 'tel');
    });
  });

  group('BR-QA-02 medium of each action', () {
    test('call → call; SMS and chat → message; social → social; email', () {
      expect(QuickActionKind.call.medium, Medium.call);
      for (final k in [
        QuickActionKind.sms,
        QuickActionKind.whatsapp,
        QuickActionKind.viber,
        QuickActionKind.signal,
        QuickActionKind.telegram,
        QuickActionKind.messenger,
      ]) {
        expect(k.medium, Medium.message, reason: '$k');
      }
      for (final k in [
        QuickActionKind.instagram,
        QuickActionKind.facebook,
        QuickActionKind.linkedin,
      ]) {
        expect(k.medium, Medium.socialMedia, reason: '$k');
      }
      expect(QuickActionKind.email.medium, Medium.email);
    });
  });

  group('BR-QA-01 availableActions', () {
    final mobile = _m(
      ContactKind.phone,
      '69 1234 5678',
      label: 'mobile',
      primary: true,
    );
    final home = _m(ContactKind.phone, '210 000 0000', label: 'home');
    final email = _m(ContactKind.email, 'ann@example.com', primary: true);
    final wa = _m(ContactKind.whatsapp, '');
    final insta = _m(ContactKind.instagram, 'ann.k');
    final tg = _m(ContactKind.telegram, 'ann_k');

    List<QuickActionKind> kinds(List<QuickAction> a) => [
      for (final x in a) x.kind,
    ];

    test('AC1 a mobile and WhatsApp → Call, SMS, WhatsApp (to the mobile)', () {
      final actions = availableActions(
        methods: [mobile, wa],
        installed: everything,
        region: 'GR',
      );
      expect(kinds(actions), [
        QuickActionKind.call,
        QuickActionKind.sms,
        QuickActionKind.whatsapp,
      ]);
      expect(actions.last.target, '+306912345678');
      expect(actions.first.target, '+306912345678');
    });

    test('AC1 an app that is not installed is not shown', () {
      final actions = availableActions(
        methods: [mobile, wa],
        installed: everything.difference({QuickActionKind.whatsapp}),
        region: 'GR',
      );
      expect(kinds(actions), [QuickActionKind.call, QuickActionKind.sms]);
    });

    test('nothing to call without a number; no email action without one', () {
      expect(
        availableActions(
          methods: [insta],
          installed: everything,
          region: 'GR',
        ).map((a) => a.kind),
        [QuickActionKind.instagram],
      );
    });

    test('call / SMS use the primary number (any label); an unnormalizable '
        'number is dialled as entered but not used for chat apps', () {
      final actions = availableActions(
        methods: [home, mobile.copyWith(isPrimary: false), wa],
        installed: everything,
        region: null,
      );
      expect(actions.first.target, '210 000 0000');
      expect(kinds(actions), [QuickActionKind.call, QuickActionKind.sms]);
    });

    test('order: preferred ways first, then call, SMS, email, apps A–Z', () {
      final actions = availableActions(
        methods: [mobile, email, wa, insta, tg],
        installed: everything,
        region: 'GR',
        preferred: const [Medium.socialMedia, Medium.email],
      );
      expect(kinds(actions), [
        QuickActionKind.email,
        QuickActionKind.instagram,
        QuickActionKind.call,
        QuickActionKind.sms,
        QuickActionKind.telegram,
        QuickActionKind.whatsapp,
      ]);
      expect(actions.where((a) => a.preferred).map((a) => a.kind), [
        QuickActionKind.email,
        QuickActionKind.instagram,
      ]);
    });

    test('one action per kind (the first method of that kind)', () {
      final actions = availableActions(
        methods: [email, _m(ContactKind.email, 'work@example.com')],
        installed: everything,
        region: 'GR',
      );
      expect(actions.single.target, 'ann@example.com');
    });

    test('"Other" methods have no action', () {
      expect(
        availableActions(
          methods: [_m(ContactKind.other, 'blog.example.com', label: 'Blog')],
          installed: everything,
          region: 'GR',
        ),
        isEmpty,
      );
    });
  });
}
