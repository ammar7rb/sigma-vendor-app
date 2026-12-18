import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/home/widgets/order_widget.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/vendor_eligibility_view.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/domain/services/wallet_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart'
    show FinanceSplashFake, LoadedLocale;

class _NoopWalletService implements WalletServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _OverviewWallet extends WalletController {
  _OverviewWallet(this.overview)
      : super(walletServiceInterface: _NoopWalletService());
  final Map<String, dynamic>? overview;

  @override
  Map<String, dynamic>? get dashboardOverview => overview;
}

Order _order({
  int id = 12,
  String status = 'delivered',
  Map<String, dynamic>? eligibility,
  Object? amount = 1250.5,
  String? reference = 'ORD-9',
  String type = 'POS',
  String? createdAt = '2026-12-11T01:00:00Z',
  Map<String, dynamic>? edited,
  List<Map<String, dynamic>>? lines,
  bool detailsLocked = false,
}) {
  return Order.fromJson({
    'id': id,
    'order_status': status,
    'order_amount': amount,
    'order_reference': reference,
    'order_type': type,
    'created_at': createdAt,
    'details_locked': detailsLocked,
    'fulfillment_eligibility': eligibility,
    if (edited != null) ...edited,
    if (lines != null) 'order_details': lines,
  });
}

