import 'package:flutter/foundation.dart';
import 'package:namaki_plus/models/user.dart';
import 'package:namaki_plus/services/api_client.dart';
import '../models/models.dart';
import '../services/local_store.dart';
import '../models/category.dart' as cat;
import '../config/api_config.dart';

var store = LocalStore();

class AppState extends ChangeNotifier {
  AppUser? get user => store.currentUser;
  bool get isLoggedIn => store.currentUser != null;
  bool get isBuyer => user?.role == 'buyer';

  List<cat.Category> categories = [];

  Future<void> bootstrap() async {
    await store.autoConfirmOverdue();
    notifyListeners();
  }

  Future<void> loadCategories() async {
    try {
      final res = await ApiClient.instance.get(ApiConfig.publicCategories);
      final items = (res['items'] as List?) ?? const [];
      final subitem = (res["subcategories"] as List?) ?? const [];
      categories = items
          .map(
            (e) => cat.Category.fromJson(
              e as Map<String, dynamic>,
              subitem as List<Map<String, dynamic>>,
            ),
          )
          .toList();
      notifyListeners();
    } catch (_) {
      /* ignore */
    }
  }

  Future<AppUser> login({required User user}) async {
    final u = await store.loginOrRegister(
      phone: user.phone,
      name: user.name,
      role: user.role,
    );
    notifyListeners();
    return u;
  }

  Future<void> logout() async {
    await store.logout();
    notifyListeners();
  }

  Future<void> refresh() async {
    await store.autoConfirmOverdue();
    notifyListeners();
  }

  void touch() => notifyListeners();

  // requests
  List<CollectionRequest> get market => store.openMarket();
  List<CollectionRequest> get activeRequests => store.activeRequests();
  List<CollectionRequest> mySellRequests() =>
      user == null ? [] : store.requestsBySeller(user!.id);

  Future<void> createRequest(CollectionRequest r) async {
    await store.createRequest(r);
    notifyListeners();
  }

  // orders
  List<Order> myOrders() => user == null ? [] : store.ordersForUser(user!.id);

  Future<Order> placeOffer(CollectionRequest req) async {
    final o = await store.placeOffer(req, user!);
    notifyListeners();
    return o;
  }

  Future<void> approveOrder(Order o) async {
    await store.approveOrder(o);
    notifyListeners();
  }

  Future<void> rejectOrder(Order o) async {
    await store.rejectOrder(o);
    notifyListeners();
  }

  Future<void> payOrder(Order o) async {
    await store.payOrder(o);
    notifyListeners();
  }

  Future<void> markDelivered(Order o) async {
    await store.markDelivered(o);
    notifyListeners();
  }

  Future<void> confirmReceipt(Order o) async {
    await store.confirmReceipt(o);
    notifyListeners();
  }

  Future<Ticket> reportProblem(Order o, String reason) async {
    final t = await store.reportProblem(o, reason, user!);
    notifyListeners();
    return t;
  }

  Future<void> rate(Order o, int stars, String comment) async {
    await store.rate(o, user!, stars, comment);
    notifyListeners();
  }

  // verification
  Future<void> verifySeller({
    required String name,
    required String nationalId,
    required String address,
  }) async {
    await store.verifySeller(
      userId: user!.id,
      name: name,
      nationalId: nationalId,
      address: address,
    );
    notifyListeners();
  }

  // notifications
  List<AppNotification> myNotifications() =>
      user == null ? [] : store.notificationsFor(user!.id);
  int get unread => user == null ? 0 : store.unreadCount(user!.id);
  Future<void> markAllRead() async {
    if (user != null) await store.markAllRead(user!.id);
    notifyListeners();
  }

  // tickets
  List<Ticket> myTickets() =>
      user == null ? [] : store.ticketsForUser(user!.id);
  Future<Ticket> createTicket({
    required String subject,
    required String category,
    required String message,
  }) async {
    final t = await store.createTicket(
      user: user!,
      subject: subject,
      category: category,
      firstMessage: message,
    );
    notifyListeners();
    return t;
  }

  Future<void> replyTicket(Ticket t, String text) async {
    await store.replyTicket(t, 'user', text);
    notifyListeners();
  }

  // wallet
  List<WalletTx> myWalletTxs() =>
      user == null ? [] : store.walletTxsForUser(user!.id);

  Future<void> requestWithdrawal({
    required String fullName,
    required String nationalId,
    required String iban,
    required num amount,
  }) async {
    await store.requestWithdrawal(
      user: user!,
      fullName: fullName,
      nationalId: nationalId,
      iban: iban,
      amount: amount,
    );
    notifyListeners();
  }

  Future<void> updateProfile({
    String? name,
    String? address,
    String? nationalId,
  }) async {
    final u = user!;
    if (name != null && name.isNotEmpty) u.name = name;
    if (address != null) u.address = address;
    if (nationalId != null) u.nationalId = nationalId;
    await store.updateUser(u);
    notifyListeners();
  }

  // ratings
  List<Rating> ratingsForMe() =>
      user == null ? [] : store.ratingsForUser(user!.id);
}
