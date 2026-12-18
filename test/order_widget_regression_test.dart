import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/home/widgets/order_widget.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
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
  _Wallet() : super(walletServiceInterface: _NoopWalletService());
  @override
  Map<String, dynamic>? get dashboardOverview => null;
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  final locale = AppLocalization(const Locale('ar'));
  await tester.runAsync(locale.load);
  final splash = FinanceSplashFake();
  final theme = ThemeController(sharedPreferences: null);
  final wallet = _Wallet();
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  addTearDown(wallet.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<WalletController>.value(value: wallet),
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
      home: Scaffold(body: child),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('non-map portion entries do not crash the order card',
      (tester) async {
    final order = Order.fromJson({
      'id': 12,
      'order_status': 'delivered',
      'order_amount': 10,
      'fulfillment_eligibility': {
        'portions': ['oops']
      },
    });
    await _pump(tester, OrderWidget(orderModel: order));
    expect(tester.takeException(), isNull);
    expect(find.byType(OrderWidget), findsOneWidget);
    expect(find.text('تم التوصيل'), findsOneWidget);
  });

  testWidgets('a non-list portions field does not crash the order card',
      (tester) async {
    final order = Order.fromJson({
      'id': 13,
      'order_status': 'delivered',
      'order_amount': 10,
      'fulfillment_eligibility': {'portions': 'bad'},
    });
    await _pump(tester, OrderWidget(orderModel: order));
    expect(tester.takeException(), isNull);
    expect(find.byType(OrderWidget), findsOneWidget);
    expect(find.text('تم التسليم'), findsOneWidget);
  });

  testWidgets('tooltip controller is disposed when the order card leaves tree',
      (tester) async {
    final order = Order.fromJson({
      'id': 14,
      'order_status': 'delivered',
      'order_amount': 10,
      'edited_status': 1,
      'edit_due_amount': 5,
    });
    await _pump(tester, OrderWidget(orderModel: order));
    final tooltip = tester.widget<JustTheTooltip>(find.byType(JustTheTooltip));
    final controller = tooltip.controller!;
    await tester.pumpWidget(const SizedBox());
    expect(() => controller.addListener(() {}), throwsA(isA<FlutterError>()));
  });
}
