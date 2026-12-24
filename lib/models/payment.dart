// ============================================================
// Payment models
// ============================================================

/// Response returned by `POST /api/payments/init`.
///
/// Backend shape:
/// ```json
/// {
///   "ok": true,
///   "id": "pay_...",
///   "payUrl": "https://gateway.zibal.ir/start/...",
///   "dryRun": false
/// }
/// ```
/// Some gateway flows also include `authority`.
class PaymentInitResponse {
  final bool ok;
  final String id;
  final String? payUrl;
  final String? authority;
  final bool dryRun;
  final String? message;
  final String? error;

  const PaymentInitResponse({
    required this.ok,
    required this.id,
    this.payUrl,
    this.authority,
    this.dryRun = false,
    this.message,
    this.error,
  });

  bool get hasPayUrl => payUrl != null && payUrl!.isNotEmpty;

  factory PaymentInitResponse.fromJson(Map<String, dynamic> j) =>
      PaymentInitResponse(
        ok: j['ok'] == true,
        id: (j['id'] ?? '').toString(),
        payUrl: j['payUrl']?.toString(),
        authority: j['authority']?.toString(),
        dryRun: j['dryRun'] == true,
        message: j['message']?.toString(),
        error: j['error']?.toString(),
      );

  Map<String, dynamic> toJson() => {
    'ok': ok,
    'id': id,
    'payUrl': payUrl,
    'authority': authority,
    'dryRun': dryRun,
    if (message != null) 'message': message,
    if (error != null) 'error': error,
  };
}

/// A single wallet transaction returned by the payment API.
class PaymentTransaction {
  final String id;
  final String userId;
  final String type; // deposit | withdrawal | order_credit | commission | refund | adjust
  final num amount;
  final num? balanceAfter;
  final String? refType; // request | payment | manual
  final String? refId;
  final String? description;
  final String? createdAt;

  const PaymentTransaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    this.balanceAfter,
    this.refType,
    this.refId,
    this.description,
    this.createdAt,
  });

  bool get isCredit => amount >= 0;

  factory PaymentTransaction.fromJson(Map<String, dynamic> j) =>
      PaymentTransaction(
        id: (j['id'] ?? '').toString(),
        userId: (j['user_id'] ?? '').toString(),
        type: (j['type'] ?? '').toString(),
        amount: _parseNum(j['amount']) ?? 0,
        balanceAfter: _parseNum(j['balance_after']),
        refType: j['ref_type']?.toString(),
        refId: j['ref_id']?.toString(),
        description: j['description']?.toString(),
        createdAt: j['created_at']?.toString(),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'type': type,
    'amount': amount,
    'balance_after': balanceAfter,
    'ref_type': refType,
    'ref_id': refId,
    'description': description,
    'created_at': createdAt,
  };
}

/// Response returned by `GET /api/payments/history`.
class PaymentHistoryResponse {
  final bool ok;
  final List<PaymentTransaction> items;

  const PaymentHistoryResponse({required this.ok, this.items = const []});

  factory PaymentHistoryResponse.fromJson(Map<String, dynamic> j) =>
      PaymentHistoryResponse(
        ok: j['ok'] == true,
        items: _parseTransactions(j['items'] ?? j['transactions']),
      );

  Map<String, dynamic> toJson() => {
    'ok': ok,
    'items': items.map((e) => e.toJson()).toList(),
  };
}

/// Response returned by `GET /api/payments/wallet`.
class PaymentWallet {
  final bool ok;
  final num balance;
  final List<PaymentTransaction> transactions;

  const PaymentWallet({
    required this.ok,
    this.balance = 0,
    this.transactions = const [],
  });

  factory PaymentWallet.fromJson(Map<String, dynamic> j) => PaymentWallet(
    ok: j['ok'] == true,
    balance: _parseNum(j['balance']) ?? 0,
    transactions: _parseTransactions(j['transactions'] ?? j['items']),
  );

  Map<String, dynamic> toJson() => {
    'ok': ok,
    'balance': balance,
    'transactions': transactions.map((e) => e.toJson()).toList(),
  };
}

List<PaymentTransaction> _parseTransactions(dynamic raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((e) => PaymentTransaction.fromJson(Map<String, dynamic>.from(e)))
      .toList();
}

num? _parseNum(dynamic value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value);
  return null;
}
