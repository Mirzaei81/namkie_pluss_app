// Tests for seen offer tracking and the incoming-offers badge on OrdersScreen.
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:namaki_plus/screens/orders_screen.dart';
import 'package:namaki_plus/services/seen_offers_service.dart';
import 'package:namaki_plus/state/app_state.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

RecycleRequest _orderWithOffers(List<String> offerIds) {
  return RecycleRequest(
    id: 'req-1',
    title: 'test request',
    userId: 'seller-1',
    sellerId: 'seller-1',
    sellerName: 'فروشنده تست',
    status: 'accepted',
    latitude: LinkedHashSet<double?>.from([35.6997]),
    longitude: LinkedHashSet<double?>.from([51.3372]),
    address: {'تهران'},
    totalAmount: 100000,
    commission: 0,
    netAmount: 100000,
    items: {},
    photos: const [],
    offers: {
      for (final id in offerIds)
        RequestOffer(
          id: id,
          requestId: 'req-1',
          buyerId: 'buyer-$id',
          buyerName: 'خریدار $id',
          address: 'تهران',
          price: 100000,
          weight: 10,
          status: 'pending',
        ),
    },
  );
}

Widget _ordersApp(OrdersScreen screen, AppState app) {
  return ChangeNotifierProvider<AppState>.value(
    value: app,
    child: MaterialApp(home: screen),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SeenOffersService', () {
    test('saves, unions, and isolates seen offer ids per request', () async {
      final service = SeenOffersService.instance;

      final initiallySeen = await service.seenForRequests(['req-1', 'req-2']);
      expect(initiallySeen['req-1'], isEmpty);
      expect(initiallySeen['req-2'], isEmpty);

      await service.markOffersSeen('req-1', ['offer-1', 'offer-2', '']);
      await service.markOffersSeen('req-1', ['offer-2', 'offer-3']);
      await service.markOffersSeen('req-2', ['other-offer']);

      final seen = await service.seenForRequests(['req-1', 'req-2']);
      expect(seen['req-1'], {'offer-1', 'offer-2', 'offer-3'});
      expect(seen['req-2'], {'other-offer'});
    });
  });

  group('OrdersScreen incoming offers badge', () {
    testWidgets('shows all incoming offers when none were seen', (tester) async {
      final app = AppState();
      app.mine = [_orderWithOffers(['offer-1', 'offer-2', 'offer-3'])];
      app.mineLoaded = true;

      await tester.pumpWidget(_ordersApp(const OrdersScreen(), app));
      await tester.pumpAndSettle();

      expect(find.text('۳'), findsOneWidget);
    });

    testWidgets('excludes seen offer ids from the incoming badge', (
      tester,
    ) async {
      await SeenOffersService.instance.markOffersSeen('req-1', ['offer-1']);
      final app = AppState();
      app.mine = [_orderWithOffers(['offer-1', 'offer-2', 'offer-3'])];
      app.mineLoaded = true;

      await tester.pumpWidget(_ordersApp(const OrdersScreen(), app));
      await tester.pumpAndSettle();

      expect(find.text('۲'), findsOneWidget);
    });

    testWidgets('hides the badge when all incoming offers were seen', (
      tester,
    ) async {
      await SeenOffersService.instance.markOffersSeen('req-1', [
        'offer-1',
        'offer-2',
      ]);
      final app = AppState();
      app.mine = [_orderWithOffers(['offer-1', 'offer-2'])];
      app.mineLoaded = true;

      await tester.pumpWidget(_ordersApp(const OrdersScreen(), app));
      await tester.pumpAndSettle();

      expect(find.text('۱'), findsNothing);
      expect(find.text('۲'), findsNothing);
    });

    testWidgets('reloads saved seen ids when OrdersScreen is rebuilt', (
      tester,
    ) async {
      final app = AppState();
      app.mine = [_orderWithOffers(['offer-1', 'offer-2', 'offer-3'])];
      app.mineLoaded = true;

      await tester.pumpWidget(
        _ordersApp(OrdersScreen(key: UniqueKey()), app),
      );
      await tester.pumpAndSettle();
      expect(find.text('۳'), findsOneWidget);

      await SeenOffersService.instance.markOffersSeen('req-1', ['offer-1']);

      await tester.pumpWidget(
        _ordersApp(OrdersScreen(key: UniqueKey()), app),
      );
      await tester.pumpAndSettle();
      expect(find.text('۲'), findsOneWidget);
    });
  });
}
