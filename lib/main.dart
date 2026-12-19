import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/ui/app_error_widget.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Keep release builds readable when a subtree fails; debug keeps the red
  // diagnostic screen.
  if (kReleaseMode) {
    ErrorWidget.builder = (_) => const AppErrorWidget();
  }
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF070A0F),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const ProviderScope(child: CodeBroApp()));
}
