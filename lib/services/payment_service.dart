// ============================================================
// PaymentService — gateway payment initialization
// ============================================================
import 'package:namaki_plus/config/api_config.dart';
import 'package:namaki_plus/models/payment.dart';
import 'package:namaki_plus/services/api_client.dart';

class PaymentService {
  PaymentService._();
  static final PaymentService instance = PaymentService._();

  /// Initialize a payment for wallet top-up or an order/offer.
  ///
  /// [amount] is in Rial (minimum 1000).
  /// Pass [requestId] / [offerId] when paying for an order.
  Future<PaymentInitResponse> initPayment({
    required num amount,
    String? requestId,
    String? offerId,
    String? description,
  }) async {
    final res = await ApiClient.instance.post(
      ApiConfig.paymentsInit,
      body: {
        'amount': amount,
        if (requestId != null) 'request_id': requestId,
        if (offerId != null) 'offer_id': offerId,
        if (description != null) 'description': description,
      },
      retry: false,
    );
    return PaymentInitResponse.fromJson(res);
  }

  /// Wallet transaction history (last 100 transactions).
  Future<PaymentHistoryResponse> history() async {
    final res = await ApiClient.instance.get(ApiConfig.paymentsHistory);
    return PaymentHistoryResponse.fromJson(res);
  }

  /// Current wallet balance and recent transactions.
  Future<PaymentWallet> wallet() async {
    final res = await ApiClient.instance.get(ApiConfig.paymentsWallet);
    return PaymentWallet.fromJson(res);
  }
}
