// ============================================================
// نمکی پلاس — Centralized Error Reporting & HTTP Debug Logs
// - Captures caught errors (message, stack trace, context)
// - Captures every HTTP request input and response output
// - Streams every entry to a single append-only log file (NDJSON)
// - On bug report request: closes the stream, saves the last stream
//   as a standalone report file, and reopens a fresh log stream
// ============================================================
import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

enum DebugLogKind { error, apiRequest, apiResponse }

class DebugLogEntry {
  final String id;
  final DateTime timestamp;
  final DebugLogKind kind;
  final String title;
  final String message;
  final String? stackTrace;
  final Map<String, dynamic>? details;
  final String? requestId;
  final int? statusCode;
  final bool isError;

  const DebugLogEntry({
    required this.id,
    required this.timestamp,
    required this.kind,
    required this.title,
    required this.message,
    this.stackTrace,
    this.details,
    this.requestId,
    this.statusCode,
    this.isError = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'timestamp': timestamp.toIso8601String(),
    'kind': kind.name,
    'title': title,
    'message': message,
    if (stackTrace != null && stackTrace!.isNotEmpty) 'stackTrace': stackTrace,
    if (details != null && details!.isNotEmpty) 'details': details,
    if (requestId != null) 'requestId': requestId,
    if (statusCode != null) 'statusCode': statusCode,
    'isError': isError,
  };

  factory DebugLogEntry.fromJson(Map<String, dynamic> json) {
    DebugLogKind parseKind(String? value) {
      return DebugLogKind.values.firstWhere(
        (k) => k.name == value,
        orElse: () => DebugLogKind.error,
      );
    }

    return DebugLogEntry(
      id: (json['id'] ?? '').toString(),
      timestamp:
          DateTime.tryParse((json['timestamp'] ?? '').toString()) ??
          DateTime.now(),
      kind: parseKind(json['kind']?.toString()),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      stackTrace: json['stackTrace']?.toString(),
      details: json['details'] is Map
          ? Map<String, dynamic>.from(json['details'] as Map)
          : null,
      requestId: json['requestId']?.toString(),
      statusCode: (json['statusCode'] as num?)?.toInt(),
      isError: json['isError'] == true,
    );
  }

  String get kindLabel {
    switch (kind) {
      case DebugLogKind.error:
        return 'ERROR';
      case DebugLogKind.apiRequest:
        return 'REQUEST';
      case DebugLogKind.apiResponse:
        return 'RESPONSE';
    }
  }

  /// Plain-text representation used by the copy button in the debug screen.
  String toPlainText() {
    final buffer = StringBuffer()
      ..writeln('[${timestamp.toIso8601String()}] $kindLabel $title');
    if (requestId != null && requestId!.isNotEmpty) {
      buffer.writeln('Request ID: $requestId');
    }
    if (statusCode != null) {
      buffer.writeln('Status: $statusCode');
    }
    if (message.isNotEmpty) {
      buffer.writeln(message);
    }
    if (details != null && details!.isNotEmpty) {
      try {
        buffer.writeln(const JsonEncoder.withIndent('  ').convert(details));
      } catch (_) {
        buffer.writeln(details.toString());
      }
    }
    if (stackTrace != null && stackTrace!.isNotEmpty) {
      buffer.writeln('Stack trace:');
      buffer.writeln(stackTrace);
    }
    return buffer.toString();
  }
}

class ErrorReporter extends ChangeNotifier {
  ErrorReporter._();
  static final ErrorReporter instance = ErrorReporter._();

  static const int maxEntries = 250;
  static const int maxFieldLength = 20000;
  static const int maxReportFiles = 10;
  static const String _logFileName = 'namaki_debug_log.ndjson';
  // Only read the tail of the append-only log at startup so a long-lived
  // installation cannot block the UI isolate while parsing a huge file.
  static const int _maxLogReadBytes = 1024 * 1024;

  final List<DebugLogEntry> _entries = [];
  final List<String> _pendingLines = [];
  final Queue<Future<void> Function()> _taskQueue =
      Queue<Future<void> Function()>();
  bool _initialized = false;
  bool _processingTasks = false;
  bool _notifyScheduled = false;
  bool _isNotifying = false;
  int _sequence = 0;
  int _unseenErrors = 0;
  Directory? _baseDirOverride;
  Directory? _logsDir;
  Directory? _reportsDir;
  IOSink? _logSink;
  File? _lastReportFile;

