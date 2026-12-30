import 'package:flutter/material.dart';
import 'package:namaki_plus/models/ticket.dart';
import 'package:namaki_plus/screens/ticket_screen.dart';
import 'package:namaki_plus/services/ticket_service.dart';

import '../services/api_client.dart';
import '../services/error_reporter.dart';
import '../theme/app_theme.dart';
import 'request_detail_screen.dart';

class TicketsListScreen extends StatefulWidget {
  const TicketsListScreen({super.key});

  @override
  State<TicketsListScreen> createState() => _TicketsListScreenState();
}

class _TicketsListScreenState extends State<TicketsListScreen> {
  List<Ticket> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      List<Ticket> list;
      list = await TicketService.instance.getTickets();
      setState(() {
        _items = list;
        _loading = false;
      });
    } on ApiException catch (e, stacktrace) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: stacktrace,
        context: 'TicketsListScreen: loadTickets',
      );
      print(stacktrace);
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (e, stacktrace) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: stacktrace,
        context: 'TicketsListScreen: loadTickets',
      );
      print(e);
      print(stacktrace);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'خطا در دریافت لیست';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تیکت ها'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(onRefresh: _load, child: _buildBody()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 80),
          const Icon(Icons.error_outline, size: 60, color: AppColors.textLight),
          const SizedBox(height: 16),
          Center(child: Text(_error!)),
          const SizedBox(height: 16),
          Center(
            child: ElevatedButton(
              onPressed: _load,
              child: const Text('تلاش مجدد'),
            ),
          ),
        ],
      );
    }
    if (_items.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 80),
          Icon(Icons.inbox, size: 80, color: AppColors.textLight),
          SizedBox(height: 16),
          Center(
            child: Text(
              'سفارشی یافت نشد',
              style: TextStyle(fontSize: 16, color: AppColors.textLight),
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final r = _items[i];
        return _RequestCard(
          item: r,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    TicketChatScreen(title: r.title, requestId: r.id),
              ),
            );
          },
        );
      },
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Ticket item;
  final VoidCallback onTap;
  const _RequestCard({required this.item, required this.onTap});

  Color _statusColor(String s) {
    switch (s) {
      case 'open':
      case 'resolved':
      case 'pending':
        return AppColors.warning;
      case 'accepted':
      case 'in_progress':
      case 'reserved':
        return AppColors.primary;
      case 'completed':
        return AppColors.success;
      case 'cancelled':
      case 'closed':
      case 'expired':
        return AppColors.error;
    }
    return AppColors.textLight;
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'open':
      case 'resolved':
      case 'pending':
        return 'در انتظار';
      case 'accepted':
        return 'پذیرفته شده';
      case 'reserved':
        return 'رزرو شده';
      case 'in_progress':
        return 'در حال انجام';
      case 'completed':
        return 'تکمیل شده';
      case 'closed':
        return "بسته شده";
      case 'cancelled':
        return 'لغو شده';
      case 'expired':
        return 'منقضی';
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                fit: FlexFit.loose,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor(
                          item.status,
                        ).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _statusLabel(item.status),
                        style: TextStyle(
                          color: _statusColor(item.status),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textLight,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                item.createdAt.toIso8601String().split('T').first,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
