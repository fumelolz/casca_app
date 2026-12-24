import 'package:casca_app/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;

  setUp(() => database = debugCascaDatabase!());
  tearDown(() => database.close());

  test('guarda, reemplaza y borra valores', () async {
    await database.writeValue('a', '1');
    await database.writeValue('a', '2');
    expect(await database.readValue('a'), '2');

    await database.deleteValues(['a']);
    expect(await database.readValue('a'), isNull);
  });

  test('descuenta lo vendido en todas las presentaciones', () async {
    for (final id in ['pieza', 'caja']) {
      await database
          .into(database.savedProducts)
          .insert(
            SavedProductsCompanion.insert(
              id: id,
              stockId: 'v1',
              quantity: 8,
              data: '{}',
            ),
          );
    }

    await database.discountStock({'v1': 3});

    final rows = await database.select(database.savedProducts).get();
    expect(rows.map((row) => row.quantity), [5, 5]);
  });
}
