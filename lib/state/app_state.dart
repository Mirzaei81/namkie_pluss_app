import 'package:flutter/material.dart';
import 'package:namaki_plus/models/payment.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:namaki_plus/models/ticket.dart';
import 'package:namaki_plus/models/user.dart';
import 'package:namaki_plus/services/api_client.dart';
import 'package:namaki_plus/services/error_reporter.dart';
import 'package:namaki_plus/services/chat_service.dart';
import 'package:namaki_plus/services/payment_service.dart';
import 'package:namaki_plus/services/ticket_service.dart';
import '../models/models.dart';
import '../services/local_store.dart';
import '../models/category.dart' as cat;
import '../config/api_config.dart';
import '../services/requests_service.dart';
import '../theme/app_theme.dart';

final GlobalKey<ScaffoldMessengerState> appScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class AppState extends ChangeNotifier {
  final LocalStore store = LocalStore();
  AppUser? get user => store.currentUser;
  bool get isLoggedIn => store.currentUser != null;
  bool get isBuyer => user?.role == 'buyer';
  bool reqLoaded = false;
  bool mineLoaded = false;
  bool ticketLoading = false;

  List<cat.Category> categories = [];
  List<RecycleRequest> req = [];
  List<RecycleRequest> mine = [];
  List<Ticket> tickets = [];
  num balance = 0;
  List<PaymentTransaction> walletTransactions = [];
  bool walletLoaded = false;

  void _showServerConnectionError() {
    final messenger = appScaffoldMessengerKey.currentState;
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('خطا در اتصال به سرور اینترنت خود را برسی کنید'),
        backgroundColor: AppColors.error,
      ),
    );
  }

  Future<void> bootstrap() async {
    try {
      await loadCategories();
      await store.init();
      await store.autoConfirmOverdue();
      if (isLoggedIn) {
        await loadWallet();
      }
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'AppState.bootstrap',
      );
    }
    notifyListeners();
  }

  Future<void> loadWallet() async {
    try {
      final wallet = await PaymentService.instance.wallet();
      balance = wallet.balance;
      walletTransactions = wallet.transactions;
      walletLoaded = true;
      notifyListeners();
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'AppState.loadWallet',
      );
      debugPrint('loadWallet failed: $e\n$s');
      _showServerConnectionError();
    }
  }

  Future<void> loadCategories() async {
    try {
      final res = await ApiClient.instance.get(ApiConfig.publicCategories);
      final items = (res['items'] as List?) ?? const [];
      final subitem = (res["subcategories"] as List?) ?? const [];
      categories = items
          .map((e) => cat.Category.fromJson(e as Map<String, dynamic>, subitem))
          .toList();
      print("categories are ${categories.toString()}");
      notifyListeners();
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'AppState.loadCategories',
      );
      debugPrint('loadCategories failed: $e\n$s');
      _showServerConnectionError();
    }
  }

  Future<void> updateRequest(RecycleRequest r) async {
    final index = req.indexWhere((i) => i.id == r.id);
    if (index != -1) {
      req[index] = r;
      notifyListeners();
    }
  }

  Future<void> loadMineRequests() async {
    try {
      var reqs = await RequestsService.instance.list();
      mine = reqs;
      mineLoaded = true;
      notifyListeners();
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'AppState.loadMineRequests',
      );
      debugPrint('loadMineRequests failed: $e\n$s');
      _showServerConnectionError();
    }
  }

  Future<void> loadAllRequests() async {
    try {
      var reqs = await RequestsService.instance.list(all: isBuyer);
      req = reqs;
      reqLoaded = true;
      notifyListeners();
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'AppState.loadAllRequests',
      );
      debugPrint('loadAllRequests failed: $e\n$s');
      _showServerConnectionError();
    }
  }

  Future<AppUser> login({required User user}) async {
    final u = await store.loginOrRegister(
      id: user.id,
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
    await loadMineRequests();
    await loadAllRequests();
    await loadWallet();
    notifyListeners();
  }

  void touch() => notifyListeners();

  // requests
  List<RecycleRequest> get market => req;
  List<RecycleRequest> get activeRequests =>
      req.where((r) => r.status == "pending").toList();
  List<RecycleRequest> mySellRequests() => user == null ? [] : req;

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

  Future<void> approveOrder(o) async {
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

  void reportProblem(Order o, String reason) async {
    store.reportProblem(o, reason, user!);
    notifyListeners();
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
    ticketLoading = true;
    notifyListeners();
    final ticket = await TicketService.instance.createTicket(
      title: subject,
      description: message,
    );
    ticketLoading = false;
    tickets.add(ticket);
    notifyListeners();
    return ticket;
  }

  Future<void> replyTicket(Ticket t, String text) async {
    await ChatService.instance.sendTicket(t.id, text);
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

  void removeRequest(String i) {
    req.removeWhere((o) => o.id == i);
    mine.removeWhere((o) => o.id == i);
    notifyListeners();
  }

  void newRequest(RecycleRequest? recycleRequest) {
    if (recycleRequest == null) return;
    mine.add(recycleRequest);
    req.add(recycleRequest);
    notifyListeners();
  }

  void addMine(RecycleRequest req) {
    mine.add(req);
    notifyListeners();
  }

  Future<void> loadTickets() async {
    ticketLoading = true;
    notifyListeners();
    try {
      final res = await TicketService.instance.getTickets();
      tickets = res;
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'AppState.loadTickets',
      );
      debugPrint('loadTickets failed: $e\n$s');
      _showServerConnectionError();
    } finally {
      ticketLoading = false;
      notifyListeners();
    }
  }
}
