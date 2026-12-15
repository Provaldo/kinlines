import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/circles/data/drift_circles_repository.dart';
import 'package:kinlines/features/contact_methods/data/drift_contact_methods_repository.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:kinlines/features/people/domain/person.dart';

void main() {
  late AppDatabase db;
  late DriftContactMethodsRepository repo;
  late String ann;
  late String bob;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftContactMethodsRepository(db, const Clock());
    final circle = (await DriftCirclesRepository(
      db,
      const Clock(),
    ).watchCircles().first).first.circle.id;
    final people = DriftPeopleRepository(db, const Clock());
    ann = (await people.create(PersonDraft(firstName: 'Ann', circleId: circle)))
        .id;
    bob = (await people.create(PersonDraft(firstName: 'Bob', circleId: circle)))
        .id;
  });
  tearDown(() => db.close());

  const phone = ContactMethodDraft(
    kind: ContactKind.phone,
    value: '691 234 5678',
    label: 'mobile',
    isPrimary: true,
  );
  const work = ContactMethodDraft(
    kind: ContactKind.phone,
    value: '210 000',
    label: 'work',
  );
  const email = ContactMethodDraft(
    kind: ContactKind.email,
    value: 'ann@example.com',
    isPrimary: true,
  );
  const insta = ContactMethodDraft(kind: ContactKind.instagram, value: 'ann');

  test('AC1 saves methods per person, phones / emails / apps, primary '
      'first', () async {
    await repo.saveAll(ann, [insta, email, work, phone]);
    await repo.saveAll(bob, [email.copyWith(value: 'bob@example.com')]);

    final methods = await repo.watchMethods(ann).first;
    expect(methods.map((m) => m.value), [
      '691 234 5678',
      '210 000',
      'ann@example.com',
      'ann',
    ]);
    expect(methods.first.label, 'mobile');
    expect(methods.first.isPrimary, isTrue);
    expect(await repo.watchMethods(bob).first, hasLength(1));
  });

  test('AC1 saveAll edits by id, adds new ones and removes the rest '
      '(soft delete)', () async {
    await repo.saveAll(ann, [phone, work, email]);
    final saved = await repo.watchMethods(ann).first;
    final keptPhone = ContactMethodDraft.fromMethod(saved[0]);

    await repo.saveAll(ann, [keptPhone.copyWith(value: '699 999'), insta]);

    final methods = await repo.watchMethods(ann).first;
    expect(methods.map((m) => m.value), ['699 999', 'ann']);
    expect(methods.first.id, saved[0].id);
    final all = await db.select(db.contactMethods).get();
    expect(all.where((r) => r.deletedAt != null), hasLength(2));
  });

  test('a method of another person is never touched', () async {
    await repo.saveAll(bob, [phone]);
    final bobPhone = (await repo.watchMethods(bob).first).single;
    await repo.saveAll(ann, [ContactMethodDraft.fromMethod(bobPhone)]);
    expect((await repo.watchMethods(bob).first).single.value, phone.value);
  });

  test(
    'BR-CARD-03 livingMethods leaves out deleted people and methods',
    () async {
      await repo.saveAll(ann, [phone, work]);
      await repo.saveAll(bob, [email]);
      await repo.saveAll(ann, [phone]); // work removed
      await DriftPeopleRepository(db, const Clock()).delete(bob);
      final living = await repo.livingMethods();
      expect(living.map((m) => m.value), [phone.value]);
    },
  );
}
