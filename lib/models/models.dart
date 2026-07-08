// ============================================================
// نمکی پلاس — Data Models
// ============================================================
import 'dart:convert';

// ---------- User ----------
class AppUser {
  String id;
  String phone;
  String name; // mandatory
  String role; // seller | buyer
  String? nationalId;
  String? address;
  double? lat;
  double? lng;
  num walletBalance;
  num ratingSum;
  int ratingCount;
  int completedOrders;
  int cancelledOrders;
  bool isVerified; // seller verification
  String createdAt;

  AppUser({
    required this.id,
    required this.phone,
    required this.name,
    required this.role,
    this.nationalId,
    this.address,
    this.lat,
    this.lng,
    this.walletBalance = 0,
    this.ratingSum = 0,
    this.ratingCount = 0,
    this.completedOrders = 0,
    this.cancelledOrders = 0,
    this.isVerified = false,
    String? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String();

  double get ratingAvg => ratingCount == 0 ? 0 : (ratingSum / ratingCount);

  Map<String, dynamic> toJson() => {
        'id': id,
        'phone': phone,
        'name': name,
        'role': role,
        'nationalId': nationalId,
        'address': address,
        'lat': lat,
        'lng': lng,
        'walletBalance': walletBalance,
        'ratingSum': ratingSum,
        'ratingCount': ratingCount,
        'completedOrders': completedOrders,
        'cancelledOrders': cancelledOrders,
        'isVerified': isVerified,
        'createdAt': createdAt,
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'].toString(),
        phone: j['phone'].toString(),
        name: (j['name'] ?? '').toString(),
        role: (j['role'] ?? 'seller').toString(),
        nationalId: j['nationalId']?.toString(),
        address: j['address']?.toString(),
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        walletBalance: (j['walletBalance'] ?? 0) as num,
        ratingSum: (j['ratingSum'] ?? 0) as num,
        ratingCount: (j['ratingCount'] ?? 0) as int,
        completedOrders: (j['completedOrders'] ?? 0) as int,
        cancelledOrders: (j['cancelledOrders'] ?? 0) as int,
        isVerified: (j['isVerified'] ?? false) == true,
        createdAt: j['createdAt']?.toString(),
      );
}

// ---------- Category (waste type) ----------
class WasteCategory {
  final String id;
  final String name;
  final String emoji;
  final String unit; // kg | piece
  final num basePrice; // Rial per unit
  final List<String> subtypes;

  const WasteCategory({
    required this.id,
    required this.name,
    required this.emoji,
    required this.unit,
    required this.basePrice,
    this.subtypes = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        'unit': unit,
        'basePrice': basePrice,
        'subtypes': subtypes,
      };

  factory WasteCategory.fromJson(Map<String, dynamic> j) => WasteCategory(
        id: j['id'].toString(),
        name: j['name'].toString(),
        emoji: (j['emoji'] ?? '♻️').toString(),
        unit: (j['unit'] ?? 'kg').toString(),
        basePrice: (j['basePrice'] ?? 0) as num,
        subtypes:
            (j['subtypes'] as List?)?.map((e) => e.toString()).toList() ?? [],
      );
}

// ---------- Collection Request (آگهی / درخواست جمع‌آوری) ----------
// status: open -> reserved -> approved -> paid -> delivered -> completed | cancelled
class CollectionRequest {
  String id;
  String sellerId;
  String sellerName;
  String sellerPhone;
  String categoryId;
  String categoryName;
  String categoryEmoji;
  String subtype;
  num weight; // amount (kg or piece)
  String unit;
  num pricePerUnit;
  String address;
  double? lat;
  double? lng;
  String note;
  String status;
  String? buyerId;
  String? buyerName;
  String? offerId;
  String createdAt;

  CollectionRequest({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.sellerPhone,
    required this.categoryId,
    required this.categoryName,
    required this.categoryEmoji,
    required this.subtype,
    required this.weight,
    required this.unit,
    required this.pricePerUnit,
    required this.address,
    this.lat,
    this.lng,
    this.note = '',
    this.status = 'open',
    this.buyerId,
    this.buyerName,
    this.offerId,
    String? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String();

  num get totalPrice => weight * pricePerUnit;

  Map<String, dynamic> toJson() => {
        'id': id,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'sellerPhone': sellerPhone,
        'categoryId': categoryId,
        'categoryName': categoryName,
        'categoryEmoji': categoryEmoji,
        'subtype': subtype,
        'weight': weight,
        'unit': unit,
        'pricePerUnit': pricePerUnit,
        'address': address,
        'lat': lat,
        'lng': lng,
        'note': note,
        'status': status,
        'buyerId': buyerId,
        'buyerName': buyerName,
        'offerId': offerId,
        'createdAt': createdAt,
      };

  factory CollectionRequest.fromJson(Map<String, dynamic> j) =>
      CollectionRequest(
        id: j['id'].toString(),
        sellerId: j['sellerId'].toString(),
        sellerName: (j['sellerName'] ?? '').toString(),
        sellerPhone: (j['sellerPhone'] ?? '').toString(),
        categoryId: j['categoryId'].toString(),
        categoryName: (j['categoryName'] ?? '').toString(),
        categoryEmoji: (j['categoryEmoji'] ?? '♻️').toString(),
        subtype: (j['subtype'] ?? '').toString(),
        weight: (j['weight'] ?? 0) as num,
        unit: (j['unit'] ?? 'kg').toString(),
        pricePerUnit: (j['pricePerUnit'] ?? 0) as num,
        address: (j['address'] ?? '').toString(),
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        note: (j['note'] ?? '').toString(),
        status: (j['status'] ?? 'open').toString(),
        buyerId: j['buyerId']?.toString(),
        buyerName: j['buyerName']?.toString(),
        offerId: j['offerId']?.toString(),
        createdAt: j['createdAt']?.toString(),
      );
}

// ---------- Order / Offer (transaction lifecycle) ----------
// status: pending_seller -> approved (await payment) -> paid (await delivery)
//         -> delivered (await receipt) -> completed | disputed | rejected
class Order {
  String id;
  String requestId;
  String sellerId;
  String sellerName;
  String buyerId;
  String buyerName;
  String categoryName;
  String categoryEmoji;
  num amount; // total price
  num weight;
  String unit;
  String address;
  String status;
  String createdAt;
  String? approvedAt;
  String? paidAt;
  String? deliveredAt;
  String? completedAt;
  bool sellerRated;
  bool buyerRated;

  Order({
    required this.id,
    required this.requestId,
    required this.sellerId,
    required this.sellerName,
    required this.buyerId,
    required this.buyerName,
    required this.categoryName,
    required this.categoryEmoji,
    required this.amount,
    required this.weight,
    required this.unit,
    required this.address,
    this.status = 'pending_seller',
    String? createdAt,
    this.approvedAt,
    this.paidAt,
    this.deliveredAt,
    this.completedAt,
    this.sellerRated = false,
    this.buyerRated = false,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toJson() => {
        'id': id,
        'requestId': requestId,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'buyerId': buyerId,
        'buyerName': buyerName,
        'categoryName': categoryName,
        'categoryEmoji': categoryEmoji,
        'amount': amount,
        'weight': weight,
        'unit': unit,
        'address': address,
        'status': status,
        'createdAt': createdAt,
        'approvedAt': approvedAt,
        'paidAt': paidAt,
        'deliveredAt': deliveredAt,
        'completedAt': completedAt,
        'sellerRated': sellerRated,
        'buyerRated': buyerRated,
      };

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'].toString(),
        requestId: j['requestId'].toString(),
        sellerId: j['sellerId'].toString(),
        sellerName: (j['sellerName'] ?? '').toString(),
        buyerId: j['buyerId'].toString(),
        buyerName: (j['buyerName'] ?? '').toString(),
        categoryName: (j['categoryName'] ?? '').toString(),
        categoryEmoji: (j['categoryEmoji'] ?? '♻️').toString(),
        amount: (j['amount'] ?? 0) as num,
        weight: (j['weight'] ?? 0) as num,
        unit: (j['unit'] ?? 'kg').toString(),
        address: (j['address'] ?? '').toString(),
        status: (j['status'] ?? 'pending_seller').toString(),
        createdAt: j['createdAt']?.toString(),
        approvedAt: j['approvedAt']?.toString(),
        paidAt: j['paidAt']?.toString(),
        deliveredAt: j['deliveredAt']?.toString(),
        completedAt: j['completedAt']?.toString(),
        sellerRated: (j['sellerRated'] ?? false) == true,
        buyerRated: (j['buyerRated'] ?? false) == true,
      );
}

// ---------- Notification ----------
class AppNotification {
  String id;
  String userId;
  String title;
  String body;
  String type; // info | success | warning | payment | order
  bool read;
  String createdAt;

  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    this.type = 'info',
    this.read = false,
    String? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'title': title,
        'body': body,
        'type': type,
        'read': read,
        'createdAt': createdAt,
      };

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'].toString(),
        userId: j['userId'].toString(),
        title: (j['title'] ?? '').toString(),
        body: (j['body'] ?? '').toString(),
        type: (j['type'] ?? 'info').toString(),
        read: (j['read'] ?? false) == true,
        createdAt: j['createdAt']?.toString(),
      );
}

// ---------- Support Ticket ----------
class TicketMessage {
  String sender; // user | support
  String text;
  String at;
  TicketMessage({required this.sender, required this.text, String? at})
      : at = at ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toJson() => {'sender': sender, 'text': text, 'at': at};
  factory TicketMessage.fromJson(Map<String, dynamic> j) => TicketMessage(
        sender: j['sender'].toString(),
        text: (j['text'] ?? '').toString(),
        at: j['at']?.toString(),
      );
}

class Ticket {
  String id;
  String userId;
  String userName;
  String subject;
  String category; // payment | order | account | other
  String status; // open | answered | closed
  String priority; // low | normal | high
  List<TicketMessage> messages;
  String? orderId;
  String createdAt;
  String updatedAt;

  Ticket({
    required this.id,
    required this.userId,
    required this.userName,
    required this.subject,
    required this.category,
    this.status = 'open',
    this.priority = 'normal',
    List<TicketMessage>? messages,
    this.orderId,
    String? createdAt,
    String? updatedAt,
  })  : messages = messages ?? [],
        createdAt = createdAt ?? DateTime.now().toIso8601String(),
        updatedAt = updatedAt ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'userName': userName,
        'subject': subject,
        'category': category,
        'status': status,
        'priority': priority,
        'messages': messages.map((e) => e.toJson()).toList(),
        'orderId': orderId,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
        id: j['id'].toString(),
        userId: j['userId'].toString(),
        userName: (j['userName'] ?? '').toString(),
        subject: (j['subject'] ?? '').toString(),
        category: (j['category'] ?? 'other').toString(),
        status: (j['status'] ?? 'open').toString(),
        priority: (j['priority'] ?? 'normal').toString(),
        messages: (j['messages'] as List?)
                ?.map((e) =>
                    TicketMessage.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        orderId: j['orderId']?.toString(),
        createdAt: j['createdAt']?.toString(),
        updatedAt: j['updatedAt']?.toString(),
      );
}

// ---------- Withdrawal Request ----------
class Withdrawal {
  String id;
  String userId;
  String fullName;
  String nationalId;
  String iban; // شبا
  num amount;
  String status; // pending | approved | rejected
  String createdAt;

  Withdrawal({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.nationalId,
    required this.iban,
    required this.amount,
    this.status = 'pending',
    String? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'fullName': fullName,
        'nationalId': nationalId,
        'iban': iban,
        'amount': amount,
        'status': status,
        'createdAt': createdAt,
      };

  factory Withdrawal.fromJson(Map<String, dynamic> j) => Withdrawal(
        id: j['id'].toString(),
        userId: j['userId'].toString(),
        fullName: (j['fullName'] ?? '').toString(),
        nationalId: (j['nationalId'] ?? '').toString(),
        iban: (j['iban'] ?? '').toString(),
        amount: (j['amount'] ?? 0) as num,
        status: (j['status'] ?? 'pending').toString(),
        createdAt: j['createdAt']?.toString(),
      );
}

// ---------- Wallet Transaction ----------
class WalletTx {
  String id;
  String userId;
  num amount; // +deposit / -withdraw
  String type; // sale | withdraw | refund | deposit
  String desc;
  String createdAt;

  WalletTx({
    required this.id,
    required this.userId,
    required this.amount,
    required this.type,
    required this.desc,
    String? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'amount': amount,
        'type': type,
        'desc': desc,
        'createdAt': createdAt,
      };

  factory WalletTx.fromJson(Map<String, dynamic> j) => WalletTx(
        id: j['id'].toString(),
        userId: j['userId'].toString(),
        amount: (j['amount'] ?? 0) as num,
        type: (j['type'] ?? 'deposit').toString(),
        desc: (j['desc'] ?? '').toString(),
        createdAt: j['createdAt']?.toString(),
      );
}

// ---------- Rating ----------
class Rating {
  String id;
  String orderId;
  String fromUserId;
  String toUserId;
  int stars;
  String comment;
  String createdAt;

  Rating({
    required this.id,
    required this.orderId,
    required this.fromUserId,
    required this.toUserId,
    required this.stars,
    this.comment = '',
    String? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String();

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderId': orderId,
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'stars': stars,
        'comment': comment,
        'createdAt': createdAt,
      };

  factory Rating.fromJson(Map<String, dynamic> j) => Rating(
        id: j['id'].toString(),
        orderId: j['orderId'].toString(),
        fromUserId: j['fromUserId'].toString(),
        toUserId: j['toUserId'].toString(),
        stars: (j['stars'] ?? 0) as int,
        comment: (j['comment'] ?? '').toString(),
        createdAt: j['createdAt']?.toString(),
      );
}

// utility
String encodeList(List<Map<String, dynamic>> items) => jsonEncode(items);
