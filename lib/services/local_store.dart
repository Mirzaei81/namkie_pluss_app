// ============================================================
// نمکی پلاس — Local Backend (persistent, SharedPreferences)
// Simulates a full backend: users, requests, orders, wallet,
// tickets, withdrawals, ratings, notifications + admin control.
// ============================================================
import 'dart:convert';
import 'package:namaki_plus/models/ticket.dart';
import 'package:namaki_plus/services/error_reporter.dart';
import 'package:namaki_plus/services/notification_service.dart';
import 'package:namaki_plus/services/ticket_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/category.dart' as c;
import '../models/models.dart';

class LocalStore {
  LocalStore._internal();
  static final LocalStore instance = LocalStore._internal();
  factory LocalStore() => instance;

  SharedPreferences? _prefs;

  // in-memory cache
  List<AppUser> users = [];
  List<CollectionRequest> requests = [];
  List<Order> orders = [];
  List<AppNotification> notifications = [];
  List<Ticket> tickets = [];
  List<Withdrawal> withdrawals = [];
  List<WalletTx> walletTxs = [];
  List<Rating> ratings = [];
  List<c.Category> categories = [];

  String? currentUserId;

  static const _kUsers = 'np_users';
  static const _kRequests = 'np_requests';
  static const _kOrders = 'np_orders';
  static const _kNotifs = 'np_notifs';
  static const _kTickets = 'np_tickets';
  static const _kWithdrawals = 'np_withdrawals';
  static const _kWalletTx = 'np_wallettx';
  static const _kRatings = 'np_ratings';
  static const _kCategories = 'np_categories';
  static const _kMapCall = 'np_map_calls';
  static const _kCurrentUser = 'np_current_user';
  static const _kSeeded = 'np_seeded_v3';

  c.Category categoryById(String id) =>
      categories.firstWhere((c) => c.id == id, orElse: () => categories.first);

