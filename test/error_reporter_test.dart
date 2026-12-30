import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:namaki_plus/models/models.dart';
import 'package:namaki_plus/screens/profile_screen.dart';
import 'package:namaki_plus/services/api_client.dart';
import 'package:namaki_plus/services/error_reporter.dart';
import 'package:namaki_plus/state/app_state.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('namaki_error_reporter_');
    await ErrorReporter.instance.resetForTest();
    ErrorReporter.instance.setLogDirectoryForTest(tempDir);
    await ErrorReporter.instance.init();
  });

  tearDown(() async {
    await ErrorReporter.instance.flush().timeout(
      const Duration(seconds: 2),
      onTimeout: () {},
    );
    await ErrorReporter.instance.resetForTest();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ErrorReporter', () {
    test('captures message, stack trace, context and unseen count', () {
      final reporter = ErrorReporter.instance;
      reporter.reportError(
        StateError('boom'),
        stackTrace: StackTrace.current,
        context: 'Unit test context',
      );

      expect(reporter.entries, hasLength(1));
      final entry = reporter.entries.first;
      expect(entry.kind, DebugLogKind.error);
      expect(entry.title, 'Unit test context');
      expect(entry.message, contains('boom'));
      expect(entry.stackTrace, isNotEmpty);
      expect(entry.isError, isTrue);
      expect(reporter.errorCount, 1);
      expect(reporter.unseenErrorCount, 1);

      reporter.markSeen();
      expect(reporter.unseenErrorCount, 0);
      expect(reporter.errorCount, 1);
    });

    test(
      'defers listener notifications and ignores reentrant reports',
      () async {
        final reporter = ErrorReporter.instance;
        var calls = 0;
        void listener() {
          calls++;
          if (calls == 1) {
            reporter.reportError(
              StateError('from listener'),
              stackTrace: StackTrace.current,
              context: 'Listener context',
            );
          }
        }

        reporter.addListener(listener);
        try {
          reporter.reportError(
            StateError('first'),
            stackTrace: StackTrace.current,
            context: 'First context',
          );
          expect(calls, 0);

          await Future<void>.delayed(Duration.zero);
          expect(calls, 1);
          expect(reporter.entries, hasLength(2));
        } finally {
          reporter.removeListener(listener);
        }
      },
    );

    test('logs request input and response output and masks auth header', () {
      final reporter = ErrorReporter.instance;
      reporter.logApiRequest(
        requestId: 'req-1',
        method: 'POST',
        url: 'https://example.test/api/test',
        headers: {
          'Authorization': 'Bearer super-secret-token-1234',
          'Content-Type': 'application/json',
        },
        body: {'name': 'ali', 'weight': 12},
      );
      reporter.logApiResponse(
        requestId: 'req-1',
        method: 'POST',
        url: 'https://example.test/api/test',
        statusCode: 200,
        headers: {'content-type': 'application/json'},
        body: '{"ok":true,"id":"abc"}',
        duration: const Duration(milliseconds: 42),
      );

      expect(reporter.entries, hasLength(2));
      final response = reporter.entries.first;
      final request = reporter.entries.last;

      expect(request.kind, DebugLogKind.apiRequest);
      expect(
        request.details!['headers']['Authorization'],
        isNot(contains('super-secret-token-1234')),
      );
      expect(request.details!['headers']['Authorization'], contains('••••'));
      expect(request.details!['body'], contains('"name":"ali"'));
      expect(request.requestId, 'req-1');

      expect(response.kind, DebugLogKind.apiResponse);
      expect(response.statusCode, 200);
      expect(response.isError, isFalse);
      expect(response.details!['body'], '{"ok":true,"id":"abc"}');
      expect(response.details!['durationMs'], 42);
    });

    test('flags error HTTP responses and counts them as errors', () {
      final reporter = ErrorReporter.instance;
      reporter.logApiResponse(
        requestId: 'req-bad',
        method: 'GET',
        url: 'https://example.test/api/bad',
        statusCode: 500,
        body: '{"error":"server"}',
      );

      expect(reporter.entries.first.isError, isTrue);
      expect(reporter.errors, hasLength(1));
      expect(reporter.errorCount, 1);
    });

    test('streams entries to a single log file and reloads them', () async {
      final reporter = ErrorReporter.instance;
      reporter.reportError(
        Exception('persisted failure'),
        stackTrace: StackTrace.current,
        context: 'Persistence context',
      );
      reporter.logApiRequest(
        requestId: 'req-1',
        method: 'GET',
        url: 'https://example.test/api/ping',
      );
      await reporter.flush();

      final logFile = reporter.activeLogFile!;
      expect(await logFile.exists(), isTrue);
      final lines = await logFile.readAsLines().then(
        (ls) => ls.where((l) => l.trim().isNotEmpty).toList(),
      );
      expect(lines, hasLength(2));
      final decoded = jsonDecode(lines.first) as Map<String, dynamic>;
      expect(decoded['title'], 'Persistence context');

      await reporter.resetForTest();
      reporter.setLogDirectoryForTest(tempDir);
      await reporter.init();

      expect(reporter.entries, hasLength(2));
      expect(
        reporter.entries.any((e) => e.title == 'Persistence context'),
        isTrue,
      );
      expect(
        reporter.entries.any((e) => e.kind == DebugLogKind.apiRequest),
        isTrue,
      );
    });

    test('clear removes entries and the streaming log file', () async {
      final reporter = ErrorReporter.instance;
      final logFile = reporter.activeLogFile!;
      reporter.reportError(Exception('to clear'), context: 'Clear context');
      await reporter.clear();
      expect(reporter.entries, isEmpty);
      expect(reporter.errorCount, 0);
      expect(await logFile.exists() ? await logFile.length() : 0, 0);

      await reporter.resetForTest();
      reporter.setLogDirectoryForTest(tempDir);
      await reporter.init();
      expect(reporter.entries, isEmpty);
    });

    test(
      'createBugReportFile saves last stream and reopens fresh stream',
      () async {
        final reporter = ErrorReporter.instance;
        reporter.reportError(Exception('first bug'), context: 'First context');
        await reporter.flush();

        final reportFile = await reporter.createBugReportFile();
        expect(await reportFile.exists(), isTrue);
        expect(reporter.lastReportFile?.path, reportFile.path);

        final reportContent = await reportFile.readAsString();
        expect(reportContent, contains('First context'));
        expect(reportContent, contains('first bug'));

        // New entries should go to the reopened active log stream, not the report.
        reporter.reportError(
          Exception('after rotate'),
          context: 'After context',
        );
        await reporter.flush();

        final activeLines = await reporter.activeLogFile!.readAsString();
        expect(activeLines, contains('After context'));
        expect(activeLines, isNot(contains('First context')));
        expect(
          await reportFile.readAsString(),
          isNot(contains('After context')),
        );
      },
    );
  });

  group('ApiClient logging', () {
    test('logs all request input and response output for HTTP calls', () async {
      final reporter = ErrorReporter.instance;
      final mock = MockClient((request) async {
        expect(request.url.toString(), 'https://example.test/api/test?x=1');
        expect(request.headers['authorization'], 'Bearer test-token-1234');
        expect(request.body, jsonEncode({'name': 'ali'}));
        return http.Response(
          jsonEncode({'ok': true, 'echo': 'hi'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      ApiClient.instance.clientFactory = () => mock;
      await ApiClient.instance.init();
      await ApiClient.instance.setToken('test-token-1234');

      final res = await ApiClient.instance.post(
        '/api/test',
        query: {'x': 1},
        body: {'name': 'ali'},
        url: 'https://example.test',
      );
      expect(res['ok'], true);

      expect(
        reporter.entries.where((e) => e.kind == DebugLogKind.apiRequest),
        hasLength(1),
      );
      expect(
        reporter.entries.where((e) => e.kind == DebugLogKind.apiResponse),
        hasLength(1),
      );

      final request = reporter.entries.firstWhere(
        (e) => e.kind == DebugLogKind.apiRequest,
      );
      final response = reporter.entries.firstWhere(
        (e) => e.kind == DebugLogKind.apiResponse,
      );
      expect(request.details!['method'], 'POST');
      expect(request.details!['url'], 'https://example.test/api/test?x=1');
      expect(
        request.details!['headers']['Authorization'],
        isNot(contains('test-token-1234')),
      );
      expect(request.details!['body'], contains('"name":"ali"'));
      expect(response.statusCode, 200);
      expect(response.details!['body'], contains('"echo":"hi"'));
      expect(response.details!['durationMs'], isNotNull);
    });

    test('logs failed HTTP responses as errors', () async {
      final reporter = ErrorReporter.instance;
      final mock = MockClient((request) async {
        return http.Response(
          jsonEncode({'error': 'bad_request', 'message': 'invalid'}),
          400,
          headers: {'content-type': 'application/json'},
        );
      });

      ApiClient.instance.clientFactory = () => mock;
      await ApiClient.instance.init();

      await expectLater(
        ApiClient.instance.post(
          '/api/fail',
          body: {'x': 1},
          retry: false,
          url: 'https://example.test',
        ),
        throwsA(isA<ApiException>()),
      );

      final response = reporter.entries.firstWhere(
        (e) => e.kind == DebugLogKind.apiResponse,
      );
      expect(response.statusCode, 400);
      expect(response.isError, isTrue);
      expect(response.details!['body'], contains('bad_request'));
    });

    test('logs network exceptions as errors', () async {
      final reporter = ErrorReporter.instance;
      final mock = MockClient((request) async {
        throw http.ClientException('connection reset');
      });

      ApiClient.instance.clientFactory = () => mock;
      await ApiClient.instance.init();

      await expectLater(
        ApiClient.instance.get('/api/boom', url: 'https://example.test'),
        throwsA(isA<ApiException>()),
      );

      expect(reporter.errors, isNotEmpty);
      expect(
        reporter.entries.any(
          (e) =>
              e.kind == DebugLogKind.error &&
              e.title.contains('ApiClient') &&
              e.message.contains('connection reset'),
        ),
        isTrue,
      );
    });

    test('logs unexpected client errors before rethrowing', () async {
      final reporter = ErrorReporter.instance;
      final mock = MockClient((request) async {
        return http.Response('{}', 200);
      });

      ApiClient.instance.clientFactory = () => mock;
      await ApiClient.instance.init();

      await expectLater(
        ApiClient.instance.post(
          '/api/encode-error',
          body: {Object(): 'unsupported'},
          retry: false,
          url: 'https://example.test',
        ),
        throwsA(isA<JsonUnsupportedObjectError>()),
      );

      final entry = reporter.entries.firstWhere(
        (e) =>
            e.kind == DebugLogKind.error &&
            e.title.contains('unexpected error'),
      );
      expect(entry.message, isNotEmpty);
      expect(entry.isError, isTrue);
    });
  });

  group('Profile debug button', () {
    testWidgets('opens debug log screen showing captured errors', (
      tester,
    ) async {
      final app = AppState();
      app.store.users = [
        AppUser(
          id: 'u1',
          phone: '09120000000',
          name: 'کاربر تست',
          role: 'seller',
        ),
      ];
      app.store.currentUserId = 'u1';
      await tester.runAsync(() async {
        ErrorReporter.instance.reportError(
          StateError('profile test failure'),
          stackTrace: StackTrace.current,
          context: 'Profile test context',
        );
        await ErrorReporter.instance.flush();
      });

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: app,
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profile_debug_button')), findsOneWidget);
      expect(find.byIcon(Icons.bug_report_rounded), findsOneWidget);

      await tester.tap(find.byKey(const Key('profile_debug_button')));
      await tester.pumpAndSettle();

      expect(find.text('گزارش خطا و لاگ شبکه'), findsOneWidget);
      expect(find.textContaining('Profile test context'), findsOneWidget);
    });
  });
}
