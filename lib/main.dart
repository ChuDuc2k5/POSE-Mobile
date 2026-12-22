import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/dependencies.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final AppDependencies dependencies = AppDependencies.create();
  unawaited(dependencies.sessions.restore());
  runApp(TeravaApp(dependencies: dependencies));
}
