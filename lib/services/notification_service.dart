// ============================================================
// NotificationService — notifications REST API
// ============================================================
import 'package:namaki_plus/config/api_config.dart';
import 'package:namaki_plus/models/models.dart';
import 'package:namaki_plus/services/api_client.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  /// 🔵 Get all notifications
  Future<List<AppNotification>> getNotifications() async {
    final res = await ApiClient.instance.get(ApiConfig.notificationsList);
    final raw =
        res['notifications'] ??
        res['notification'] ??
        res['items'] ??
        res['data'];
    final items = raw is List ? raw : const [];
    return items
        .map(
          (e) => AppNotification.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  /// 🟡 Mark all notifications as read
  Future<void> markAllRead() async {
    await ApiClient.instance.post(ApiConfig.notificationsRead, body: {});
  }
}
