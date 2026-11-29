import 'dart:async';

import 'package:casca_app/shared/ui/casca_remote_image.dart';
import 'package:material_ui/material_ui.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugCascaImageProvider = NetworkImage.new;
  await testMain();
}
