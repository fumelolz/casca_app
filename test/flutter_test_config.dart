import 'dart:async';

import 'package:casca_app/core/database/app_database.dart';
import 'package:casca_app/shared/ui/casca_remote_image.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugCascaImageProvider = NetworkImage.new;
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  debugCascaDatabase = () => AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  await testMain();
}
