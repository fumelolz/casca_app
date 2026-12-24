import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

const String _databaseName = 'casca';

class StoredValues extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

class SavedProducts extends Table {
  TextColumn get id => text()();
  TextColumn get stockId => text()();
  RealColumn get quantity => real()();
  TextColumn get data => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('PendingSaleRow')
class PendingSales extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get saleKey => text().unique()();
  TextColumn get offlineNumber => text()();
  TextColumn get accountId => text()();
  TextColumn get storeId => text()();
  TextColumn get soldOnUtc => text()();
  IntColumn get totalCents => integer()();
  TextColumn get request => text()();
  TextColumn get problem => text().nullable()();
}

@DriftDatabase(tables: [StoredValues, SavedProducts, PendingSales])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  @override
  int get schemaVersion => 1;

  Future<String?> readValue(String key) async {
    final row = await (select(
      storedValues,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> writeValue(String key, String value) {
    return into(storedValues).insertOnConflictUpdate(
      StoredValuesCompanion.insert(key: key, value: value),
    );
  }

  Future<void> deleteValues(Iterable<String> keys) {
    return (delete(storedValues)..where((t) => t.key.isIn(keys))).go();
  }

  Future<void> discountStock(Map<String, double> sold) async {
    for (final entry in sold.entries) {
      await (update(
        savedProducts,
      )..where((t) => t.stockId.equals(entry.key))).write(
        SavedProductsCompanion.custom(
          quantity: savedProducts.quantity - Variable(entry.value),
        ),
      );
    }
  }
}

// En Windows la carpeta predeterminada es Documentos, a la vista del usuario.
QueryExecutor _open() {
  final localData = !kIsWeb && defaultTargetPlatform == TargetPlatform.windows
      ? Platform.environment['LOCALAPPDATA']
      : null;
  return driftDatabase(
    name: _databaseName,
    native: localData == null
        ? null
        : DriftNativeOptions(
            databaseDirectory: () =>
                Directory('$localData\\Casca').create(recursive: true),
          ),
  );
}

@visibleForTesting
AppDatabase Function()? debugCascaDatabase;

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = debugCascaDatabase?.call() ?? AppDatabase();
  ref.onDispose(database.close);
  return database;
});
