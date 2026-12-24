import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'chat_screen.dart';
import 'request_detail_screen.dart';
import 'ticket_screen..dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().markAllRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final items = app.myNotifications();

    return Scaffold(
      appBar: AppBar(title: const Text('اعلان‌ها')),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_off_rounded,
              title: 'اعلانی ندارید',
              subtitle: 'اعلان‌های جدید اینجا نمایش داده می‌شوند.',
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, i) => _NotifTile(
                n: items[i],
                onTap: () => _openNotification(context, items[i]),
              ),
            ),
    );
  }

  void _openNotification(BuildContext context, AppNotification n) {
    final refId = n.refId?.trim() ?? '';
    if (refId.isEmpty) return;
    Widget? page;
    switch (n.type) {
      case 'chat':
        page = ChatScreen(requestId: refId, title: n.title);
        break;
      case 'ticket':
        page = TicketScreen(ticketId: refId, title: n.title);
        break;
      case 'offer':
        page = RequestDetailScreen(requestId: refId, editMode: false);
        break;
      case 'order':
        page = RequestDetailScreen(requestId: refId, editMode: false);
        break;
      default:
        return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page!));
  }
}

class _NotifTile extends StatelessWidget {
  final AppNotification n;
  final VoidCallback? onTap;
  const _NotifTile({required this.n, this.onTap});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color, bg;
    switch (n.type) {
      case 'success':
        icon = Icons.check_circle_rounded;
        color = AppColors.success;
        bg = AppColors.successSoft;
        break;
      case 'payment':
        icon = Icons.payments_rounded;
        color = AppColors.teal;
        bg = AppColors.tealSoft;
        break;
      case 'order':
        icon = Icons.receipt_long_rounded;
        color = AppColors.info;
        bg = AppColors.infoSoft;
        break;
      case 'warning':
        icon = Icons.warning_amber_rounded;
        color = AppColors.warning;
        bg = AppColors.warningSoft;
        break;
      default:
        icon = Icons.notifications_rounded;
        color = AppColors.primary;
        bg = AppColors.primarySoft;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n.title,
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    n.body,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _timeAgo(n.createdAt),
                    style: const TextStyle(
                      color: AppColors.textLight,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _timeAgo(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return '';
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'همین حالا';
    if (diff.inMinutes < 60) return '${faNum('${diff.inMinutes}')} دقیقه پیش';
    if (diff.inHours < 24) return '${faNum('${diff.inHours}')} ساعت پیش';
    return '${faNum('${diff.inDays}')} روز پیش';
  }
}
