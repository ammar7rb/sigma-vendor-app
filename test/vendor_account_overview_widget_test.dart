import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_motion.dart';
import 'package:sixvalley_vendor_app/features/profile/widgets/vendor_account_overview.dart';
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

class _Wallet extends WalletController {
  _Wallet(this.overview) : super(walletServiceInterface: _NoopWalletService());
  final Map<String, dynamic>? overview;
  int overviewCalls = 0;

  @override
  Map<String, dynamic>? get dashboardOverview => overview;

  @override
  Future<void> getSellerDashboardOverview() async {
    overviewCalls++;
  }
}

void main() {
  Future<void> pumpContent(
    WidgetTester tester,
    Widget child, {
    double width = 800,
    double textScale = 1,
    bool settle = true,
  }) async {
    final locale = AppLocalization(const Locale('ar'));
    await tester.runAsync(locale.load);
    final theme = ThemeController(sharedPreferences: null);
    final splash = FinanceSplashFake();
    addTearDown(theme.dispose);
    addTearDown(splash.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeController>.value(value: theme),
        ChangeNotifierProvider<SplashController>.value(value: splash),
      ],
      child: MaterialApp(
        theme: light,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          LoadedLocale(locale),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: width,
                child: MediaQuery(
                  data: MediaQueryData(
                      textScaler: TextScaler.linear(textScale)),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('wrapper reads the account overview from the wallet controller',
      (tester) async {
    final wallet = _Wallet({
      'account_overview': {
        'subscription': {'package_name': 'Gold'},
        'balances': {'available': 100, 'operating': 50},
        'capacity': {'used': 2, 'total': 5, 'available': 3},
      }
    });
    addTearDown(wallet.dispose);
    final locale = AppLocalization(const Locale('ar'));
    await tester.runAsync(locale.load);
    final splash = FinanceSplashFake();
    final theme = ThemeController(sharedPreferences: null);
    addTearDown(splash.dispose);
    addTearDown(theme.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<WalletController>.value(value: wallet),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
      ],
      child: MaterialApp(
        theme: light,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          LoadedLocale(locale),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Scaffold(body: VendorAccountOverview()),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Gold'), findsOneWidget);
    expect(find.text('100.00ج.م'), findsOneWidget);
    expect(find.text('50.00ج.م'), findsOneWidget);
    expect(find.text('\u20662 / 5\u2069'), findsOneWidget);
  });

  testWidgets('missing data shows the load failure and retries',
      (tester) async {
    var retries = 0;
    await pumpContent(
      tester,
      VendorAccountOverviewContent(
        data: null,
        loading: false,
        failed: false,
        onRetry: () => retries++,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('تعذر تحميل ملخص الحساب. أعد المحاولة.'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.byType(FadeSlideIn), findsNothing);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pump();
    expect(retries, 1);
  });

  testWidgets('stale data keeps cards, shows progress and disables retry',
      (tester) async {
    await pumpContent(
      tester,
      VendorAccountOverviewContent(
        data: {
          'subscription': {'package_name': 'Gold'},
          'balances': {'available': 1},
        },
        loading: true,
        failed: true,
        onRetry: () {},
      ),
      settle: false,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('تعذر التحديث؛ القيم المعروضة من آخر تحميل ناجح.'), findsOneWidget);
    final progress = tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(progress.semanticsLabel, 'جارٍ تحميل ملخص الحساب');
    final retry =
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'إعادة المحاولة'));
    expect(retry.onPressed, isNull);
    expect(find.text('Gold'), findsOneWidget);
  });

  testWidgets('cards show values, details and navigate through onNavigate',
      (tester) async {
    final destinations = <String>[];
    await pumpContent(
      tester,
      VendorAccountOverviewContent(
        data: {
          'subscription': {
            'package_name': 'Gold',
            'expires_at': '2026-12-31T00:00:00Z',
            'status': 'active',
          },
          'balances': {'available': 100, 'operating': 50}
        },
        onRetry: () {},
        onNavigate: destinations.add,
      ),
    );
    expect(tester.takeException(), isNull);
    final context =
        tester.element(find.byType(VendorAccountOverviewContent));
    final expectedDate = MaterialLocalizations.of(context)
        .formatMediumDate(DateTime.parse('2026-12-31T00:00:00Z').toLocal());
    expect(find.text('الباقة الحالية'), findsOneWidget);
    expect(find.text('Gold'), findsOneWidget);
    expect(find.text('تنتهي في $expectedDate'), findsOneWidget);
    expect(find.text('المحفظة'), findsOneWidget);
    expect(find.text('100.00ج.م'), findsOneWidget);
    expect(find.text('رصيد المدفوعات'), findsOneWidget);
    expect(find.text('50.00ج.م'), findsOneWidget);
    expect(find.text('المساحات الإعلانية'), findsOneWidget);
    expect(find.text('\u2066— / —\u2069'), findsOneWidget);
    expect(find.text('متاحة: —'), findsOneWidget);
    expect(find.byType(FadeSlideIn), findsNWidgets(4));

    for (final label in const [
      'الباقة الحالية',
      'المحفظة',
      'رصيد المدفوعات',
      'المساحات الإعلانية'
    ]) {
      await tester.tap(find.text(label));
      await tester.pump();
    }
    expect(destinations, ['subscriptions', 'wallet', 'payments', 'spaces']);
  });

  testWidgets('missing subscription uses the no-package wording',
      (tester) async {
    final locale = AppLocalization(const Locale('ar'));
    await tester.runAsync(locale.load);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(
            value: FinanceSplashFake()),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          LoadedLocale(locale),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: VendorAccountOverviewContent(
            data: const {},
            onRetry: () {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('لا توجد باقة حالية'), findsOneWidget);
    expect(find.text('لا يوجد اشتراك'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(2));
  });

  testWidgets('grid uses four columns wide, two narrow and one at large text',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpContent(
      tester,
      VendorAccountOverviewContent(
        data: const {
          'subscription': {'package_name': 'Gold'},
        },
        onRetry: () {},
      ),
      width: 1000,
    );
    expect(find.byType(IntrinsicHeight), findsOneWidget);
    expect(find.byType(FadeSlideIn), findsNWidgets(4));

    await pumpContent(
      tester,
      VendorAccountOverviewContent(
        data: const {
          'subscription': {'package_name': 'Gold'},
        },
        onRetry: () {},
      ),
      width: 380,
    );
    expect(find.byType(IntrinsicHeight), findsNWidgets(2));

    await pumpContent(
      tester,
      VendorAccountOverviewContent(
        data: const {
          'subscription': {'package_name': 'Gold'},
        },
        onRetry: () {},
      ),
      width: 380,
      textScale: 1.6,
    );
    expect(find.byType(IntrinsicHeight), findsNWidgets(4));
  });
}
