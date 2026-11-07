import 'package:namaki_plus/config/api_config.dart';

class Ticket {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String status;
  final String priority;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int totalMessages;

  Ticket({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.totalMessages,
    required this.createdAt,
    required this.updatedAt,
  });

  /// 🔄 From JSON (API → Dart)
  factory Ticket.fromJson(Map<String, dynamic> json) {
    return Ticket(
      id: json['id'],
      userId: json['user_id'],
      title: json['title'],
      description: json['description'],
      status: json['status'],
      totalMessages: ApiConfig.isSupabase
          ? json['total_messages'][0]['count']
          : json["total_messages"] ?? 0,
      priority: json['priority'] ?? "normal",
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  /// 🔄 To JSON (Dart → API)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'status': status,
      'priority': priority,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// 🧩 CopyWith (for updates)
  Ticket copyWith({String? status, String? priority, DateTime? updatedAt}) {
    return Ticket(
      id: id,
      userId: userId,
      title: title,
      description: description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      totalMessages: totalMessages,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
