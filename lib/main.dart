// ============================================================
// نمکی پلاس — بازار آنلاین بازیافت
// Main entry point
// ============================================================
import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'services/error_reporter.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';

void main() {
  // Initialize the binding and run the app in the same zone. Otherwise Flutter
  // reports a "Zone mismatch" debug error on every start.
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await ErrorReporter.instance.init();

      // Capture framework build/layout errors in the debug log.
      FlutterError.onError = (details) {
        ErrorReporter.instance.reportError(
          details.exception,
          stackTrace: details.stack,
          context:
              'FlutterError${details.context != null ? ': ${details.context}' : ''}',
          details: {
            if (details.library != null) 'library': details.library,
            if (details.context != null) 'context': details.context.toString(),
          },
        );
        FlutterError.presentError(details);
      };

      // Capture errors that escape the Flutter framework (e.g. async callbacks).
      PlatformDispatcher.instance.onError = (error, stack) {
        ErrorReporter.instance.reportError(
          error,
          stackTrace: stack,
          context: 'Uncaught platform error',
        );
        return true;
      };

      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      );

      runApp(const NamakiApp());
    },
    (error, stack) {
      ErrorReporter.instance.reportError(
        error,
        stackTrace: stack,
        context: 'Uncaught zone error',
      );
    },
  );
}

class NamakiApp extends StatelessWidget {
  const NamakiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..bootstrap(),
      builder: (context, child) => MaterialApp(
        title: 'نمکی پلاس',
        scaffoldMessengerKey: appScaffoldMessengerKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('fa', 'IR'),
        supportedLocales: const [Locale('fa', 'IR'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox(),
          );
        },
        home: const SplashScreen(),
      ),
    );
  }
}
