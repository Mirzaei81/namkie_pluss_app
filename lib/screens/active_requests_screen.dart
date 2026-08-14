import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:namaki_plus/utils.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'request_detail_screen.dart';

class ActiveRequestsScreen extends StatelessWidget {
  const ActiveRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final items = app.activeRequests;

    return Scaffold(
      appBar: AppBar(title: const Text('درخواست‌های فعال')),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.bolt_rounded,
              title: 'درخواست فعالی نیست',
              subtitle: 'در حال حاضر درخواست فعالی در سیستم ثبت نشده است.',
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => app.refresh(),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                itemBuilder: (context, i) => _Card(req: items[i]!),
              ),
            ),
    );
  }
}

class _Card extends StatelessWidget {
  final RecycleRequest req;
  const _Card({required this.req});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RequestDetailScreen(requestId: req.id),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  req.items.first.categoryIcon,
                  style: GoogleFonts.notoColorEmoji(fontSize: 24),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${req.items.first.categoryName} • ${req.items.first.subCategoryName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      StatusPill(
                        label: req.status == 'open' ? 'باز' : 'رزرو',
                        color: req.status == 'open'
                            ? AppColors.success
                            : AppColors.warning,
                        bg: req.status == 'open'
                            ? AppColors.successSoft
                            : AppColors.warningSoft,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${faNum((req.estimatedWeight ?? 0).toString())} کیلو  • ${(req.estimatedPrice ?? 0) == 0 ? "ناشاخته" : formatPrice(req.estimatedPrice ?? 0)} تومان',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 13,
                        color: AppColors.textLight,
                      ),
                      const SizedBox(width: 3),
                      ...req.address.mapIndexed(_locationCard),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _locationCard(int idx, String address) {
    return Column(
      children: [
        Text(address, style: const TextStyle(fontSize: 13.5, height: 1.7)),
        if (req!.latitude.isNotEmpty && req!.longitude.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.bgAlt,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.my_location_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'مختصات: ${faNum((req!.latitude.elementAtOrNull(idx) ?? 0).toStringAsFixed(4))}، ${faNum((req!.longitude.elementAtOrNull(idx) ?? 0).toStringAsFixed(4))}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
