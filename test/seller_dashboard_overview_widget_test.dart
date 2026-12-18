import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/home/widgets/seller_dashboard_overview_widget.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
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

class _DashboardWallet extends WalletController {
  _DashboardWallet(this.overview)
      : super(walletServiceInterface: _NoopWalletService());
  final Map<String, dynamic>? overview;
  bool loading = false;
  bool failed = false;
  int refreshes = 0;

  @override
  Map<String, dynamic>? get dashboardOverview => overview;

  @override
  bool get overviewLoading => loading;

  @override
  bool get overviewFailed => failed;

  @override
  Future<void> getSellerDashboardOverview() async {
    refreshes++;
  }
}

void main() {
  tearDown(() => VendorWorkspace.instance.stop());

  Future<void> pump(
    WidgetTester tester,
    WalletController wallet, {
    String language = 'ar',
    VoidCallback? onOrders,
    bool settle = true,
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
        home: Scaffold(
            body: SingleChildScrollView(
                child: SellerDashboardOverviewWidget(onOrders: onOrders))),
      ),
    ));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('overview renders orders, both balances, package, spaces and inbox pills',
      (tester) async {
    VendorWorkspace.instance.counts.addAll({
      'notifications': 3,
      'order_notifications': 1,
      'messages': 4,
    });
    final wallet = _DashboardWallet({
      'sales': {'received_orders_count': 12},
      'account_overview': {
        'balances': {'available': 1000, 'operating': 50.5},
        'subscription': {'package_name': 'Gold'},
        'capacity': {'used': 2, 'total': 5},
      },
    });
    addTearDown(wallet.dispose);
    await pump(tester, wallet);

    expect(tester.takeException(), isNull);
    expect(find.text('الطلبات'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('1 طلب جديد'), findsOneWidget);
    expect(find.text('رصيد المبيعات'), findsOneWidget);
    expect(find.text('1,000.00ج.م'), findsOneWidget);
    expect(find.text('رصيد المدفوعات'), findsOneWidget);
    expect(find.text('50.50ج.م'), findsOneWidget);
    expect(find.text('الباقة الحالية'), findsOneWidget);
    expect(find.text('Gold'), findsOneWidget);
    expect(find.text('المساحات المستخدمة'), findsOneWidget);
    expect(find.text('2 من 5'), findsOneWidget);
    expect(find.text('الإشعارات'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('رسائل الإدارة'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('إضافة منتج'), findsOneWidget);
    expect(find.text('منتجات'), findsOneWidget);
  });

  testWidgets('orders cell calls the parent callback', (tester) async {
    final wallet = _DashboardWallet({
      'sales': {'received_orders_count': 1},
    });
    addTearDown(wallet.dispose);
    var taps = 0;
    await pump(tester, wallet, onOrders: () => taps++);
    await tester.tap(find.text('الطلبات'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('missing data uses placeholders and failed retry reloads',
      (tester) async {
    final wallet = _DashboardWallet(null)..failed = true;
    addTearDown(wallet.dispose);
    await pump(tester, wallet);
    expect(tester.takeException(), isNull);
    expect(find.text('—'), findsNWidgets(4));
    expect(find.text('لا توجد باقة حالية'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pump();
    expect(wallet.refreshes, 1);
  });

  testWidgets('loading indicator shows the localized semantics label',
      (tester) async {
    final wallet = _DashboardWallet({
      'sales': {'received_orders_count': 2},
    })..loading = true;
    addTearDown(wallet.dispose);
    await pump(tester, wallet, settle: false);
    final progress = tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(progress.semanticsLabel, 'جارٍ تحميل ملخص الحساب');
  });

  testWidgets('English labels match the website wording', (tester) async {
    VendorWorkspace.instance.counts.addAll({
      'notifications': 2,
      'order_notifications': 2,
      'messages': 1,
    });
    final wallet = _DashboardWallet({
      'sales': {'received_orders_count': 4},
      'account_overview': {
        'balances': {'available': 10, 'operating': 20},
        'subscription': {'package_name': 'Basic'},
        'capacity': {'used': 1, 'total': 3},
      },
    });
    addTearDown(wallet.dispose);
    await pump(tester, wallet, language: 'en');
    expect(tester.takeException(), isNull);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('2 new'), findsOneWidget);
    expect(find.text('Sales balance'), findsOneWidget);
    expect(find.text('Payments balance'), findsOneWidget);
    expect(find.text('Current package'), findsOneWidget);
    expect(find.text('Basic'), findsOneWidget);
    expect(find.text('Used spaces'), findsOneWidget);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Add product'), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
  });
}
