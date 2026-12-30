import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/directory_export_service.dart';
import '../services/error_reporter.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';

/// Debug screen opened from the profile screen's bug icon.
/// Shows every error caught in try/catch blocks plus all HTTP request/response
/// input and output captured by ApiClient.
class DebugLogScreen extends StatefulWidget {
  const DebugLogScreen({super.key});

  @override
  State<DebugLogScreen> createState() => _DebugLogScreenState();
}

class _DebugLogScreenState extends State<DebugLogScreen> {
  int _filter = 0; // 0 all, 1 errors, 2 requests, 3 responses

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ErrorReporter.instance.markSeen();
    });
  }

  List<DebugLogEntry> _filtered(List<DebugLogEntry> entries) {
    switch (_filter) {
      case 1:
        return entries.where((e) => e.isError).toList();
      case 2:
        return entries.where((e) => e.kind == DebugLogKind.apiRequest).toList();
      case 3:
        return entries
            .where((e) => e.kind == DebugLogKind.apiResponse)
            .toList();
      default:
        return entries;
    }
  }

  Future<void> _copyAll() async {
    final text = ErrorReporter.instance.exportAll();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('همه لاگ‌ها کپی شد'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _createReportFile() async {
    try {
      final file = await ErrorReporter.instance.createBugReportFile();
      if (!mounted) return;
      final fileName = file.uri.pathSegments.isNotEmpty
          ? file.uri.pathSegments.last
          : 'namaki_bug_report.log';
      final exported = await DirectoryExportService.instance.exportFile(
        sourcePath: file.path,
        fileName: fileName,
      );
      if (exported == null || !mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(
            'فایل گزارش ذخیره شد',
            style: TextStyle(color: Colors.black),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'همه لاگ‌ها در پوشه انتخاب‌شده ذخیره شدند و برای ارسال آماده‌اند:',
                style: TextStyle(color: Colors.black),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F6F3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.divider),
                ),
                child: SelectableText(
                  exported.location,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF1F2D24),
                    fontFamily: 'monospace',
                  ),
                  textDirection: TextDirection.ltr,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: exported.location));
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('مسیر فایل گزارش کپی شد'),
                    backgroundColor: AppColors.success,
                  ),
                );
              },
              child: const Text('کپی مسیر'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('بستن'),
            ),
          ],
        ),
      );
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'DebugLogScreen: exportReportFile',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ذخیره فایل گزارش: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'پاک کردن لاگ‌ها',
          style: TextStyle(color: Colors.black),
        ),
        content: const Text(
          'تمام خطاها و لاگ‌های شبکه پاک شوند؟',
          style: TextStyle(color: Colors.black),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('پاک کردن'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ErrorReporter.instance.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('لاگ‌ها پاک شد'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reporter = ErrorReporter.instance;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('گزارش خطا و لاگ شبکه'),
        actions: [
          IconButton(
            tooltip: 'ساخت فایل گزارش',
            onPressed: _createReportFile,
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(
            tooltip: 'کپی همه',
            onPressed: _copyAll,
            icon: const Icon(Icons.copy_all_rounded),
          ),
          IconButton(
            tooltip: 'پاک کردن',
            onPressed: _clearAll,
            icon: const Icon(Icons.delete_sweep_rounded),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: reporter,
        builder: (context, _) {
          final entries = _filtered(reporter.entries);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    _summaryChip(
                      label: 'خطاها',
                      value: reporter.errorCount,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 8),
                    _summaryChip(
                      label: 'درخواست‌ها',
                      value: reporter.apiRequestCount,
                      color: AppColors.info,
                    ),
                    const SizedBox(width: 8),
                    _summaryChip(
                      label: 'پاسخ‌ها',
                      value: reporter.apiResponseCount,
                      color: AppColors.success,
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  children: [
                    _filterChip(0, 'همه'),
                    _filterChip(1, 'خطاها'),
                    _filterChip(2, 'درخواست‌ها'),
                    _filterChip(3, 'پاسخ‌ها'),
                  ],
                ),
              ),
              Expanded(
                child: entries.isEmpty
                    ? const EmptyState(
                        icon: Icons.bug_report_rounded,
                        title: 'لاگی ثبت نشده است',
                        subtitle:
                            'خطاهای گرفته‌شده و درخواست/پاسخ‌های HTTP اینجا نمایش داده می‌شوند.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                        itemCount: entries.length,
                        itemBuilder: (context, index) =>
                            _LogTile(entry: entries[index]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summaryChip({
    required String label,
    required int value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              faNum('$value'),
              style: TextStyle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(int index, String label) {
    final selected = _filter == index;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = index),
        selectedColor: AppColors.primarySoft,
        labelStyle: TextStyle(
          color: selected ? AppColors.primaryDark : AppColors.textMuted,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          fontSize: 12.5,
        ),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.divider,
        ),
        backgroundColor: Colors.white,
      ),
    );
  }
}

class _LogTile extends StatefulWidget {
  final DebugLogEntry entry;
  const _LogTile({required this.entry});

  @override
  State<_LogTile> createState() => _LogTileState();
}

class _LogTileState extends State<_LogTile> {
  bool _expanded = false;

  Color get _color {
    if (widget.entry.isError) return AppColors.error;
    switch (widget.entry.kind) {
      case DebugLogKind.error:
        return AppColors.error;
      case DebugLogKind.apiRequest:
        return AppColors.info;
      case DebugLogKind.apiResponse:
        return AppColors.success;
    }
  }

  IconData get _icon {
    switch (widget.entry.kind) {
      case DebugLogKind.error:
        return Icons.error_rounded;
      case DebugLogKind.apiRequest:
        return Icons.upload_rounded;
      case DebugLogKind.apiResponse:
        return widget.entry.isError
            ? Icons.warning_rounded
            : Icons.download_done_rounded;
    }
  }

  String _formatTime(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  String _prettyDetails() {
    final details = widget.entry.details;
    if (details == null || details.isEmpty) return '';
    try {
      return const JsonEncoder.withIndent('  ').convert(details);
    } catch (_) {
      return details.toString();
    }
  }

  Future<void> _copyEntry() async {
    await Clipboard.setData(ClipboardData(text: widget.entry.toPlainText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('این مورد کپی شد'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final details = _prettyDetails();
    final color = _color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        border: Border.all(
          color: entry.isError
              ? AppColors.error.withValues(alpha: 0.25)
              : AppColors.divider,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(_icon, color: color, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                entry.kindLabel,
                                style: TextStyle(
                                  color: color,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (entry.statusCode != null) ...[
                              const SizedBox(width: 6),
                              Text(
                                '${entry.statusCode}',
                                style: TextStyle(
                                  color: color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                            const Spacer(),
                            Text(
                              _formatTime(entry.timestamp),
                              style: const TextStyle(
                                color: AppColors.textLight,
                                fontSize: 10,
                              ),
                              textDirection: TextDirection.ltr,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          entry.title,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                          maxLines: _expanded ? null : 2,
                          overflow: _expanded
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.left,
                        ),
                        if (!_expanded && entry.message.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            entry.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                              height: 1.5,
                            ),
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.left,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textLight,
                  ),
                ],
              ),
            ),
            if (_expanded) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: _copyEntry,
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('کپی'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  if (entry.requestId != null)
                    Expanded(
                      child: Text(
                        'Request: ${entry.requestId}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textLight,
                          fontSize: 10,
                        ),
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                ],
              ),
              if (entry.message.isNotEmpty) _codeBlock(entry.message),
              if (details.isNotEmpty && details != entry.message)
                _codeBlock(details),
              if (entry.stackTrace != null &&
                  entry.stackTrace!.trim().isNotEmpty)
                _codeBlock(entry.stackTrace!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _codeBlock(String text) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6F3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
      ),
      child: SelectableText(
        text,
        style: const TextStyle(
          fontSize: 11,
          height: 1.5,
          color: Color(0xFF1F2D24),
          fontFamily: 'monospace',
        ),
        textDirection: TextDirection.ltr,
      ),
    );
  }
}
