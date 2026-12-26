import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/app_dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppDependencies deps = await AppDependencies.bootstrap();
  runApp(
    WhatToEatApp(
      controller: deps.controller,
      entitlementController: deps.entitlementController,
    ),
  );
}