  // -------- init --------
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    currentUserId = _prefs!.getString(_kCurrentUser);
    await _loadAll();
  }

  Future<void> _loadAll() async {
    users = _read(_kUsers, (j) => AppUser.fromJson(j));
    requests = _read(_kRequests, (j) => CollectionRequest.fromJson(j));
    orders = _read(_kOrders, (j) => Order.fromJson(j));
    notifications = _read(_kNotifs, (j) => AppNotification.fromJson(j));
    tickets = _read(_kTickets, (j) => Ticket.fromJson(j));
    withdrawals = _read(_kWithdrawals, (j) => Withdrawal.fromJson(j));
    walletTxs = _read(_kWalletTx, (j) => WalletTx.fromJson(j));
    ratings = _read(_kRatings, (j) => Rating.fromJson(j));
    categories = _read(
      _kCategories,
      (j) => c.Category.fromJson(j, j["subcats"]),
    );
    try {
      final remote = await NotificationService.instance.getNotifications();
      notifications = remote.map((n) {
        if (n.userId.isEmpty && currentUserId != null) {
          n.userId = currentUserId!;
        }
        return n;
      }).toList();
      await _save(_kNotifs, notifications);
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'LocalStore._loadAll notifications',
      );
      // Keep locally cached notifications when the server is unreachable.
    }
  }

  List<T> _read<T>(String key, T Function(Map<String, dynamic>) f) {
    final raw = _prefs!.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => f(e as Map<String, dynamic>)).toList();
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'LocalStore._read($key)',
      );
      return [];
    }
  }

  Future<void> _save(String key, List items) async {
    await _prefs!.setString(
      key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> saveCategories(List items) async {
    await _save(_kCategories, items);
  }

  Future<void> _persist() async {
    await _save(_kUsers, users);
    await _save(_kRequests, requests);
    await _save(_kOrders, orders);
    await _save(_kNotifs, notifications);
    await _save(_kTickets, tickets);
    await _save(_kWithdrawals, withdrawals);
    await _save(_kWalletTx, walletTxs);
    await _save(_kRatings, ratings);
    await _prefs!.setBool(_kSeeded, true);
  }

  String _id() =>
      DateTime.now().microsecondsSinceEpoch.toString() +
      (1000 + (users.length + requests.length + orders.length)).toString();

  // -------- Auth --------
  AppUser? get currentUser {
    if (currentUserId == null) return null;
    try {
      return users.firstWhere((u) => u.id == currentUserId);
    } catch (_) {
      return null;
    }
  }

  DateTime get earliestMapCall {
    return DateTime.fromMillisecondsSinceEpoch(
      int.tryParse((_prefs!.getString(_kMapCall) ?? "").split(",").last) ?? 0,
    );
  }

  int get mapCalls {
    return (_prefs!.getString(_kMapCall) ?? "").split(',').length;
  }

  void rmMapCall() {
    if (mapCalls == 0) return;
    var dateTimes = (_prefs!.getString(_kMapCall) ?? "").split(',');
    var remaining = dateTimes.sublist(0, dateTimes.length - 1).join(",");
    _prefs!.setString(_kMapCall, remaining);
  }

  void addMapCall() {
    var dateTimes = _prefs!.getString(_kMapCall) ?? "";
    _prefs!.setString(
      _kMapCall,
      "${DateTime.now().millisecondsSinceEpoch},$dateTimes",
    );
  }

  AppUser? findByPhone(String phone) {
    try {
      return users.firstWhere((u) => u.phone == phone);
    } catch (_) {
      return null;
    }
  }

  Future<AppUser> loginOrRegister({
    required String id,
    required String phone,
    required String name,
    required String role,
  }) async {
    var u = findByPhone(phone);
    if (u == null) {
      u = AppUser(id: id, phone: phone, name: name, role: role);
      users.add(u);
    } else {
      u.id = id;
      u.name = name;
      u.role = role;
    }
    currentUserId = u.id;
    await _prefs?.setString(_kCurrentUser, u.id);
    await _persist();
    return u;
  }

  Future<void> logout() async {
    currentUserId = null;
    await _prefs!.remove(_kCurrentUser);
  }

  Future<void> updateUser(AppUser u) async {
    final idx = users!.indexWhere((e) => e.id == u.id);
    if (idx >= 0) users[idx] = u;
    await _persist();
  }

  AppUser? userById(String id) {
    try {
      return users.firstWhere((u) => u.id == id);
    } catch (_) {
      return null;
    }
  }

  // -------- Verification --------
  Future<void> verifySeller({
    required String userId,
    required String name,
    required String nationalId,
    required String address,
  }) async {
    final u = userById(userId);
    if (u == null) return;
    u.name = name;
    u.nationalId = nationalId;
    u.address = address;
    u.isVerified = true;
    await _persist();
    await addNotification(
      userId,
      'احراز هویت تأیید شد ✅',
      'حساب فروشندگی شما با موفقیت تأیید شد.',
      type: 'success',
    );
  }

  // -------- Requests --------
  Future<CollectionRequest> createRequest(CollectionRequest r) async {
    requests.insert(0, r);
    await _persist();
    return r;
  }

  List<CollectionRequest> openMarket() =>
      requests.where((r) => r.status == 'open').toList();

  List<CollectionRequest> requestsBySeller(String sellerId) =>
      requests.where((r) => r.sellerId == sellerId).toList();

  List<CollectionRequest> activeRequests() => requests
      .where((r) => r.status == 'open' || r.status == 'reserved')
      .toList();

  CollectionRequest? requestById(String id) {
    try {
      return requests.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }

  // -------- Order lifecycle --------
  // Buyer places an offer on an open request
  Future<Order> placeOffer(CollectionRequest req, AppUser buyer) async {
    final o = Order(
      id: _id(),
      requestId: req.id,
      sellerId: req.sellerId,
      sellerName: req.sellerName,
      buyerId: buyer.id,
      buyerName: buyer.name,
      categoryName: req.categoryName,
      categoryEmoji: req.categoryEmoji,
      amount: req.totalPrice,
      weight: req.weight,
      unit: req.unit,
      address: req.address,
      status: 'pending_seller',
    );
    orders.insert(0, o);
    req.status = 'reserved';
    req.buyerId = buyer.id;
    req.buyerName = buyer.name;
    req.offerId = o.id;
    await _persist();
    await addNotification(
      req.sellerId,
      'درخواست خرید جدید 🛒',
      '${buyer.name} برای آگهی «${req.categoryName}» شما درخواست خرید ثبت کرد.',
      type: 'order',
    );
    return o;
  }

  // Seller approves
  Future<void> approveOrder(Order o) async {
    o.status = 'approved';
    o.approvedAt = DateTime.now().toIso8601String();
    final req = requestById(o.requestId);
    if (req != null) req.status = 'approved';
    await _persist();
    await addNotification(
      o.buyerId,
      'درخواست شما تأیید شد ✅',
      'فروشنده درخواست «${o.categoryName}» را تأیید کرد. لطفاً مبلغ ${o.amount.toStringAsFixed(0)} ریال را پرداخت کنید.',
      type: 'payment',
    );
  }

  // Seller rejects
  Future<void> rejectOrder(Order o) async {
    o.status = 'rejected';
    final req = requestById(o.requestId);
    if (req != null) {
      req.status = 'open';
      req.buyerId = null;
      req.buyerName = null;
      req.offerId = null;
    }
    await _persist();
    await addNotification(
      o.buyerId,
      'درخواست رد شد',
      'فروشنده درخواست «${o.categoryName}» را رد کرد.',
      type: 'warning',
    );
  }

  // Buyer pays (held in escrow conceptually)
  Future<void> payOrder(Order o) async {
    o.status = 'paid';
    o.paidAt = DateTime.now().toIso8601String();
    final req = requestById(o.requestId);
    if (req != null) req.status = 'paid';
    // record buyer wallet outflow as a transaction (escrow)
    walletTxs.insert(
      0,
      WalletTx(
        id: _id(),
        userId: o.buyerId,
        amount: -o.amount,
        type: 'deposit',
        desc: 'پرداخت سفارش ${o.categoryName} (امانی)',
      ),
    );
    await _persist();
    await addNotification(
      o.sellerId,
      'پرداخت انجام شد 💳',
      'خریدار مبلغ سفارش «${o.categoryName}» را پرداخت کرد. می‌توانید کالا را تحویل دهید.',
      type: 'payment',
    );
    await addNotification(
      o.buyerId,
      'پرداخت موفق ✅',
      'پرداخت شما ثبت شد. پس از دریافت کالا، در بخش سفارش‌ها دریافت را تأیید کنید.',
      type: 'success',
    );
  }

  // Seller marks delivered
  Future<void> markDelivered(Order o) async {
    o.status = 'delivered';
    o.deliveredAt = DateTime.now().toIso8601String();
    await _persist();
    await addNotification(
      o.buyerId,
      'کالا تحویل داده شد 📦',
      'فروشنده اعلام کرد سفارش «${o.categoryName}» تحویل داده شده است. آیا سفارش خود را دریافت کردید؟',
      type: 'order',
    );
  }

  // Buyer confirms receipt -> release funds to seller
  Future<void> confirmReceipt(Order o) async {
    if (o.status == 'completed') return;
    o.status = 'completed';
    o.completedAt = DateTime.now().toIso8601String();
    final req = requestById(o.requestId);
    if (req != null) req.status = 'completed';
    // release to seller wallet
    final seller = userById(o.sellerId);
    if (seller != null) {
      seller.walletBalance += o.amount;
      seller.completedOrders += 1;
    }
    final buyer = userById(o.buyerId);
    if (buyer != null) buyer.completedOrders += 1;
    walletTxs.insert(
      0,
      WalletTx(
        id: _id(),
        userId: o.sellerId,
        amount: o.amount,
        type: 'sale',
        desc: 'فروش ${o.categoryName} به ${o.buyerName}',
      ),
    );
    await _persist();
    await addNotification(
      o.sellerId,
      'مبلغ به کیف‌پول واریز شد 💰',
      'مبلغ ${o.amount.toStringAsFixed(0)} ریال بابت سفارش «${o.categoryName}» به کیف‌پول شما واریز شد.',
      type: 'success',
    );
  }

  // Buyer reports problem -> opens dispute ticket
  void reportProblem(Order o, String reason, AppUser buyer) async {
    o.status = 'disputed';
    await _persist();
    await TicketService.instance.createTicket(
      title: 'مشکل در سفارش ${o.categoryName}(${o.id})',
      description: reason,
    );
    await addNotification(
      o.sellerId,
      'اعلام مشکل در سفارش ⚠️',
      'خریدار برای سفارش «${o.categoryName}» مشکلی گزارش کرد. کارشناسان بررسی می‌کنند.',
      type: 'warning',
    );
  }

  // Auto-confirm orders delivered > 24h ago
  Future<void> autoConfirmOverdue() async {
    final now = DateTime.now();
    bool changed = false;
    for (final o in orders) {
      if (o.status == 'delivered' && o.deliveredAt != null) {
        final d = DateTime.tryParse(o.deliveredAt!);
        if (d != null && now.difference(d).inHours >= 24) {
          await confirmReceipt(o);
          await addNotification(
            o.buyerId,
            'تأیید خودکار سفارش',
            'سفارش «${o.categoryName}» پس از ۲۴ ساعت به‌صورت خودکار تأیید شد.',
            type: 'info',
          );
          changed = true;
        }
      }
    }
    if (changed) await _persist();
  }

  List<Order> ordersForUser(String userId) =>
      orders.where((o) => o.sellerId == userId || o.buyerId == userId).toList();

  Order? orderById(String id) {
    try {
      return orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }

  // -------- Ratings --------
  Future<void> rate(Order o, AppUser from, int stars, String comment) async {
    final isSeller = from.id == o.sellerId;
    final toId = isSeller ? o.buyerId : o.sellerId;
    ratings.insert(
      0,
      Rating(
        id: _id(),
        orderId: o.id,
        fromUserId: from.id,
        toUserId: toId,
        stars: stars,
        comment: comment,
      ),
    );
    final target = userById(toId);
    if (target != null) {
      target.ratingSum += stars;
      target.ratingCount += 1;
    }
    if (isSeller) {
      o.sellerRated = true;
    } else {
      o.buyerRated = true;
    }
    await _persist();
  }

  List<Rating> ratingsForUser(String userId) =>
      ratings.where((r) => r.toUserId == userId).toList();

  // -------- Notifications --------
  Future<void> addNotification(
    String userId,
    String title,
    String body, {
    String type = 'info',
  }) async {
    notifications.insert(
      0,
      AppNotification(
        id: _id(),
        userId: userId,
        title: title,
        body: body,
        type: type,
      ),
    );
    await _save(_kNotifs, notifications);
  }

  List<AppNotification> notificationsFor(String userId) =>
      notifications.where((n) => n.userId == userId).toList();

  int unreadCount(String userId) =>
      notifications.where((n) => n.userId == userId && !n.read).length;

  Future<void> markAllRead(String userId) async {
    try {
      await NotificationService.instance.markAllRead();
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'LocalStore.markAllRead',
      );
      // Still mark cached notifications read when the server is unreachable.
    }
    for (final n in notifications) {
      if (n.userId == userId) n.read = true;
    }
    await _save(_kNotifs, notifications);
  }

  List<Ticket> ticketsForUser(String userId) =>
      tickets.where((t) => t.userId == userId).toList();

  // -------- Wallet & Withdrawals --------
  List<WalletTx> walletTxsForUser(String userId) =>
      walletTxs.where((t) => t.userId == userId).toList();

  Future<Withdrawal> requestWithdrawal({
    required AppUser user,
    required String fullName,
    required String nationalId,
    required String iban,
    required num amount,
  }) async {
    final w = Withdrawal(
      id: _id(),
      userId: user.id,
      fullName: fullName,
      nationalId: nationalId,
      iban: iban,
      amount: amount,
    );
    withdrawals.insert(0, w);
    // deduct immediately (held)
    user.walletBalance -= amount;
    walletTxs.insert(
      0,
      WalletTx(
        id: _id(),
        userId: user.id,
        amount: -amount,
        type: 'withdraw',
        desc: 'درخواست برداشت به شبا $iban',
      ),
    );
    await _persist();
    await addNotification(
      user.id,
      'درخواست برداشت ثبت شد',
      'درخواست برداشت ${amount.toStringAsFixed(0)} ریال در حال بررسی است.',
      type: 'info',
    );
    return w;
  }

  Future<void> processWithdrawal(Withdrawal w, bool approve) async {
    w.status = approve ? 'approved' : 'rejected';
    if (!approve) {
      final u = userById(w.userId);
      if (u != null) {
        u.walletBalance += w.amount; // refund
        walletTxs.insert(
          0,
          WalletTx(
            id: _id(),
            userId: u.id,
            amount: w.amount,
            type: 'refund',
            desc: 'بازگشت وجه برداشت رد شده',
          ),
        );
      }
    }
    await _persist();
    await addNotification(
      w.userId,
      approve ? 'برداشت تأیید شد ✅' : 'برداشت رد شد',
      approve
          ? 'مبلغ ${w.amount.toStringAsFixed(0)} ریال به حساب شما واریز شد.'
          : 'درخواست برداشت شما رد و مبلغ به کیف‌پول بازگشت داده شد.',
      type: approve ? 'success' : 'warning',
    );
  }

  // -------- Admin stats --------
  Map<String, num> adminStats() {
    final totalRevenue = orders
        .where((o) => o.status == 'completed')
        .fold<num>(0, (s, o) => s + o.amount);
    return {
      'users': users.length,
      'sellers': users.where((u) => u.role == 'seller').length,
      'buyers': users.where((u) => u.role == 'buyer').length,
      'requests': requests.length,
      'orders': orders.length,
      'completed': orders.where((o) => o.status == 'completed').length,
      'openTickets': tickets.where((t) => t.status != 'closed').length,
      'pendingWithdrawals': withdrawals
          .where((w) => w.status == 'pending')
          .length,
      'revenue': totalRevenue,
    };
  }

  Future<void> adminToggleUser(AppUser u) async {
    u.isVerified = !u.isVerified;
    await _persist();
  }

  Future<void> adminDeleteRequest(String id) async {
    requests.removeWhere((r) => r.id == id);
    await _persist();
  }

  // -------- Seed demo data --------
  Future<void> seed() async {
    if (_prefs!.getBool(_kSeeded) ?? false) return;
    final seller = AppUser(
      id: 's_demo_1',
      phone: '09120000001',
      name: 'رضا کریمی',
      role: 'seller',
      nationalId: '0012345678',
      address: 'تهران، خیابان ولیعصر، پلاک ۱۲',
      isVerified: true,
      walletBalance: 4500000,
      ratingSum: 23,
      ratingCount: 5,
      completedOrders: 12,
    );
    final seller2 = AppUser(
      id: 's_demo_2',
      phone: '09120000003',
      name: 'مریم احمدی',
      role: 'seller',
      nationalId: '0023456789',
      address: 'تهران، سعادت‌آباد، میدان کاج',
      isVerified: true,
      walletBalance: 1200000,
      ratingSum: 18,
      ratingCount: 4,
      completedOrders: 7,
    );
    final buyer = AppUser(
      id: 'b_demo_1',
      phone: '09120000002',
      name: 'علی محمدی',
      role: 'buyer',
      walletBalance: 0,
      ratingSum: 19,
      ratingCount: 4,
      completedOrders: 9,
    );
    users.addAll([seller, seller2, buyer]);

    final sampleReqs = [
      _mkReq(
        's_demo_1',
        'رضا کریمی',
        '09120000001',
        'paper',
        'کارتن',
        120,
        'تهران، ولیعصر، کوچه بهار، پلاک ۸',
        35.7219,
        51.4096,
      ),
      _mkReq(
        's_demo_2',
        'مریم احمدی',
        '09120000003',
        'metal',
        'مس',
        18,
        'تهران، سعادت‌آباد، خیابان علامه',
        35.7770,
        51.3690,
      ),
      _mkReq(
        's_demo_1',
        'رضا کریمی',
        '09120000001',
        'plastic',
        'بطری پت (PET)',
        60,
        'تهران، نارمک، خیابان ۴۶',
        35.7340,
        51.4960,
      ),
      _mkReq(
        's_demo_2',
        'مریم احمدی',
        '09120000003',
        'electronic',
        'لپ‌تاپ',
        8,
        'تهران، ونک، خیابان ملاصدرا',
        35.7560,
        51.4100,
      ),
      _mkReq(
        's_demo_1',
        'رضا کریمی',
        '09120000001',
        'glass',
        'بطری شیشه‌ای',
        40,
        'تهران، تجریش، بازار',
        35.8050,
        51.4280,
      ),
      _mkReq(
        's_demo_2',
        'مریم احمدی',
        '09120000003',
        'copper',
        'سیم مسی',
        12,
        'تهران، یوسف‌آباد، خیابان ۱۵',
        35.7430,
        51.4050,
      ),
    ];
    requests.addAll(sampleReqs);
    await _persist();
  }

  CollectionRequest _mkReq(
    String sid,
    String sname,
    String sphone,
    String catId,
    String subtype,
    num weight,
    String address, [
    double? lat,
    double? lng,
  ]) {
    final c = categoryById(catId);
    return CollectionRequest(
      id: _id() + catId,
      sellerId: sid,
      sellerName: sname,
      sellerPhone: sphone,
      categoryId: c.id,
      categoryName: c.name,
      categoryEmoji: c.icon ?? "",
      subtype: subtype,
      weight: weight,
      unit: c.unit,
      pricePerUnit: c.basePrice,
      address: address,
      lat: lat,
      lng: lng,
      note: 'آماده تحویل، کیفیت خوب',
    );
  }
}
