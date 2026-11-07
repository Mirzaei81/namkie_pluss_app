import 'package:flutter/material.dart';
import 'package:namaki_plus/models/ticket.dart';
import 'package:namaki_plus/screens/ticket_screen..dart';
import 'package:namaki_plus/services/ticket_service.dart';
import 'package:namaki_plus/utils.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().loadTickets();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('پشتیبانی'),
        automaticallyImplyLeading: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newTicket(),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'تیکت جدید',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async => app.loadTickets(),
        child: app.ticketLoading
            ? Center(child: CircularProgressIndicator())
            : app.tickets.isEmpty
            ? EmptyState(
                icon: Icons.support_agent_rounded,
                title: 'تیکتی ندارید',
                subtitle: 'برای ارتباط با پشتیبانی، تیکت جدید ثبت کنید.',
                action: SizedBox(
                  width: 200,
                  child: GradientButton(
                    label: 'ثبت تیکت',
                    icon: Icons.add_rounded,
                    onPressed: () => _newTicket(),
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                itemCount: app.tickets.length,
                itemBuilder: (context, i) =>
                    _TicketCard(ticket: app.tickets[i]),
              ),
      ),
    );
  }

  void _newTicket() {
    final state = context.read<AppState>();
    makeTicket(context);
  }

  Widget _catChip(
    String v,
    String label,
    String selected,
    void Function(String) onTap,
  ) {
    final sel = selected == v;
    return GestureDetector(
      onTap: () => onTap(v),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: sel ? AppColors.primary : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: sel ? Colors.white : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  final Ticket ticket;
  const _TicketCard({required this.ticket});

  @override
  Widget build(BuildContext context) {
    Color color, bg;
    String label;
    switch (ticket.status) {
      case 'answered':
        label = 'پاسخ داده شد';
        color = AppColors.success;
        bg = AppColors.successSoft;
        break;
      case 'closed':
        label = 'بسته‌شده';
        color = AppColors.textMuted;
        bg = AppColors.bgAlt;
        break;
      default:
        label = 'در انتظار پاسخ';
        color = AppColors.warning;
        bg = AppColors.warningSoft;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => TicketScreen(ticketId: ticket.id)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    ticket.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Colors.black,
                    ),
                  ),
                ),
                StatusPill(label: label, color: color, bg: bg),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              ticket.description.isNotEmpty ? ticket.description : '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 13,
                  color: AppColors.textLight,
                ),
                const SizedBox(width: 4),
                Text(
                  '${faNum('${ticket.totalMessages}')} پیام',
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                Text(
                  '#${faNum(ticket.id.substring(ticket.id.length - 4))}',
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
