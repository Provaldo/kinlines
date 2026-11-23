import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/dates/presentation/dates_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('today rolls over at local midnight (open screens stay current)', () {
    fakeAsync((async) {
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(
            async.getClock(DateTime(2027, 3, 1, 23, 59)),
          ),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(todayProvider, (_, _) {});
      addTearDown(sub.close);

      expect(container.read(todayProvider), DateTime.utc(2027, 3));
      async.elapse(const Duration(minutes: 2));
      expect(container.read(todayProvider), DateTime.utc(2027, 3, 2));
    });
  });
}