  bool get initialized => _initialized;
  File? get lastReportFile => _lastReportFile;

  /// Newest entries first.
  List<DebugLogEntry> get entries =>
      List<DebugLogEntry>.unmodifiable(_entries.reversed);

  List<DebugLogEntry> get errors =>
      entries.where((e) => e.isError).toList(growable: false);

  List<DebugLogEntry> get apiLogs => entries
      .where(
        (e) =>
            e.kind == DebugLogKind.apiRequest ||
            e.kind == DebugLogKind.apiResponse,
      )
      .toList(growable: false);

  int get errorCount => _entries.where((e) => e.isError).length;
  int get caughtErrorCount =>
      _entries.where((e) => e.kind == DebugLogKind.error).length;
  int get apiRequestCount =>
      _entries.where((e) => e.kind == DebugLogKind.apiRequest).length;
  int get apiResponseCount =>
      _entries.where((e) => e.kind == DebugLogKind.apiResponse).length;
  int get unseenErrorCount => _unseenErrors;

  File get _activeLogFile => File('${_logsDir!.path}/$_logFileName');

  @visibleForTesting
  File? get activeLogFile => _logsDir == null ? null : _activeLogFile;

  @visibleForTesting
  void setLogDirectoryForTest(Directory directory) {
    _baseDirOverride = directory;
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final base =
          _baseDirOverride ??
          Directory(
            '${(await getApplicationSupportDirectory()).path}/namaki_debug',
          );
      _logsDir = Directory('${base.path}/logs');
      _reportsDir = Directory('${base.path}/bug_reports');
      await _logsDir!.create(recursive: true);
      await _reportsDir!.create(recursive: true);
      await _loadExistingEntries();
      await _openSink();
      _scheduleNotify();
    } catch (e, s) {
      debugPrint('ErrorReporter.init failed: $e\n$s');
    }
  }

  /// Reads the tail of the active log file into memory. Bounded to the last
  /// ~1 MB / [maxEntries] lines so startup does not block the UI isolate.
  Future<void> _loadExistingEntries() async {
    final file = _activeLogFile;
    if (!await file.exists()) return;
    final loaded = <DebugLogEntry>[];
    try {
      final length = await file.length();
      if (length == 0) return;
      final start = length > _maxLogReadBytes ? length - _maxLogReadBytes : 0;
      final raf = await file.open();
      List<int> bytes;
      try {
        await raf.setPosition(start);
        bytes = await raf.read(length - start);
      } finally {
        await raf.close();
      }
      var text = utf8.decode(bytes, allowMalformed: true);
      if (start > 0) {
        // Drop a possibly partial first line when starting mid-file.
        final firstNewline = text.indexOf('\n');
        text = firstNewline == -1 ? '' : text.substring(firstNewline + 1);
      }
      final lines = const LineSplitter()
          .convert(text)
          .where((line) => line.trim().isNotEmpty)
          .toList();
      final tailLines = lines.length > maxEntries
          ? lines.sublist(lines.length - maxEntries)
          : lines;
      for (final line in tailLines) {
        try {
          final decoded = jsonDecode(line);
          if (decoded is Map) {
            loaded.add(
              DebugLogEntry.fromJson(Map<String, dynamic>.from(decoded)),
            );
          }
        } catch (e) {
          debugPrint('ErrorReporter: skipping invalid log line: $e');
        }
      }
      // Compact the active log when it has grown past the bounded tail.
      if (start > 0 || lines.length > maxEntries) {
        try {
          final compact = tailLines.join('\n');
          await file.writeAsString(
            compact.isEmpty ? '' : '$compact\n',
            flush: true,
          );
        } catch (e, s) {
          debugPrint('ErrorReporter: failed to compact log file: $e\n$s');
        }
      }
    } catch (e, s) {
      debugPrint('ErrorReporter: failed to read log file: $e\n$s');
    }
    if (loaded.isEmpty) return;
    final tail = loaded.length > maxEntries
        ? loaded.sublist(loaded.length - maxEntries)
        : loaded;
    // Keep entries logged while init was still running after the loaded ones.
    final merged = [...tail, ..._entries];
    _entries
      ..clear()
      ..addAll(
        merged.length > maxEntries
            ? merged.sublist(merged.length - maxEntries)
            : merged,
      );
  }

