import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_xlider/flutter_xlider.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/widgets/product_price_range_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash() : super(serviceInterface: _SplashService()) {
    _config.productMaxPriceRange = 100;
  }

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

void main() {
  testWidgets('price range renders slider values and syncs slider dragging',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final localization = AppLocalization(const Locale('en'));
    await tester.runAsync(localization.load);
    final splash = _Splash();
    final controller =
        ProductController(productServiceInterface: _ProductService())
          ..setPriceRange(10, 50);
    final minController = TextEditingController(text: '10');
    final maxController = TextEditingController(text: '50');
    addTearDown(splash.dispose);
    addTearDown(controller.dispose);
    addTearDown(minController.dispose);
    addTearDown(maxController.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ProductController>.value(value: controller),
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
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProductPriceRangeWidget(
              minPriceController: minController,
              maxPriceController: maxController,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(FlutterSlider), findsOneWidget);
    expect(find.text(localization.translate('min')!), findsOneWidget);
    expect(find.text(localization.translate('max')!), findsOneWidget);
    expect(minController.text, '10');
    expect(maxController.text, '50');

    final slider =
        tester.widget<FlutterSlider>(find.byType(FlutterSlider));
    expect(slider.values, [10.0, 50.0]);
    expect(slider.max, 100.0);
    expect(slider.min, 0.0);

    (slider.onDragging as dynamic)(0, 15.0, 60.0);
    await tester.pump();
    expect(minController.text, '15');
    expect(maxController.text, '60');
    expect(controller.minPrice, 15);
    expect(controller.maxPrice, 60);
    expect(controller.isPriceRangeValid, isTrue);
  });

  testWidgets('text fields validate and update the price range',
      (tester) async {
    final localization = AppLocalization(const Locale('en'));
    await tester.runAsync(localization.load);
    final splash = _Splash();
    final controller =
        ProductController(productServiceInterface: _ProductService())
          ..setPriceRange(10, 50);
    final minController = TextEditingController(text: '10');
    final maxController = TextEditingController(text: '50');
    addTearDown(splash.dispose);
    addTearDown(controller.dispose);
    addTearDown(minController.dispose);
    addTearDown(maxController.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ProductController>.value(value: controller),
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
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProductPriceRangeWidget(
              minPriceController: minController,
              maxPriceController: maxController,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));

    await tester.enterText(fields.at(0), '20');
    await tester.pump();
    expect(controller.minPrice, 20);
    expect(controller.maxPrice, 50);
    expect(controller.isPriceRangeValid, isTrue);

    await tester.enterText(fields.at(1), '150');
    await tester.pump();
    expect(controller.isPriceRangeValid, isFalse);
    expect(controller.invalidMinPrice, 20);
    expect(controller.invalidMaxPrice, 150);

    await tester.enterText(fields.at(0), '200');
    await tester.pump();
    expect(controller.isPriceRangeValid, isFalse);
    expect(controller.invalidMinPrice, 200);
    expect(controller.invalidMaxPrice, 150);
  });

  testWidgets('null controller prices default to zero and max range',
      (tester) async {
    final localization = AppLocalization(const Locale('en'));
    await tester.runAsync(localization.load);
    final splash = _Splash();
    final controller =
        ProductController(productServiceInterface: _ProductService());
    final minController = TextEditingController(text: '0');
    final maxController = TextEditingController(text: '100');
    addTearDown(splash.dispose);
    addTearDown(controller.dispose);
    addTearDown(minController.dispose);
    addTearDown(maxController.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ProductController>.value(value: controller),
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
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProductPriceRangeWidget(
              minPriceController: minController,
              maxPriceController: maxController,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final slider =
        tester.widget<FlutterSlider>(find.byType(FlutterSlider));
    expect(slider.values, [0.0, 100.0]);
  });
}
