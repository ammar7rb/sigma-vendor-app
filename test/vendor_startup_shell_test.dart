import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/common/controller/show_bottom_sheet_controller.dart';
import 'package:sixvalley_vendor_app/common/controller/tutorial_controller.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/widgets/cookies_widget.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/services/shop_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/screens/splash_screen.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

class _ShopServiceFake implements ShopServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ProductServiceFake implements ProductServiceInterface {
  bool showCookies = false;
  int productCount = -2;

  @override
  bool isShowCookies() => showCookies;

  @override
  Future<void> setIsShowCookies() async {}

  @override
  Future<dynamic> getStockLimitStatus() async => ApiResponse.withSuccess(
      Response(
          requestOptions: RequestOptions(path: '/stock-limit'),
          statusCode: 200,
          data: {'status': 'low', 'product_count': productCount}));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AuthServiceFake implements AuthServiceInterface {
  bool loggedIn = false;

  @override
  bool isLoggedIn() => loggedIn;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashServiceFake implements SplashServiceInterface {
  final Completer<ApiResponse> config = Completer<ApiResponse>();

  @override
  Future<ApiResponse> getConfig() => config.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Shell {
  final ProductController product;
  final AuthController auth;
  final ShowBottomSheetController bottomSheet;

  _Shell({required this.product, required this.auth, required this.bottomSheet});
}

Future<_Shell> _pumpMyApp(WidgetTester tester,
    {bool loggedIn = true, bool showCookies = false, int productCount = -2}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final productService = _ProductServiceFake()
    ..showCookies = showCookies
    ..productCount = productCount;
  final authService = _AuthServiceFake()..loggedIn = loggedIn;
  final splash = SplashController(serviceInterface: _SplashServiceFake());
  final auth = AuthController(authServiceInterface: authService);
  final localization = LocalizationController(sharedPreferences: prefs);
  final shop = ShopController(shopServiceInterface: _ShopServiceFake());
  final product = ProductController(productServiceInterface: productService);
  final bottomSheet = ShowBottomSheetController();
  final tutorial = TutorialController();
  addTearDown(splash.dispose);
  addTearDown(auth.dispose);
  addTearDown(localization.dispose);
  addTearDown(shop.dispose);
  addTearDown(product.dispose);
  addTearDown(bottomSheet.dispose);
  addTearDown(tutorial.dispose);
  await tester.runAsync(() async {
    await AppLocalization(const Locale('ar')).load();
    await GlobalMaterialLocalizations.delegate.load(const Locale('ar'));
    await GlobalWidgetsLocalizations.delegate.load(const Locale('ar'));
    await GlobalCupertinoLocalizations.delegate.load(const Locale('ar'));
  });
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<LocalizationController>.value(
            value: localization),
        ChangeNotifierProvider<ShopController>.value(value: shop),
        ChangeNotifierProvider<ProductController>.value(value: product),
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ShowBottomSheetController>.value(
            value: bottomSheet),
        ChangeNotifierProvider<TutorialController>.value(value: tutorial),
      ],
      child: const MyApp()));
  await tester.pump();
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1000));
  await tester.pump();
  return _Shell(product: product, auth: auth, bottomSheet: bottomSheet);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const connectivityStatus =
      MethodChannel('dev.fluttercommunity.plus/connectivity_status');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(connectivityStatus, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(connectivityStatus, null);
  });

  testWidgets('MyApp configures MaterialApp and wraps content without text scaling',
      (tester) async {
    await _pumpMyApp(tester);
    expect(tester.takeException(), isNull);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, AppConstants.appName);
    expect(app.debugShowCheckedModeBanner, isFalse);
    expect(app.themeMode, ThemeMode.light);
    expect(app.theme, same(light));
    expect(app.navigatorKey, same(navigatorKey));
    expect(app.locale, const Locale('ar', 'SA'));
    expect(
        app.supportedLocales,
        [
          for (final language in AppConstants.languages)
            Locale(language.languageCode!, language.countryCode)
        ]);
    expect(app.localizationsDelegates, hasLength(4));
    expect(app.localizationsDelegates, contains(AppLocalization.delegate));
    expect(app.localizationsDelegates,
        contains(GlobalMaterialLocalizations.delegate));
    expect(app.navigatorObservers, hasLength(1));
    expect(app.home, isA<SplashScreen>());
    expect(find.byType(SplashScreen), findsOneWidget);
    final mediaQueries = tester.widgetList<MediaQuery>(find.byType(MediaQuery));
    expect(
        mediaQueries.any((m) => m.data.textScaler == TextScaler.noScaling), isTrue);
    final safeAreas = tester.widgetList<SafeArea>(find.byType(SafeArea));
    expect(safeAreas.any((safe) => safe.top == false), isTrue);
    expect(find.byType(CookiesWidget), findsNothing);
  });

  testWidgets('bottom sheet observer tracks modal overlays and page routes',
      (tester) async {
    final shell = await _pumpMyApp(tester);
    final navigator = navigatorKey.currentState!;
    expect(shell.bottomSheet.isBottomSheetOpen, isFalse);

    Future<void> settleRoute() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    navigator.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('plain page'))));
    await settleRoute();
    expect(shell.bottomSheet.isBottomSheetOpen, isFalse);
    navigator.pop();
    await settleRoute();

    showModalBottomSheet<void>(
        context: navigatorKey.currentContext!,
        builder: (_) => const SizedBox(height: 120));
    await settleRoute();
    expect(shell.bottomSheet.isBottomSheetOpen, isTrue);
    navigator.pop();
    await settleRoute();
    expect(shell.bottomSheet.isBottomSheetOpen, isFalse);

    showDialog<void>(
        context: navigatorKey.currentContext!,
        builder: (_) => const AlertDialog(title: Text('dialog')));
    await settleRoute();
    expect(shell.bottomSheet.isBottomSheetOpen, isTrue);
    navigator.pop();
    await settleRoute();
    expect(shell.bottomSheet.isBottomSheetOpen, isFalse);

    showModalBottomSheet<void>(
        context: navigatorKey.currentContext!,
        builder: (_) => const SizedBox(height: 120));
    await settleRoute();
    expect(shell.bottomSheet.isBottomSheetOpen, isTrue);
    navigator.pushReplacement(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('replaced'))));
    await settleRoute();
    expect(shell.bottomSheet.isBottomSheetOpen, isFalse);
    expect(find.text('replaced'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cookies warning appears for a logged in seller with low stock',
      (tester) async {
    final shell = await _pumpMyApp(tester,
        loggedIn: true, showCookies: false, productCount: -2);
    final context = tester.element(find.byType(MyApp));
    await tester.runAsync(() async {
      await shell.product.getStockLimitStatus(context);
    });
    await tester.pump();
    expect(find.byType(CookiesWidget), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      await shell.product.setShowCookies();
    });
    await tester.pump();
    expect(find.byType(CookiesWidget), findsNothing);
    expect(shell.product.showCookies, isFalse);
  });

  testWidgets('cookies warning stays hidden for guests', (tester) async {
    final shell = await _pumpMyApp(tester,
        loggedIn: false, showCookies: false, productCount: -2);
    final context = tester.element(find.byType(MyApp));
    await tester.runAsync(() async {
      await shell.product.getStockLimitStatus(context);
    });
    await tester.pump();
    expect(shell.product.stockLimitStatus, isNotNull);
    expect(find.byType(CookiesWidget), findsNothing);
  });
}