  Future<void> _openSink() async {
    if (_logsDir == null) return;
    await _logsDir!.create(recursive: true);
    final sink = _activeLogFile.openWrite(mode: FileMode.append);
    _logSink = sink;
    unawaited(
      sink.done.then<void>(
        (_) {},
        onError: (Object e, StackTrace s) {
          debugPrint('ErrorReporter: log sink error: $e\n$s');
          if (identical(_logSink, sink)) _logSink = null;
        },
      ),
    );
    if (_pendingLines.isNotEmpty) {
      final pending = List<String>.from(_pendingLines);
      _pendingLines.clear();
      for (final line in pending) {
        sink.writeln(line);
      }
    }
  }

  Future<void> _closeSink() async {
    final sink = _logSink;
    _logSink = null;
    if (sink == null) return;
    try {
      for (final line in _pendingLines) {
        sink.writeln(line);
      }
      _pendingLines.clear();
      await sink.flush();
      await sink.close();
    } catch (e, s) {
      debugPrint('ErrorReporter: failed to close log stream: $e\n$s');
    }
  }

  Future<void> _writeEntry(DebugLogEntry entry) async {
    final line = _encodeEntry(entry);
    final sink = _logSink;
    if (sink == null) {
      _pendingLines.add(line);
      return;
    }
    try {
      sink.writeln(line);
      await sink.flush();
    } catch (e, s) {
      _pendingLines.add(line);
      debugPrint('ErrorReporter: log stream write failed: $e\n$s');
    }
  }

  /// Queues work so heavy serialization/file I/O runs one item at a time and
  /// yields to the event loop between items instead of blocking the UI isolate.
  void _enqueueTask(Future<void> Function() task) {
    _taskQueue.add(task);
    if (!_processingTasks) {
      _processingTasks = true;
      // Start after the caller finishes so logging never delays the current
      // UI/network callback synchronously.
      scheduleMicrotask(() {
        unawaited(_processTasks());
      });
    }
  }

  Future<void> _processTasks() async {
    try {
      while (_taskQueue.isNotEmpty) {
        final task = _taskQueue.removeFirst();
        try {
          await task();
        } catch (e, s) {
          debugPrint('ErrorReporter: queued task failed: $e\n$s');
        }
        if (_taskQueue.isNotEmpty) {
          // Give Flutter a chance to process frames/input between entries.
          await Future<void>.delayed(Duration.zero);
        }
      }
    } finally {
      _processingTasks = false;
      if (_taskQueue.isNotEmpty) {
        _processingTasks = true;
        scheduleMicrotask(() {
          unawaited(_processTasks());
        });
      }
    }
  }

  String _encodeEntry(DebugLogEntry entry) {
    try {
      return jsonEncode(entry.toJson());
    } catch (_) {
      return jsonEncode({
        'id': entry.id,
        'timestamp': entry.timestamp.toIso8601String(),
        'kind': entry.kind.name,
        'title': entry.title,
        'message': entry.message,
        'requestId': entry.requestId,
        'statusCode': entry.statusCode,
        'isError': entry.isError,
      });
    }
  }

