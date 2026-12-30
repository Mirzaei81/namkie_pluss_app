// ============================================================
// ChatService — REST + Socket.IO bridge for buyer/seller chat
// REST: GET/POST /api/chat/:requestId  (paginated list + send)
// Realtime: via SocketService streams (chat:new / typing / read)
// ============================================================
import 'dart:async';

import 'package:namaki_plus/models/ticket.dart';

import '../config/api_config.dart';
import 'api_client.dart';
import 'error_reporter.dart';
import 'socket_service.dart';

class ChatMessage {
  final String id;
  final String requestId;
  final String fromUserId;
  final String? toUserId;
  final String text;
  final String? attachmentUrl;
  final bool isRead;
  final String? createdAt;

  ChatMessage({
    required this.id,
    required this.requestId,
    required this.fromUserId,
    this.toUserId,
    required this.text,
    this.attachmentUrl,
    this.isRead = false,
    this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: (j['id'] ?? '').toString(),
    requestId: (j['request_id'] ?? '').toString(),
    fromUserId: (j['from_user_id'] ?? j['from'] ?? '').toString(),
    toUserId: j['to_user_id']?.toString(),
    text: (j['text'] ?? '').toString(),
    attachmentUrl: j['attachment_url']?.toString(),
    isRead: (j['is_read'] == 1 || j['is_read'] == true),
    createdAt: j['created_at']?.toString(),
  );

  bool isMine(String? myUserId) => myUserId != null && fromUserId == myUserId;
}

class TicketMessage extends ChatMessage {
  final String ticketId;
  TicketMessage({
    required super.id,
    required super.requestId,
    required super.fromUserId,
    required super.attachmentUrl,
    required super.text,
    required this.ticketId,
    super.isRead,
    super.createdAt,
    super.toUserId,
  }) : super();
  factory TicketMessage.fromJson(Map<String, dynamic> j) => TicketMessage(
    id: (j['id'] ?? '').toString(),
    requestId: (j['request_id'] ?? '').toString(),
    fromUserId: (j['from_user_id'] ?? j['from'] ?? '').toString(),
    toUserId: j['to_user_id']?.toString(),
    text: (j['text'] ?? '').toString(),
    attachmentUrl: j['attachment_url']?.toString(),
    isRead: (j['is_read'] == 1 || j['is_read'] == true),
    createdAt: j['created_at']?.toString(),
    ticketId: (j['ticket_id'] ?? "").toString(),
  );
}

class ChatService {
  ChatService._();
  static final ChatService instance = ChatService._();

  /// Load full message history for a request (also marks as read server-side).
  Future<List<ChatMessage>> history(String requestId) async {
    final res = await ApiClient.instance.get('${ApiConfig.chatRoom}$requestId');
    final items = (res['items'] as List?) ?? const [];
    return items
        .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<TicketMessage>> ticketHistory(String ticketId) async {
    final res = await ApiClient.instance.get(
      '${ApiConfig.ticketchatRoom}$ticketId',
    );
    final items = (res['items'] as List?) ?? const [];
    return items
        .map((e) => TicketMessage.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Send a message via REST (works even when socket disconnected).
  Future<ChatMessage> sendRest(
    String requestId, {
    String? text,
    String? attachmentUrl,
  }) async {
    final res = await ApiClient.instance.post(
      '${ApiConfig.chatRoom}$requestId',
      body: {
        if (text != null) 'text': text,
        if (attachmentUrl != null) 'attachment_url': attachmentUrl,
      },
    );
    return ChatMessage(
      id: (res['id'] ?? '').toString(),
      requestId: requestId,
      fromUserId: '',
      text: text ?? '',
      attachmentUrl: attachmentUrl,
      isRead: false,
      createdAt: DateTime.now().toIso8601String(),
    );
  }

  /// Join a chat room (socket).
  void join(String requestId) {
    final s = SocketService.instance;
    if (!s.isConnected) s.connect();
    s.joinChat(requestId);
  }

  void leave(String requestId) => SocketService.instance.leaveChat(requestId);

  /// Send via socket (preferred, with REST fallback on error).
  Future<void> sendTicket(String ticketId, String text) async {
    await ApiClient.instance.post(
      '${ApiConfig.ticketchatRoom}$ticketId',
      body: {'text': text},
    );
  }

  /// Send via socket (preferred, with REST fallback on error).
  Future<void> send(String requestId, String text) async {
    final completer = Completer<void>();
    try {
      SocketService.instance.sendChat(
        requestId,
        text,
        ack: (resp) {
          if (!completer.isCompleted) completer.complete();
        },
      );
      await sendRest(requestId, text: text);
      completer.complete();
      // TODO: add websocket
      // Fallback timer — if socket doesn't ack within 4s, send via REST.
      // Future.delayed(const Duration(seconds: 4), () async {
      //   if (completer.isCompleted) return;
      //   try {
      //     await sendRest(requestId, text: text);
      //   } catch (_) {}
      //   if (!completer.isCompleted) completer.complete();
      // });
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'ChatService.send socket fallback',
      );
      await sendRest(requestId, text: text);
      if (!completer.isCompleted) completer.complete();
    }
    return completer.future;
  }

  void typing(String requestId, {bool typing = true}) =>
      SocketService.instance.sendTyping(requestId, typing: typing);

  void markRead(String requestId) =>
      SocketService.instance.markChatRead(requestId);

  /// Stream of new incoming messages (filter by requestId if needed).
  Stream<ChatMessage> messagesFor(String requestId) {
    return SocketService.instance.chatStream
        .where(
          (m) =>
              (m['request_id'] ?? m['requestId'] ?? '').toString() == requestId,
        )
        .map((m) => ChatMessage.fromJson(Map<String, dynamic>.from(m)));
  }
}