Map<String, dynamic> _line(int i) => {
      'id': i,
      'order_id': 12,
      'product_id': i,
      'seller_id': 1,
      'qty': i,
      'price': 10,
      'tax': 0,
      'discount': 0,
      'product_details': {
        'id': i,
        'name': 'Product $i',
        'unit_price': 10,
        'purchase_price': 5,
        'discount': 0,
      },
    };

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    String language = 'ar',
    WalletController? wallet,
  }) async {
    final locale = AppLocalization(Locale(language));
    await tester.runAsync(locale.load);
    final splash = FinanceSplashFake();
    final theme = ThemeController(sharedPreferences: null);
    addTearDown(splash.dispose);
    addTearDown(theme.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
        if (wallet != null)
          ChangeNotifierProvider<WalletController>.value(value: wallet),
      ],
      child: MaterialApp(
        theme: light,
        locale: Locale(language),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          LoadedLocale(locale),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(body: child),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('fully restricted order locks the card and its tap',
      (tester) async {
    final wallet = _OverviewWallet(null);
    addTearDown(wallet.dispose);
    final order = _order(
      eligibility: {
        'has_restrictions': true,
        'details_locked': true,
        'restricted_amount': 80,
      },
    );
    await pump(tester, OrderWidget(orderModel: order), wallet: wallet);

    expect(tester.takeException(), isNull);
    expect(find.byType(VendorEligibilityLockCard), findsOneWidget);
    expect(find.text('طلب ORD-9'), findsOneWidget);
    expect(find.text('مستحقاتك من الطلب'), findsOneWidget);
    expect(find.text('80.00 ج.م'), findsOneWidget);
    final card = tester.widget<VendorEligibilityLockCard>(
        find.byType(VendorEligibilityLockCard));
    expect(card.onTap, isNull);
    expect(card.subscribed, isFalse);
    expect(card.action, isA<FilledButton>());
    expect((card.action as FilledButton).onPressed, isNotNull);
    expect(find.text('إضافة المنتج لمساحة'), findsNothing);
    expect(find.text('اشترك واقبل'), findsOneWidget);
  });

  testWidgets('partially restricted order with an active package is tappable',
      (tester) async {
    final wallet = _OverviewWallet({
      'account_overview': {
        'subscription': {'active': true}
      }
    });
    addTearDown(wallet.dispose);
    final order = _order(
      reference: null,
      eligibility: {
        'has_restrictions': true,
        'details_locked': false,
        'restricted_amount': 15,
      },
    );
    await pump(tester, OrderWidget(orderModel: order), wallet: wallet);

    expect(tester.takeException(), isNull);
    expect(find.text('طلب #12'), findsOneWidget);
    expect(find.text('الجزء المقيد'), findsOneWidget);
    expect(find.text('15.00 ج.م'), findsOneWidget);
    final card = tester.widget<VendorEligibilityLockCard>(
        find.byType(VendorEligibilityLockCard));
    expect(card.onTap, isNotNull);
    expect(card.subscribed, isTrue);
    expect(find.text('اشترك واقبل'), findsNothing);
    expect(find.text('إضافة المنتج لمساحة'), findsOneWidget);
    expect(find.text('الطلب غير متاح لأن المنتج غير موجود في مساحة إعلانية'),
        findsOneWidget);
  });

  testWidgets('details locked order shows the pending review message',
      (tester) async {
    await pump(
        tester,
        OrderWidget(
            orderModel: _order(status: 'pending', detailsLocked: true)));
    expect(tester.takeException(), isNull);
    expect(find.byType(VendorEligibilityLockCard), findsNothing);
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('بانتظار اعتماد الإدارة'), findsOneWidget);
    expect(find.text('الطلب في انتظار اعتماد الإدارة وإطلاقه للبائع.'),
        findsOneWidget);
    expect(find.textContaining('ORD-'), findsNothing);
  });

  testWidgets('normal order card shows vendor amount, two lines and stage',
      (tester) async {
    final base = Order.fromJson({
      'id': 12,
      'order_status': 'delivered',
      'order_amount': 1250.5,
      'order_reference': 'ORD-9',
      'order_type': 'POS',
      'created_at': '2026-12-11T01:00:00Z',
      'fulfillment_eligibility': {
        'portions': [
          {'status': 'rejected'},
          {'status': 'accepted'}
        ]
      },
      'edited_status': 1,
      'edit_due_amount': 20,
      'shipping_address_data': {'city': 'Cairo'},
      'order_details': [_line(1), _line(2), _line(3)],
    });
    await pump(tester, OrderWidget(orderModel: base));

    expect(tester.takeException(), isNull);
    expect(find.byType(Card), findsOneWidget);
    expect(find.textContaining('ORD-9'), findsOneWidget);
    expect(find.textContaining('(POS)'), findsOneWidget);
    expect(find.textContaining('تم التعديل'), findsOneWidget);
    expect(find.text('مستحقك'), findsOneWidget);
    expect(find.text('1,250.50ج.م'), findsOneWidget);
    expect(find.text('Product 1'), findsOneWidget);
    expect(find.text('Product 2'), findsOneWidget);
    expect(find.text('Product 3'), findsNothing);
    expect(find.text('الكمية: 1'), findsOneWidget);
    expect(find.text('الكمية: 2'), findsOneWidget);
    expect(find.text('و1 منتجات أخرى'), findsOneWidget);
    expect(find.text('قبول وتجهيز'), findsOneWidget);
    expect(find.text('Cairo'), findsOneWidget);
    expect(find.byType(JustTheTooltip), findsOneWidget);
    final tooltip =
        tester.widget<JustTheTooltip>(find.byType(JustTheTooltip));
    final content = tooltip.content as Padding;
    expect((content.child as Text).data, 'سيدفع العميل المبلغ المستحق');
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
    final inkWell = tester.widget<InkWell>(find
        .descendant(of: find.byType(Card), matching: find.byType(InkWell))
        .first);
    expect(inkWell.onTap, isNotNull);
  });

  testWidgets('edited order with return amount uses the return tooltip',
      (tester) async {
    final order = Order.fromJson({
      'id': 5,
      'order_status': 'available',
      'order_amount': 30,
      'created_at': null,
      'edited_status': 1,
      'edit_due_amount': 0,
      'edit_return_amount': 10,
      'fulfillment_eligibility': {'portions': []},
    });
    await pump(tester, OrderWidget(orderModel: order));
    expect(tester.takeException(), isNull);
    expect(find.text('30.00ج.م'), findsOneWidget);
    expect(find.text('مراجعة الطلب'), findsOneWidget);
    expect(find.byType(JustTheTooltip), findsOneWidget);
    final tooltip =
        tester.widget<JustTheTooltip>(find.byType(JustTheTooltip));
    final content = tooltip.content as Padding;
    expect((content.child as Text).data,
        'يرجى التواصل مع المشرف لإرجاع المبلغ إلى العميل.');
  });

  testWidgets('order card renders English labels as on the website',
      (tester) async {
    final order = Order.fromJson({
      'id': 3,
      'order_status': 'processing',
      'order_amount': 75,
      'created_at': '2026-12-11T01:00:00Z',
      'fulfillment_eligibility': {
        'portions': [
          {'status': 'processing'}
        ]
      },
      'order_details': [_line(1), _line(2), _line(3)],
    });
    await pump(tester, OrderWidget(orderModel: order), language: 'en');
    expect(tester.takeException(), isNull);
    expect(find.text('Your amount'), findsOneWidget);
    expect(find.text('75.00ج.م'), findsOneWidget);
    expect(find.text('Qty: 1'), findsOneWidget);
    expect(find.text('+1 more'), findsOneWidget);
    expect(find.text('Packaging'), findsOneWidget);
    expect(find.text('#3'), findsOneWidget);
  });
}