  Future<T> _enqueueFileOp<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _enqueueTask(() async {
      try {
        completer.complete(await action());
      } catch (e, s) {
        completer.completeError(e, s);
      }
    });
    return completer.future;
  }

  String nextId() => '${DateTime.now().microsecondsSinceEpoch}-${++_sequence}';

  String nextRequestId() =>
      'req-${DateTime.now().microsecondsSinceEpoch}-${++_sequence}';

  /// Record an exception caught in a try/catch block.
  void reportError(
    Object error, {
    StackTrace? stackTrace,
    String? context,
    Map<String, dynamic>? details,
    String? requestId,
  }) {
    final stack = stackTrace ?? StackTrace.current;
    final title = (context == null || context.trim().isEmpty)
        ? error.runtimeType.toString()
        : context.trim();
    final message = error.toString();
    final entry = DebugLogEntry(
      id: nextId(),
      timestamp: DateTime.now(),
      kind: DebugLogKind.error,
      title: title,
      message: truncate(message),
      stackTrace: truncate(stack.toString()),
      details: details,
      requestId: requestId,
      isError: true,
    );
    _add(entry, isNewError: true);
  }

  /// Log the input side of an HTTP request.
  void logApiRequest({
    required String requestId,
    required String method,
    required String url,
    Map<String, String>? headers,
    dynamic body,
    Map<String, dynamic>? extra,
  }) {
    final stringifiedBody = stringifyBody(body);
    final details = <String, dynamic>{
      'method': method,
      'url': url,
      if (headers != null && headers.isNotEmpty)
        'headers': sanitizeHeaders(headers),
      if (stringifiedBody != null) 'body': stringifiedBody,
      if (extra != null) ...extra,
    };
    _add(
      DebugLogEntry(
        id: nextId(),
        timestamp: DateTime.now(),
        kind: DebugLogKind.apiRequest,
        title: '$method $url',
        message: stringifiedBody == null
            ? 'No request body'
            : truncate(stringifiedBody),
        details: details,
        requestId: requestId,
        isError: false,
      ),
    );
  }

  /// Log the output side of an HTTP response.
  void logApiResponse({
    required String requestId,
    required String method,
    required String url,
    required int statusCode,
    Map<String, String>? headers,
    String? body,
    Duration? duration,
    bool? isError,
  }) {
    final failed = isError ?? (statusCode < 200 || statusCode >= 300);
    final bodyText = truncate(body ?? '');
    final details = <String, dynamic>{
      'method': method,
      'url': url,
      'statusCode': statusCode,
      if (headers != null && headers.isNotEmpty)
        'headers': sanitizeHeaders(headers),
      'body': bodyText,
      if (duration != null) 'durationMs': duration.inMilliseconds,
    };
    _add(
      DebugLogEntry(
        id: nextId(),
        timestamp: DateTime.now(),
        kind: DebugLogKind.apiResponse,
        title: '$method $url → $statusCode',
        message: bodyText.isEmpty ? 'Empty response body' : bodyText,
        details: details,
        requestId: requestId,
        statusCode: statusCode,
        isError: failed,
      ),
      isNewError: failed,
    );
  }

  /// Notifies listeners safely outside the current synchronous call stack.
  ///
  /// Entries can be logged while Flutter is building widgets (for example an
  /// API request started from `initState`). Calling `notifyListeners`
  /// synchronously there would rebuild a [ListenableBuilder] during build,
  /// throw "setState() or markNeedsBuild() called during build", and feed that
  /// exception back into [reportError] in an infinite loop (ANR).
  void _scheduleNotify() {
    if (_notifyScheduled || _isNotifying) return;
    _notifyScheduled = true;
    scheduleMicrotask(() {
      _notifyScheduled = false;
      if (_isNotifying) return;
      _isNotifying = true;
      try {
        notifyListeners();
      } finally {
        _isNotifying = false;
      }
    });
  }

  void markSeen() {
    if (_unseenErrors == 0) return;
    _unseenErrors = 0;
    _scheduleNotify();
  }

  Future<void> clear() {
    _entries.clear();
    _unseenErrors = 0;
    _scheduleNotify();
    return _enqueueFileOp(() async {
      await _closeSink();
      if (_logsDir != null) {
        final file = _activeLogFile;
        try {
          if (await file.exists()) await file.delete();
        } catch (e, s) {
          debugPrint('ErrorReporter: failed to clear log file: $e\n$s');
        }
        await _openSink();
      }
    });
  }

  /// Called when a bug report is requested:
  /// 1. Flushes and closes the current log stream.
  /// 2. Saves the last stream as a standalone report file (to send/share).
  /// 3. Reopens a fresh log stream for new entries.
  Future<File> createBugReportFile() {
    return _enqueueFileOp(() async {
      if (!_initialized) await init();
      final logsDir = _logsDir;
      final reportsDir = _reportsDir;
      if (logsDir == null || reportsDir == null) {
        throw StateError('Log directory is not initialized');
      }
      await _closeSink();

      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');
      final reportFile = File(
        '${reportsDir.path}/namaki_bug_report_$stamp.log',
      );
      final active = _activeLogFile;
      try {
        if (await active.exists() && await active.length() > 0) {
          try {
            await active.rename(reportFile.path);
          } catch (_) {
            await active.copy(reportFile.path);
            await active.delete();
          }
        } else {
          final lines = _entries.map(_encodeEntry).join('\n');
          await reportFile.writeAsString(
            lines.isEmpty ? '' : '$lines\n',
            flush: true,
          );
          if (await active.exists()) await active.delete();
        }
      } catch (e, s) {
        debugPrint('ErrorReporter: failed to save bug report: $e\n$s');
      }
      try {
        if (!await reportFile.exists()) {
          await reportFile.create(recursive: true);
        }
      } catch (e, s) {
        debugPrint('ErrorReporter: failed to create report file: $e\n$s');
      }

      // Reopen the stream for new entries after saving the last stream.
      await _openSink();
      _lastReportFile = reportFile;
      await _cleanupOldReports();
      _scheduleNotify();
      return reportFile;
    });
  }

  Future<void> _cleanupOldReports() async {
    final dir = _reportsDir;
    if (dir == null) return;
    try {
      final reports = <MapEntry<File, DateTime>>[];
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.endsWith('.log')) {
          try {
            reports.add(MapEntry(entity, await entity.lastModified()));
          } catch (_) {}
        }
      }
      reports.sort((a, b) => b.value.compareTo(a.value));
      for (var i = maxReportFiles; i < reports.length; i++) {
        try {
          await reports[i].key.delete();
        } catch (_) {}
      }
    } catch (e, s) {
      debugPrint('ErrorReporter: failed to cleanup reports: $e\n$s');
    }
  }

  String exportAll() {
    return entries.map((e) => e.toPlainText()).join('\n----------------\n');
  }

  void _add(DebugLogEntry entry, {bool isNewError = false}) {
    _entries.add(entry);
    if (_entries.length > maxEntries) {
      _entries.removeRange(0, _entries.length - maxEntries);
    }
    if (isNewError) _unseenErrors += 1;
    _enqueueTask(() => _writeEntry(entry));
    _scheduleNotify();
  }

  /// Wait for pending file writes (useful in tests and before reading file).
  @visibleForTesting
  Future<void> flush() => _enqueueFileOp(() async {
    final sink = _logSink;
    if (sink == null) return;
    try {
      await sink.flush();
    } catch (e, s) {
      debugPrint('ErrorReporter: flush failed: $e\n$s');
    }
  });

  @visibleForTesting
  Future<void> resetForTest() async {
    try {
      await _enqueueFileOp(() async {
        await _closeSink();
      }).timeout(const Duration(seconds: 2), onTimeout: () {});
    } catch (_) {}
    _taskQueue.clear();
    _processingTasks = false;
    _entries.clear();
    _pendingLines.clear();
    _initialized = false;
    _sequence = 0;
    _unseenErrors = 0;
    _lastReportFile = null;
    _logsDir = null;
    _reportsDir = null;
  }

  static String truncate(String value) {
    if (value.length <= maxFieldLength) return value;
    return '${value.substring(0, maxFieldLength)}\n… (truncated)';
  }

  static String? stringifyBody(dynamic body) {
    if (body == null) return null;
    if (body is String) return truncate(body);
    if (body is Stream) return '<binary stream>';
    try {
      return truncate(jsonEncode(body));
    } catch (_) {
      return truncate(body.toString());
    }
  }

  static Map<String, String> sanitizeHeaders(Map<String, String> headers) {
    final result = <String, String>{};
    headers.forEach((key, value) {
      final lower = key.toLowerCase();
      if (lower == 'authorization' || lower.contains('cookie')) {
        result[key] = _maskSecret(value);
      } else {
        result[key] = value;
      }
    });
    return result;
  }

  static String _maskSecret(String value) {
    if (value.length <= 10) return '••••';
    return '${value.substring(0, 7)}••••${value.substring(value.length - 4)}';
  }
}

/// Runs [action] and reports any error to [ErrorReporter] without rethrowing.
Future<T?> guardReport<T>(
  Future<T> Function() action, {
  required String context,
  T? fallback,
}) async {
  try {
    return await action();
  } catch (e, s) {
    ErrorReporter.instance.reportError(e, stackTrace: s, context: context);
    return fallback;
  }
}
