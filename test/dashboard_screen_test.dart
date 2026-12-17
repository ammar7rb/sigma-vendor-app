import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/ai/controllers/ai_controller.dart';
import 'package:sixvalley_vendor_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/category_service_interface.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_info.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/features/transaction/controllers/transaction_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash({int aiActive = 0}) : super(serviceInterface: _SplashService()) {
    _config.isAiFeatureActive = aiActive;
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

class _CategoryService extends Fake implements CategoryServiceInterface {
  _CategoryService(this.calls);
  final List<String> calls;

  @override
  Future<dynamic> getCategoryList(String languageCode) async {
    calls.add('category.getCategoryList:$languageCode');
    return ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/categories'),
      statusCode: 200,
      data: [],
    ));
  }
}

class _Profile extends ChangeNotifier implements ProfileController {
  final List<String> calls;
  _Profile(this.calls);

  @override
  int? get userId => 102;

  @override
  ProfileInfoModel? get userInfoModel => null;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getSellerInfo) {
      calls.add('profile.getSellerInfo');
      return Future<ResponseModel>.value(ResponseModel(true, 'ok'));
    }
    return super.noSuchMethod(invocation);
  }
}

class _Digital extends ChangeNotifier implements DigitalProductController {
  final List<String> calls;
  _Digital(this.calls);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getDigitalAuthor) {
      calls.add('digital.getDigitalAuthor');
      return Future<void>.value();
    }
    if (invocation.memberName == #getPublishingHouse) {
      calls.add('digital.getPublishingHouse');
      return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

class _Cart extends ChangeNotifier implements CartController {
  final List<String> calls;
  _Cart(this.calls);

  @override
  void getCartData() {
    calls.add('cart.getCartData');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Shop extends ChangeNotifier implements ShopController {
  final List<String> calls;
  _Shop(this.calls);

  @override
  Future<ResponseModel> getShopInfo() async {
    calls.add('shop.getShopInfo');
    return ResponseModel(true, 'ok');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Transaction extends ChangeNotifier implements TransactionController {
  final List<String> calls;
  _Transaction(this.calls);

  @override
  Future<void> getTransactionList(
      BuildContext context, dynamic status, dynamic from, dynamic to) async {
    calls.add('transaction.getTransactionList:$status:$from:$to');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Wallet extends ChangeNotifier implements WalletController {
  final List<String> calls;
  _Wallet(this.calls);

  @override
  Map<String, dynamic>? get dashboardOverview => null;

  @override
  bool get overviewLoading => false;

  @override
  bool get overviewFailed => false;

  @override
  Future<void> getPaymentInfoList() async {
    calls.add('wallet.getPaymentInfoList');
  }

  @override
  Future<void> getSellerDashboardOverview() async {
    calls.add('wallet.getSellerDashboardOverview');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Ai extends ChangeNotifier implements AiController {
  final List<String> calls;
  _Ai(this.calls);

  @override
  Future<ApiResponse> generateLimitCheck() async {
    calls.add('ai.generateLimitCheck');
    return ApiResponse.withError(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Harness {
  _Harness(this.localization, this.calls);
  final AppLocalization localization;
  final List<String> calls;
}

Future<_Harness> _pump(WidgetTester tester, Widget screen,
    {int aiActive = 0}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final localization = AppLocalization(const Locale('en'));
  await tester.runAsync(localization.load);
  final calls = <String>[];
  final splash = _Splash(aiActive: aiActive);
  final theme = ThemeController(sharedPreferences: null);
  final localizationController =
      LocalizationController(sharedPreferences: prefs);
  final profile = _Profile(calls);
  final digital = _Digital(calls);
  final cart = _Cart(calls);
  final shop = _Shop(calls);
  final transaction = _Transaction(calls);
  final wallet = _Wallet(calls);
  final ai = _Ai(calls);
  final categoryService = _CategoryService(calls);
  final category = CategoryController(categoryServiceInterface: categoryService);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  addTearDown(localizationController.dispose);
  addTearDown(profile.dispose);
  addTearDown(digital.dispose);
  addTearDown(cart.dispose);
  addTearDown(shop.dispose);
  addTearDown(transaction.dispose);
  addTearDown(wallet.dispose);
  addTearDown(ai.dispose);
  addTearDown(category.dispose);
  addTearDown(VendorWorkspace.instance.stop);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<LocalizationController>.value(
          value: localizationController),
      ChangeNotifierProvider<ProfileController>.value(value: profile),
      ChangeNotifierProvider<DigitalProductController>.value(value: digital),
      ChangeNotifierProvider<CartController>.value(value: cart),
      ChangeNotifierProvider<ShopController>.value(value: shop),
      ChangeNotifierProvider<TransactionController>.value(value: transaction),
      ChangeNotifierProvider<WalletController>.value(value: wallet),
      ChangeNotifierProvider<AiController>.value(value: ai),
      ChangeNotifierProvider<CategoryController>.value(value: category),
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
      home: screen,
    ),
  ));
  await tester.pump();
  return _Harness(localization, calls);
}

void main() {
  testWidgets('initState loads dashboard data in order without AI when off',
      (tester) async {
    final harness = await _pump(tester, const DashboardScreen());
    expect(tester.takeException(), isNull);
    expect(
        harness.calls.take(8).toList(),
        [
          'profile.getSellerInfo',
          'digital.getDigitalAuthor',
          'digital.getPublishingHouse',
          'category.getCategoryList:sa',
          'cart.getCartData',
          'shop.getShopInfo',
          'transaction.getTransactionList:all::',
          'wallet.getPaymentInfoList',
        ]);
    expect(harness.calls, isNot(contains('ai.generateLimitCheck')));
    expect(find.byType(VendorBottomNavigation), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    VendorWorkspace.instance.stop();
  });

  testWidgets('AI limit check runs when the feature is active',
      (tester) async {
    final harness =
        await _pump(tester, const DashboardScreen(), aiActive: 1);
    expect(tester.takeException(), isNull);
    final paymentIndex = harness.calls.indexOf('wallet.getPaymentInfoList');
    final aiIndex = harness.calls.indexOf('ai.generateLimitCheck');
    expect(paymentIndex, greaterThanOrEqualTo(0));
    expect(aiIndex, paymentIndex + 1);
    await tester.pumpWidget(const SizedBox());
    VendorWorkspace.instance.stop();
  });

  testWidgets('showWelcome shows the vendor login snackbar',
      (tester) async {
    final harness = await _pump(
        tester, const DashboardScreen(showWelcome: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(
        find.text(harness.localization.translate('vendor_login_welcome')!),
        findsOneWidget);
    expect(
        find.text(harness.localization
            .translate('vendor_login_welcome_hint')!),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    VendorWorkspace.instance.stop();
  });
}
