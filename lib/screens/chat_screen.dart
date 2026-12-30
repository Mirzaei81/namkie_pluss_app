// ============================================================
// ChatScreen — buyer/seller realtime chat for a single request
// REST history + Socket.IO streaming. RTL Farsi UI.
// ============================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:namaki_plus/services/ticket_service.dart';
import 'package:provider/provider.dart';

import '../services/chat_service.dart';
import '../services/error_reporter.dart';
import '../services/socket_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class ChatScreen extends StatefulWidget {
  final RequestOffer? offer;
  final String? requestId;
  final String? title;
  final bool isTicket;
  const ChatScreen({
    super.key,
    this.offer,
    this.requestId,
    this.title,
    this.isTicket = false,
  }) : assert(offer != null || requestId != null);

  String get chatId => offer?.id ?? requestId!;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _loading = true;
  bool _sending = false;
  bool _partnerTyping = false;
  String? _error;

  StreamSubscription? _chatSub;
  StreamSubscription? _typingSub;
  StreamSubscription? _readSub;
  Timer? _typingDebounce;
  Timer? _typingStopTimer;

  @override
  void initState() {
    super.initState();
    final s = SocketService.instance;
    if (!s.isConnected) s.connect();
    s.joinChat(widget.chatId);

    _chatSub = s.chatStream
        .where(
          (m) =>
              (m['request_id'] ?? m['requestId'] ?? '').toString() ==
              widget.chatId,
        )
        .listen((m) {
          if (!mounted) return;
          final msg = ChatMessage.fromJson(Map<String, dynamic>.from(m));
          // Avoid duplicates from REST/socket race
          if (_messages.any((x) => x.id == msg.id && msg.id.isNotEmpty)) return;
          setState(() => _messages.add(msg));
          _scrollToBottom();
          // Mark as read immediately if we're viewing the chat
          ChatService.instance.markRead(widget.chatId);
        });

    _typingSub = s.typingStream
        .where(
          (m) =>
              (m['request_id'] ?? m['requestId'] ?? '').toString() ==
              widget.chatId,
        )
        .listen((m) {
          if (!mounted) return;
          final t = m['typing'] == true || m['typing'] == 1;
          setState(() => _partnerTyping = t);
          if (t) {
            _typingStopTimer?.cancel();
            _typingStopTimer = Timer(const Duration(seconds: 3), () {
              if (mounted) setState(() => _partnerTyping = false);
            });
          }
        });

    _readSub = s.readStream
        .where(
          (m) =>
              (m['request_id'] ?? m['requestId'] ?? '').toString() ==
              widget.chatId,
        )
        .listen((_) {
          // could update read receipts on previous messages
        });

    _load();
  }

  @override
  void dispose() {
    _chatSub?.cancel();
    _typingSub?.cancel();
    _readSub?.cancel();
    _typingDebounce?.cancel();
    _typingStopTimer?.cancel();
    try {
      SocketService.instance.leaveChat(widget.chatId);
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'ChatScreen.dispose: leaveChat',
      );
    }
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      List<ChatMessage> msgs;
      msgs = await ChatService.instance.history(widget.chatId);
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(msgs);
        _loading = false;
      });
      _scrollToBottom();
      ChatService.instance.markRead(widget.chatId);
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'ChatScreen: loadMessages',
      );
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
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
    widget.offer?.message = text;
    _ctrl.clear();
    try {
      // Optimistic
      final myId = context.read<AppState>().user?.id ?? '';
      setState(() {
        _messages.add(
          ChatMessage(
            id: 'tmp_${DateTime.now().millisecondsSinceEpoch}',
            requestId: widget.chatId,
            fromUserId: myId,
            text: text,
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
      });
      _scrollToBottom();
      await ChatService.instance.send(widget.chatId, text);
      setState(() {
        _loading = false;
        _sending = false;
      });
      // ChatService.instance.typing(widget.offer.id, typing: false);
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'ChatScreen: sendMessage',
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

  void _onChanged(String _) {
    _typingDebounce?.cancel();
    ChatService.instance.typing(widget.chatId, typing: true);
    _typingDebounce = Timer(const Duration(seconds: 2), () {
      ChatService.instance.typing(widget.chatId, typing: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final myId = context.watch<AppState>().user?.id ?? '';
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.title ?? 'گفتگو'),
            if (_partnerTyping)
              const Text(
                'در حال نوشتن…',
                style: TextStyle(fontSize: 11, color: Colors.white70),
              )
            else
              StreamBuilder<bool>(
                stream: SocketService.instance.connectionStream,
                builder: (_, snap) {
                  final connected =
                      snap.data ?? SocketService.instance.isConnected;
                  return Text(
                    connected ? 'آنلاین' : 'آفلاین',
                    style: TextStyle(
                      fontSize: 11,
                      color: connected ? Colors.greenAccent : Colors.white70,
                    ),
                  );
                },
              ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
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
                      style: TextStyle(color: Colors.black),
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
