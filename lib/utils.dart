import 'package:flutter/material.dart';
import 'package:namaki_plus/models/ticket.dart';
import 'package:namaki_plus/state/app_state.dart';
import 'package:provider/provider.dart';
import 'package:namaki_plus/theme/app_theme.dart';
import 'package:namaki_plus/theme/widgets.dart';

extension IterableExtensions<T> on Iterable<T> {
  Iterable<R> mapIndexed<R>(R Function(int index, T item) f) sync* {
    int index = 0;
    for (final item in this) {
      yield f(index++, item);
    }
  }

  void forEachIndexed(void Function(int index, T item) f) {
    int index = 0;
    for (final item in this) {
      f(index++, item);
    }
  }
}

/// Represents a value that can be either Left or Right
sealed class Either<L, R> {
  const Either();

  bool get isLeft => this is Left<L, R>;
  bool get isRight => this is Right<L, R>;

  L? get left => isLeft ? (this as Left<L, R>).value : null;
  R? get right => isRight ? (this as Right<L, R>).value : null;

  T fold<T>(T Function(L left) leftFn, T Function(R right) rightFn);
}

/// Represents the left side (usually error or failure)
final class Left<L, R> extends Either<L, R> {
  final L value;
  const Left(this.value);

  @override
  T fold<T>(T Function(L left) leftFn, T Function(R right) rightFn) {
    return leftFn(value);
  }

  @override
  String toString() => 'Left($value)';
}

/// Represents the right side (usually success)
final class Right<L, R> extends Either<L, R> {
  final R value;
  const Right(this.value);

  @override
  T fold<T>(T Function(L left) leftFn, T Function(R right) rightFn) {
    return rightFn(value);
  }

  @override
  String toString() => 'Right($value)';
}

// Extension methods for convenience
extension EitherExtension<L, R> on Either<L, R> {
  void when({
    required void Function(L left) left,
    required void Function(R right) right,
  }) {
    fold(left, right);
  }

  Either<L, T> mapRight<T>(T Function(R right) fn) {
    return fold((left) => Left<L, T>(left), (right) => Right<L, T>(fn(right)));
  }

  Either<T, R> mapLeft<T>(T Function(L left) fn) {
    return fold((left) => Left<T, R>(fn(left)), (right) => Right<T, R>(right));
  }

  R getOrElse(R defaultValue) {
    return fold((_) => defaultValue, (right) => right);
  }

  R? getOrNull() {
    return fold((_) => null, (right) => right);
  }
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
        border: Border.all(color: sel ? AppColors.primary : AppColors.divider),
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

void makeTicket(
  BuildContext context, {
  Function(Ticket)? onSuccess,
  bool reportOnly = false,
  String initalsubject = "",
}) {
  final app = context.read<AppState>();
  const _label = TextStyle(
    fontWeight: FontWeight.w700,
    fontSize: 13,
    color: Colors.black,
  );
  final subject = TextEditingController(text: initalsubject);
  final message = TextEditingController();
  String category = 'other';
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Scaffold(
      backgroundColor: Colors.transparent,
      body: StatefulBuilder(
        builder: (ctx, setSt) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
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
                const Text('موضوع', style: _label),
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
                const Text('دسته‌بندی', style: _label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: reportOnly
                      ? [
                          _catChip(
                            'account',
                            'حساب کاربری',
                            category,
                            (v) => setSt(() => category = v),
                          ),
                        ]
                      : [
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
                const Text(
                  'پیام',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Colors.black,
                  ),
                ),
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "موضوع باید بیش از سه حرف و توضیحات بیش از ۵ حرف باشند",
                          ),
                          backgroundColor: AppColors.error,
                        ),
                      );
                      return;
                    }
                    Navigator.of(context).pop();
                    final ticket = await app.createTicket(
                      subject: subject.text.trim(),
                      category: category,
                      message: message.text.trim(),
                    );
                    onSuccess?.call(ticket);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تیکت با موفقیت ثبت شد ✅'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
