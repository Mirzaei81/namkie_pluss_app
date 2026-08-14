import 'package:flutter/material.dart';
import 'package:namaki_plus/models/ticket.dart';
import 'package:namaki_plus/screens/ticket_screen..dart';
import 'package:namaki_plus/services/ticket_service.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();

  static const _label = TextStyle(
    fontWeight: FontWeight.w700,
    fontSize: 13,
    color: Colors.black,
  );
}

class _SupportScreenState extends State<SupportScreen> {
  List<Ticket> tickets = [];
  bool _loading = false;
  @override
  void initState() {
    _load();
    super.initState();
  }

  void _load() async {
    setState(() {
      _loading = true;
    });
    tickets = await TicketService.instance.getTickets();
    setState(() {
      _loading = false;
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
        onPressed: () => _newTicket(context, app),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'تیکت جدید',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : tickets.isEmpty
          ? EmptyState(
              icon: Icons.support_agent_rounded,
              title: 'تیکتی ندارید',
              subtitle: 'برای ارتباط با پشتیبانی، تیکت جدید ثبت کنید.',
              action: SizedBox(
                width: 200,
                child: GradientButton(
                  label: 'ثبت تیکت',
                  icon: Icons.add_rounded,
                  onPressed: () => _newTicket(context, app),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: tickets.length,
              itemBuilder: (context, i) => _TicketCard(ticket: tickets[i]),
            ),
    );
  }

  void _newTicket(BuildContext context, AppState app) {
    final subject = TextEditingController();
    final message = TextEditingController();
    String category = 'other';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'تیکت جدید',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              const Text('موضوع', style: SupportScreen._label),
              const SizedBox(height: 8),
              TextField(
                controller: subject,
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.black,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
                decoration: const InputDecoration(hintText: 'موضوع تیکت'),
              ),
              const SizedBox(height: 14),
              const Text('دسته‌بندی', style: SupportScreen._label),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _catChip(
                    'payment',
                    'پرداخت',
                    category,
                    (v) => setSt(() => category = v),
                  ),
                  _catChip(
                    'order',
                    'سفارش',
                    category,
                    (v) => setSt(() => category = v),
                  ),
                  _catChip(
                    'account',
                    'حساب کاربری',
                    category,
                    (v) => setSt(() => category = v),
                  ),
                  _catChip(
                    'other',
                    'سایر',
                    category,
                    (v) => setSt(() => category = v),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('پیام', style: SupportScreen._label),
              const SizedBox(height: 8),
              TextField(
                controller: message,
                maxLines: 4,
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.black,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
                decoration: const InputDecoration(
                  hintText: 'شرح کامل مشکل یا سوال شما...',
                ),
              ),
              const SizedBox(height: 20),
              GradientButton(
                label: 'ارسال تیکت',
                icon: Icons.send_rounded,
                onPressed: () async {
                  if (subject.text.trim().length < 3 ||
                      message.text.trim().length < 5) {
                    return;
                  }
                  Navigator.pop(ctx);
                  final ticket = await app.createTicket(
                    subject: subject.text.trim(),
                    category: category,
                    message: message.text.trim(),
                  );
                  tickets.add(ticket);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تیکت با موفقیت ثبت شد ✅'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                  _load();
                },
              ),
            ],
          ),
        ),
      ),
    );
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
