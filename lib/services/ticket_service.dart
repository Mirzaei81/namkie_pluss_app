import 'dart:convert';
import 'package:namaki_plus/config/api_config.dart';
import 'package:namaki_plus/models/ticket.dart';
import 'package:namaki_plus/services/api_client.dart';
import 'package:namaki_plus/services/chat_service.dart';

class TicketService {
  TicketService._();
  static final TicketService instance = TicketService._();

  /// 🟢 Create Ticket
  Future<Ticket> createTicket({
    required String title,
    required String description,
  }) async {
    final res = await ApiClient.instance.post(
      ApiConfig.ticket,
      body: {'title': title, 'description': description},
      retry: false,
    );
    return Ticket.fromJson(res["ticket"] as Map<String, dynamic>);
  }

  /// 🔵 Get all user tickets
  Future<List<Ticket>> getTickets() async {
    final response = await ApiClient.instance.get(ApiConfig.ticket);

    return (response["ticket"] as List).map((e) => Ticket.fromJson(e)).toList();
  }

  Future<ChatMessage> send(
    String requestId,
    String text, {
    String? attachmentUrl,
  }) async {
    final res = await ApiClient.instance.post(
      '${ApiConfig.ticketchatRoom}$requestId',
      body: {
        'text': text,
        if (attachmentUrl != null) 'attachment_url': attachmentUrl,
      },
    );
    return ChatMessage(
      id: (res['id'] ?? '').toString(),
      requestId: requestId,
      fromUserId: res['user_id'],
      text: text ?? '',
      attachmentUrl: attachmentUrl,
      isRead: false,
      createdAt: DateTime.now().toIso8601String(),
    );
  }

  /// 🟡 Update status / priority
  Future<Ticket> updateTicket({
    required String ticketId,
    String? status,
    String? priority,
  }) async {
    final response = await ApiClient.instance.patch(
      ApiConfig.ticket + ticketId,
      body: jsonEncode({
        if (status != null) 'status': status,
        if (priority != null) 'priority': priority,
      }),
    );

    return Ticket.fromJson(response);
  }

  /// 🔴 Delete ticket
  Future<void> deleteTicket(String ticketId) async {
    await ApiClient.instance.delete(ApiConfig.ticket);
  }
}
