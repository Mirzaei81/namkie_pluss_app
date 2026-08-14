// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';

// import '../models/models.dart';
// import '../state/app_state.dart';
// import '../theme/app_theme.dart';

// class TicketDetailScreen extends StatefulWidget {
//   final String ticketId;
//   const TicketDetailScreen({super.key, required this.ticketId});

//   @override
//   State<TicketDetailScreen> createState() => _TicketDetailScreenState();
// }

// class _TicketDetailScreenState extends State<TicketDetailScreen> {
//   final _ctrl = TextEditingController();

//   @override
//   void dispose() {
//     _ctrl.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final app = context.watch<AppState>();
//     Ticket? t;
//     try {
//       t = app.store.tickets.firstWhere((e) => e.id == widget.ticketId);
//     } catch (_) {
//       t = null;
//     }
//     if (t == null) {
//       return Scaffold(
//         appBar: AppBar(title: const Text('تیکت')),
//         body: const Center(child: Text('تیکت یافت نشد')),
//       );
//     }
//     final ticket = t;
//     final closed = ticket.status == 'closed';

//     return Scaffold(
//       appBar: AppBar(title: Text(ticket.subject)),
//       body: Column(
//         children: [
//           Expanded(
//             child: ListView(
//               padding: const EdgeInsets.all(16),
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: AppColors.infoSoft,
//                     borderRadius: BorderRadius.circular(AppRadius.sm),
//                   ),
//                   child: Row(
//                     children: [
//                       const Icon(
//                         Icons.info_outline_rounded,
//                         size: 16,
//                         color: AppColors.info,
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Text(
//                           'دسته: ${_catLabel(ticket.category)} • وضعیت: ${_statusLabel(ticket.status)}',
//                           style: const TextStyle(fontSize: 12),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 ...ticket.messages.map((m) => _bubble(m)),
//               ],
//             ),
//           ),
//           if (!closed)
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: const BoxDecoration(
//                 color: Colors.white,
//                 border: Border(top: BorderSide(color: AppColors.divider)),
//               ),
//               child: SafeArea(
//                 top: false,
//                 child: Row(
//                   children: [
//                     Expanded(
//                       child: TextField(
//                         controller: _ctrl,
//                         style: const TextStyle(
//                           fontSize: 18,
//                           color: Colors.black,
//                           fontWeight: FontWeight.w700,
//                           letterSpacing: 1.5,
//                         ),
//                         decoration: const InputDecoration(
//                           hintText: 'پاسخ خود را بنویسید...',
//                           contentPadding: EdgeInsets.symmetric(
//                             horizontal: 16,
//                             vertical: 12,
//                           ),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(width: 8),
//                     GestureDetector(
//                       onTap: () async {
//                         if (_ctrl.text.trim().isEmpty) return;
//                         await app.replyTicket(ticket, _ctrl.text.trim());
//                         _ctrl.clear();
//                       },
//                       child: Container(
//                         width: 48,
//                         height: 48,
//                         decoration: BoxDecoration(
//                           gradient: AppColors.heroGradient,
//                           borderRadius: BorderRadius.circular(14),
//                         ),
//                         child: const Icon(
//                           Icons.send_rounded,
//                           color: Colors.white,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             )
//           else
//             Container(
//               width: double.infinity,
//               padding: const EdgeInsets.all(16),
//               color: AppColors.bgAlt,
//               child: const Text(
//                 'این تیکت بسته شده است.',
//                 textAlign: TextAlign.center,
//                 style: TextStyle(color: AppColors.textMuted),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   Widget _bubble(TicketMessage m) {
//     final isUser = m.sender == 'user';
//     return Align(
//       alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
//       child: Container(
//         margin: const EdgeInsets.only(bottom: 12),
//         padding: const EdgeInsets.all(12),
//         constraints: const BoxConstraints(maxWidth: 280),
//         decoration: BoxDecoration(
//           color: isUser ? AppColors.primary : Colors.white,
//           borderRadius: BorderRadius.circular(AppRadius.md).copyWith(
//             bottomRight: isUser ? const Radius.circular(4) : null,
//             bottomLeft: !isUser ? const Radius.circular(4) : null,
//           ),
//           boxShadow: isUser ? null : AppShadows.sm,
//         ),
//         child: Column(
//           crossAxisAlignment: isUser
//               ? CrossAxisAlignment.end
//               : CrossAxisAlignment.start,
//           children: [
//             Text(
//               isUser ? 'شما' : 'پشتیبانی نمکی پلاس',
//               style: TextStyle(
//                 fontSize: 10.5,
//                 fontWeight: FontWeight.w700,
//                 color: isUser ? Colors.white70 : AppColors.primary,
//               ),
//             ),
//             const SizedBox(height: 4),
//             Text(
//               m.text,
//               style: TextStyle(
//                 fontSize: 13,
//                 height: 1.6,
//                 color: isUser ? Colors.white : AppColors.text,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   String _catLabel(String c) {
//     switch (c) {
//       case 'payment':
//         return 'پرداخت';
//       case 'order':
//         return 'سفارش';
//       case 'account':
//         return 'حساب کاربری';
//       default:
//         return 'سایر';
//     }
//   }

//   String _statusLabel(String s) {
//     switch (s) {
//       case 'answered':
//         return 'پاسخ داده شد';
//       case 'closed':
//         return 'بسته‌شده';
//       default:
//         return 'در انتظار پاسخ';
//     }
//   }
// }
