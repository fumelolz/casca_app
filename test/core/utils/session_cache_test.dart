import 'package:casca_app/core/utils/refreshable_notifier.dart';
import 'package:casca_app/core/utils/session_cache.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

int _requests = 0;
bool _offline = false;

final _counterProvider = refreshableProvider<int>((read) async {
  if (_offline) throw Exception('sin red');
  return ++_requests;
}, keptBetweenVisits: true);

void main() {
  late ProviderContainer container;

  setUp(() {
    _requests = 0;
    _offline = false;
    container = ProviderContainer.test();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> visitAndLeave() async {
    final visit = container.listen(_counterProvider, (_, _) {});
    await container.read(_counterProvider.future);
    visit.close();
    await settle();
  }

  test('al volver muestra lo anterior y lo actualiza', () async {
    await visitAndLeave();

    final visit = container.listen(_counterProvider, (_, _) {});
    expect(visit.read().value, 1);

    await settle();
    expect(visit.read().value, 2);
  });

  test('si falla al volver conserva lo anterior', () async {
    await visitAndLeave();
    _offline = true;

    final visit = container.listen(_counterProvider, (_, _) {});
    await settle();

    expect(visit.read().value, 1);
    expect(visit.read().hasError, isFalse);
  });

  test('al cambiar de sesión descarta lo guardado', () async {
    await visitAndLeave();

    container.read(sessionCacheProvider).clear();
    await settle();

    final visit = container.listen(_counterProvider, (_, _) {});
    expect(visit.read().value, isNull);
  });
}
