import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/widgets/wb_error_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      child: WbErrorState(
        message: details.exceptionAsString(),
      ),
    );
  };

  runApp(
    const ProviderScope(
      child: WhatsMyBudgetApp(),
    ),
  );
}
