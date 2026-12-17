import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/widgets/stockout_product_card_widget.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/restock/controllers/restock_controller.dart';
import 'package:sixvalley_vendor_app/features/restock/domain/services/restock_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash() : super(serviceInterface: _SplashService());

  final ConfigModel _config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..currencySymbolPosition = 'right';

  @override
  ConfigModel get configModel => _config;

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);

  @override
  CurrencyList get usdCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

class _ProductService extends Fake implements ProductServiceInterface {}

class _RestockService extends Fake implements RestockServiceInterface {}

class _Profile extends ChangeNotifier implements ProfileController {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Harness {
  _Harness(this.localization);
  final AppLocalization localization;
}

Future<_Harness> _pump(WidgetTester tester, Product product) async {
  await tester.binding.setSurfaceSize(const Size(800, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final localization = AppLocalization(const Locale('en'));
  await tester.runAsync(localization.load);
  final splash = _Splash();
  final theme = ThemeController(sharedPreferences: null);
  final localizationController =
      LocalizationController(sharedPreferences: prefs);
  final productController =
      ProductController(productServiceInterface: _ProductService());
  final restockController =
      RestockController(restockServiceInterface: _RestockService());
  final profile = _Profile();
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  addTearDown(localizationController.dispose);
  addTearDown(productController.dispose);
  addTearDown(restockController.dispose);
  addTearDown(profile.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<LocalizationController>.value(
          value: localizationController),
      ChangeNotifierProvider<ProductController>.value(value: productController),
      ChangeNotifierProvider<RestockController>.value(value: restockController),
      ChangeNotifierProvider<ProfileController>.value(value: profile),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: light,
      locale: const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: [
        LoadedLocale(localization),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: StockOutProductWidget(productModel: product)),
    ),
  ));
  await tester.pumpAndSettle();
  return _Harness(localization);
}

void main() {
  testWidgets('stock-out card shows product details, stock and variations',
      (tester) async {
    final product = Product(
      id: 8,
      name: 'Gauze Roll',
      unitPrice: 25,
      discount: 0,
      currentStock: 0,
      variation: [
        Variation(type: 'Small', price: 25, sku: 'S', qty: 1),
        Variation(type: 'Large', price: 40, sku: 'L', qty: 2),
      ],
    );
    final harness = await _pump(tester, product);
    expect(tester.takeException(), isNull);
    final tr = harness.localization.translate;
    expect(find.text('Gauze Roll'), findsOneWidget);
    expect(find.text('0 ${tr('stock_out')}'), findsOneWidget);
    expect(find.text('2 ${tr('variation')}'), findsOneWidget);
  });

  testWidgets('in-stock variation count is labelled as in stock',
      (tester) async {
    final product = Product(
      id: 9,
      name: 'Bandage',
      unitPrice: 10,
      discount: 0,
      currentStock: 4,
      variation: [Variation(type: 'One', price: 10, sku: '1', qty: 4)],
    );
    final harness = await _pump(tester, product);
    expect(tester.takeException(), isNull);
    final tr = harness.localization.translate;
    expect(find.text('4 ${tr('in_stock')}'), findsOneWidget);
    expect(find.text('1 ${tr('variation')}'), findsOneWidget);
  });

  testWidgets('a product without a variation list still renders',
      (tester) async {
    final product = Product(
      id: 10,
      name: 'Simple product',
      unitPrice: 10,
      discount: 0,
      currentStock: 0,
      variation: null,
    );
    final harness = await _pump(tester, product);
    expect(tester.takeException(), isNull);
    final tr = harness.localization.translate;
    expect(find.text('Simple product'), findsOneWidget);
    expect(find.textContaining(tr('variation')!), findsNothing);
  });
}
