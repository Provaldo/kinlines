import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/contact_exchange/data/drift_my_cards_repository.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';

void main() {
  late AppDatabase db;
  late DriftMyCardsRepository repo;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftMyCardsRepository(db, const Clock());
  });
  tearDown(() => db.close());

  const work = MyCardDraft(
    label: 'Work',
    firstName: 'Ann',
    title: 'Engineer',
    company: 'Acme',
    methods: [
      ContactMethodDraft(
        kind: ContactKind.phone,
        value: '691',
        label: 'mobile',
        isPrimary: true,
      ),
      ContactMethodDraft(kind: ContactKind.linkedin, value: 'ann'),
    ],
  );

  test('AC1 several cards; the first is the default; fields and methods '
      'are kept', () async {
    await repo.create(work);
    await repo.create(work.copyWith(label: 'Personal', company: null));
    final cards = await repo.watchCards().first;
    expect(cards.map((c) => (c.label, c.isDefault)), [
      ('Work', true),
      ('Personal', false),
    ]);
    expect(cards.first.methods, work.methods);
    expect(cards.first.company, 'Acme');
  });

  test(
    'AC1 edit, set default, delete (the next card becomes default)',
    () async {
      final a = await repo.create(work);
      final b = await repo.create(work.copyWith(label: 'Personal'));
      await repo.update(b.id, work.copyWith(label: 'Home'));
      await repo.setDefault(b.id);
      expect((await repo.watchCards().first).first.label, 'Home');

      await repo.delete(b.id);
      final left = await repo.watchCards().first;
      expect(left.single.id, a.id);
      expect(left.single.isDefault, isTrue);
    },
  );
}
