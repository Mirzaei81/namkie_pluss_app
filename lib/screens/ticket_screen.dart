// ============================================================
// ChatScreen — buyer/seller realtime chat for a single request
// REST history + Socket.IO streaming. RTL Farsi UI.
// ============================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:namaki_plus/config/api_config.dart';

import '../services/chat_service.dart';
import '../services/error_reporter.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class TicketChatScreen extends StatefulWidget {
  final String requestId;
  final String? title;
  const TicketChatScreen({super.key, required this.requestId, this.title});

  @override
  State<TicketChatScreen> createState() => _TicketChatScreenState();
}

class _TicketChatScreenState extends State<TicketChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _sending = false;
  String? _error;

  Timer? _chatPull;

  @override
  void initState() {
    super.initState();

    if (!mounted) return;
    // Avoid duplicates from REST/socket race
    _scrollToBottom();

    _load();
  }

  @override
  void dispose() {
    _chatPull?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    _chatPull?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
    });
    try {
      final msgs = await ChatService.instance.ticketHistory(widget.requestId);
      final timer = Timer.periodic(ApiConfig.pullDuration, (timer) async {
        try {
          final msgs = await ChatService.instance.ticketHistory(
            widget.requestId,
          );
          if (!mounted) return;
          setState(() {
            _messages
              ..clear()
              ..addAll(msgs);
          });
        } catch (e, s) {
          ErrorReporter.instance.reportError(
            e,
            stackTrace: s,
            context: 'TicketChatScreen: refresh ticket messages',
          );
        }
      });
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(msgs);
        _chatPull = timer;
      });
      _scrollToBottom();
      ChatService.instance.markRead(widget.requestId);
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'TicketChatScreen: loadMessages',
      );
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _ctrl.clear();
    try {
      // Optimistic
      final myId = context.read<AppState>().user?.id ?? '';
      setState(() {
        _messages.add(
          ChatMessage(
            id: 'tmp_${DateTime.now().millisecondsSinceEpoch}',
            requestId: widget.requestId,
            fromUserId: myId,
            text: text,
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
      });
      _scrollToBottom();
      await ChatService.instance.sendTicket(widget.requestId, text);
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'TicketChatScreen: sendMessage',
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطا در ارسال: $e')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _onChanged(String _) {}

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final myId = appState.user?.id ?? '';
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [Text(widget.title ?? 'گفتگو')],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: appState.ticketLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text('خطا: $_error'))
                : _messages.isEmpty
                ? const Center(
                    child: Text(
                      'پیامی وجود ندارد. اولین پیام را بفرستید.',
                      style: TextStyle(color: AppColors.textLight),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = _messages[i];
                      final mine = m.isMine(myId);
                      return Align(
                        alignment: mine
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.72,
                          ),
                          decoration: BoxDecoration(
                            color: mine ? AppColors.primary : Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(14),
                              topRight: const Radius.circular(14),
                              bottomLeft: Radius.circular(mine ? 4 : 14),
                              bottomRight: Radius.circular(mine ? 14 : 4),
                            ),
                            border: Border.all(
                              color: AppColors.divider,
                              width: 0.5,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                m.text,
                                style: TextStyle(
                                  color: mine ? Colors.white : AppColors.text,
                                ),
                              ),
                              if (m.createdAt != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  m.createdAt!.length > 16
                                      ? m.createdAt!.substring(11, 16)
                                      : m.createdAt!,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: mine
                                        ? Colors.white70
                                        : AppColors.textLight,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onChanged: _onChanged,
                      onSubmitted: (_) => _send(),
                      textInputAction: TextInputAction.send,
                      decoration: const InputDecoration(
                        hintText: 'پیام خود را بنویسید…',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: AppColors.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _sending ? null : _send,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: _sending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
