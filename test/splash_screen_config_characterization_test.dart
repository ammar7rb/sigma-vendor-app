import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/auth_screen.dart';
import 'package:sixvalley_vendor_app/features/maintenance/maintenance_screen.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/screens/splash_screen.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

class _KeyLabels extends AppLocalization {
  _KeyLabels(super.locale);

  @override
  String? translate(String? key) => key;
}

class _KeyLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _KeyLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_KeyLabels(locale));
  @override
  bool shouldReload(_KeyLabelsDelegate oldDelegate) => false;
}

class _FakeSplashController extends Fake
    with ChangeNotifier
    implements SplashController {
  _FakeSplashController({ConfigModel? config}) : _config = config;
  final ConfigModel? _config;
  final List<String> calls = [];
  bool result = true;
  Completer<bool>? pending;

  @override
  ConfigModel? get configModel => _config;

  @override
  Future<bool> initConfig() {
    calls.add('initConfig');
    return pending?.future ?? Future<bool>.value(result);
  }

  @override
  Future<void> getBusinessPagesList(String type) async {
    calls.add('getBusinessPagesList:$type');
  }

  @override
  void initShippingTypeList(BuildContext context, String type) {
    calls.add('initShippingTypeList:$type');
  }

  @override
  void setMaintenanceContext(BuildContext context) {}

  @override
  void removeMaintenanceContext() {}
}

class _FakeAuthController extends Fake
    with ChangeNotifier
    implements AuthController {
  final List<String> calls = [];
  bool loggedIn = false;
  bool _unAuthorized = false;
  Completer<void>? tokenCompleter;

  @override
  void setUnAuthorize(bool value, {bool update = false}) {
    _unAuthorized = value;
    calls.add('setUnAuthorize:$value:$update');
  }

  @override
  bool get isUnAuthorize => _unAuthorized;

  @override
  bool isLoggedIn() => loggedIn;

  @override
  Future<void> updateToken(BuildContext context) {
    calls.add('updateToken');
    return tokenCompleter?.future ?? Future<void>.value();
  }

  @override
  String getUserEmail() => '';

  @override
  String getUserPassword() => '';

  @override
  bool get isActiveRememberMe => false;

  @override
  bool get isLoading => false;

  @override
  void toggleRememberMe() {}
}

Widget _wrap(_FakeSplashController splash, _FakeAuthController auth) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<AuthController>.value(value: auth),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const SplashScreen(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const connectivityStatus =
      MethodChannel('dev.fluttercommunity.plus/connectivity_status');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    messenger.setMockMethodCallHandler(connectivityStatus, (call) async => null);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(connectivityStatus, null);
  });

  test('compareVersions compares dot separated numeric parts', () {
    final state = SplashScreenState();
    expect(state.compareVersions('16.3', '16.3'), 0);
    expect(state.compareVersions('16.10', '16.3'), 1);
    expect(state.compareVersions('16.3.1', '16.3'), 1);
    expect(state.compareVersions('16.2', '16.3'), -1);
    expect(state.compareVersions('17', '16.3'), 1);
    expect(state.compareVersions('abc.2', '0.2'), 0);
    expect(state.compareVersions('0', '16.3'), -1);
  });

  test('ConfigModel constructor assigns every named field', () {
    final baseUrls = BaseUrls(productImageUrl: 'product-image');
    final staticUrls = StaticUrls(aboutUs: 'about-url');
    final currency = CurrencyList(id: 1, code: 'EGP', symbol: 'EGP', exchangeRate: 1);
    final language = Language(code: 'ar', name: 'Arabic');
    final color = ColorList(id: 2, name: 'Blue', code: '#00f');
    final faq = Faq(id: 3, question: 'Q?', answer: 'A');
    final refund = RefundPolicy(status: 1, content: 'refund');
    final returnPolicy = RefundPolicy(status: 1, content: 'return');
    final cancellation = RefundPolicy(status: 1, content: 'cancel');
    final logo = ImageFullUrl(key: 'logo', path: 'https://x/logo.png', status: 200);
    final version = SellerAppVersionControl(
      forAndroid: PlatformVersion(status: 1, version: '16.4', link: 'android'),
      forIos: PlatformVersion(status: 1, version: '16.5', link: 'ios'),
    );

    final model = ConfigModel(
      systemDefaultCurrency: 1,
      baseUrls: baseUrls,
      staticUrls: staticUrls,
      currencyList: [currency],
      languageList: [language],
      colors: [color],
      unit: ['pc'],
      aboutUs: 'about',
      privacyPolicy: 'privacy',
      faq: [faq],
      termsConditions: 'terms',
      refundPolicy: refund,
      returnPolicy: returnPolicy,
      cancellationPolicy: cancellation,
      currencyModel: 'single_currency',
      shippingMethod: 'area_wise',
      version: '2.0',
      forgotPasswordVerification: 'phone',
      countryCode: 'EG',
      decimalPointSettings: 2,
      brandSetting: '1',
      digitalProductSetting: '1',
      digitalPayment: true,
      cashOnDelivery: false,
      sellerRegistration: '1',
      companyPhone: '+2010',
      companyEmail: 'info@example.com',
      decimalPointSetting: 2,
      companyLogo: 'logo.png',
      companyLogoImage: logo,
      posActive: 1,
      mapApiStatus: 1,
      productMaxPriceRange: 999.5,
      sellerAppVersionControl: version,
      companyName: 'Sigma',
    );

    expect(model.systemDefaultCurrency, 1);
    expect(model.baseUrls, same(baseUrls));
    expect(model.baseUrls!.productImageUrl, 'product-image');
    expect(model.staticUrls, same(staticUrls));
    expect(model.staticUrls!.aboutUs, 'about-url');
    expect(model.currencyList, [currency]);
    expect(model.languageList, [language]);
    expect(model.colors, [color]);
    expect(model.unit, ['pc']);
    expect(model.aboutUs, 'about');
    expect(model.privacyPolicy, 'privacy');
    expect(model.faq, [faq]);
    expect(model.termsConditions, 'terms');
    expect(model.refundPolicy, same(refund));
    expect(model.returnPolicy, same(returnPolicy));
    expect(model.cancellationPolicy, same(cancellation));
    expect(model.currencyModel, 'single_currency');
    expect(model.shippingMethod, 'area_wise');
    expect(model.version, '2.0');
    expect(model.forgotPasswordVerification, 'phone');
    expect(model.countryCode, 'EG');
    expect(model.decimalPointSettings, 2);
    expect(model.brandSetting, '1');
    expect(model.digitalProductSetting, '1');
    expect(model.digitalPayment, true);
    expect(model.cashOnDelivery, false);
    expect(model.sellerRegistration, '1');
    expect(model.companyPhone, '+2010');
    expect(model.companyEmail, 'info@example.com');
    expect(model.decimalPointSetting, 2);
    expect(model.companyLogo, 'logo.png');
    expect(model.companyLogoImage, same(logo));
    expect(model.posActive, 1);
    expect(model.mapApiStatus, 1);
    expect(model.sellerAppVersionControl, same(version));
    expect(model.companyName, 'Sigma');
  });

  test('ConfigModel constructor keeps null optional policies and settings', () {
    final model = ConfigModel(companyName: 'Only');
    expect(model.companyName, 'Only');
    expect(model.systemDefaultCurrency, isNull);
    expect(model.refundPolicy, isNull);
    expect(model.returnPolicy, isNull);
    expect(model.cancellationPolicy, isNull);
    expect(model.brandSetting, isNull);
    expect(model.digitalProductSetting, isNull);
    expect(model.digitalPayment, isNull);
    expect(model.cashOnDelivery, isNull);
    expect(model.sellerRegistration, isNull);
    expect(model.companyPhone, isNull);
    expect(model.companyEmail, isNull);
    expect(model.sellerAppVersionControl, isNull);
  });

  test('ConfigModel.fromJson parses store, currency, theme, fees and tax',
      () {
    final model = ConfigModel.fromJson({
      'system_default_currency': 2,
      'base_urls': {'product_image_url': 'pu'},
      'static_urls': {'about_us': 'au'},
      'currency_list': [
        {'id': 2, 'code': 'USD', 'symbol': '\$', 'exchange_rate': 1.5}
      ],
      'language': [
        {'code': 'en', 'name': 'English'}
      ],
      'colors': [
        {'id': 3, 'name': 'Red', 'code': '#f00'}
      ],
      'unit': ['pc', 'kg'],
      'about_us': 'about',
      'privacy_policy': 'privacy',
      'faq': [
        {'id': 1, 'question': 'q?', 'answer': 'a'}
      ],
      'terms_&_conditions': 'terms',
      'refund_policy': {'status': '1', 'content': 'refund'},
      'return_policy': {'status': '1', 'content': 'return'},
      'cancellation_policy': {'status': '1', 'content': 'cancel'},
      'currency_model': 'single_currency',
      'shipping_method': 'area_wise',
      'software_version': '2.0',
      'vendor_forgot_password_method': 'phone',
      'country_code': 'EG',
      'decimal_point_settings': '2',
      'brand_setting': '1',
      'digital_product_setting': '1',
      'digital_payment': true,
      'cash_on_delivery': false,
      'seller_registration': '1',
      'company_phone': '+2010',
      'company_email': 'info@example.com',
      'company_name': 'Sigma',
      'pos_active': 1,
      'active_theme': 'theme_sigma_care',
      'minimum_order_amount_status': 1,
      'free_delivery_status': 0,
      'order_verification': 1,
      'free_delivery_responsibility': 'seller',
      'map_api_status': '1',
      'minimum_order_amount_by_seller': 1,
      'vendor_review_reply_status': 1,
      'maintenance_mode': {
        'maintenance_status': '1',
        'selected_maintenance_system': {'vendor_app': 1},
        'maintenance_messages': {
          'business_number': 1,
          'maintenance_message': 'maintenance',
          'message_body': 'body',
        },
      },
      'currency_symbol_position': 'right',
      'wallet_status': 1,
      'product_max_unit_price_range': '1000.5',
      'server_upload_max_filesize': '10M',
      'seller_app_version_control': {
        'for_android': {
          'status': '1',
          'version': '16.4',
          'link': 'https://android'
        }
      },
      'system_tax_type': 'flat',
      'system_tax_include_status': 1,
      'is_ai_features_enabled': 1,
      'vendor_forgot_password_sms_method': 'msg91',
      'system_image_file_upload_max_size': 2048,
      'system_general_file_upload_max_size': 4096,
      'vendor_can_edit_order_status': '1',
      'otp_resend_time': '60',
      'payment_methods': [
        {
          'key_name': 'paypal',
          'additional_datas': {
            'gateway_title': 'Paypal',
            'gateway_image': 'paypal.png'
          }
        }
      ],
      'offline_payment': {'name': 'Bank', 'image': 'bank.png'},
      'auction_entry_fee_amount_value': '5.5',
      'auction_feature_status': '1',
      'active_auction_for_vendor': '1',
    });

    expect(model.systemDefaultCurrency, 2);
    expect(model.baseUrls!.productImageUrl, 'pu');
    expect(model.staticUrls!.aboutUs, 'au');
    expect(model.currencyList!.single.code, 'USD');
    expect(model.currencyList!.single.exchangeRate, 1.5);
    expect(model.languageList!.single.code, 'en');
    expect(model.colors!.single.name, 'Red');
    expect(model.unit, ['pc', 'kg']);
    expect(model.aboutUs, 'about');
    expect(model.privacyPolicy, 'privacy');
    expect(model.faq!.single.question, 'q?');
    expect(model.termsConditions, 'terms');
    expect(model.refundPolicy!.content, 'refund');
    expect(model.returnPolicy!.content, 'return');
    expect(model.cancellationPolicy!.content, 'cancel');
    expect(model.currencyModel, 'single_currency');
    expect(model.shippingMethod, 'area_wise');
    expect(model.version, '2.0');
    expect(model.forgotPasswordVerification, 'phone');
    expect(model.countryCode, 'EG');
    expect(model.decimalPointSettings, 2);
    expect(model.brandSetting, '1');
    expect(model.digitalProductSetting, '1');
    expect(model.digitalPayment, true);
    expect(model.cashOnDelivery, false);
    expect(model.sellerRegistration, '1');
    expect(model.companyPhone, '+2010');
    expect(model.companyEmail, 'info@example.com');
    expect(model.companyName, 'Sigma');
    expect(model.posActive, 1);
    expect(model.activeTheme, 'theme_sigma_care');
    expect(model.minimumOrderAmountStatus, 1);
    expect(model.freeDeliveryStatus, 0);
    expect(model.orderVerification, 1);
    expect(model.freeDeliveryResponsibility, 'seller');
    expect(model.mapApiStatus, 1);
    expect(model.minimumOrderAmountStatusBySeller, 1);
    expect(model.reviewReplyStatus, true);
    expect(model.maintenanceModeData!.maintenanceStatus, 1);
    expect(
        model.maintenanceModeData!.selectedMaintenanceSystem!.vendorApp, 1);
    expect(
        model.maintenanceModeData!.maintenanceMessages!.maintenanceMessage,
        'maintenance');
    expect(model.currencySymbolPosition, 'right');
    expect(model.walletStatus, true);
    expect(model.productMaxPriceRange, 1000.5);
    expect(model.serverUploadMaxFileSize, '10M');
    expect(model.sellerAppVersionControl!.forAndroid!.version, '16.4');
    expect(model.sellerAppVersionControl!.forAndroid!.status, 1);
    expect(model.sellerAppVersionControl!.forIos, isNull);
    expect(model.systemTaxType, 'flat');
    expect(model.systemTaxIncludeStatus, 1);
    expect(model.isAiFeatureActive, 1);
    expect(model.vendorForgotPasswordSmsMethod, 'msg91');
    expect(model.systemImageFileUploadMaxSize, 2048);
    expect(model.systemGeneralFileUploadMaxSize, 4096);
    expect(model.canVendorEditOrder, 1);
    expect(model.otpResendTime, 60);
    expect(model.paymentMethods!.single.keyName, 'paypal');
    expect(model.paymentMethods!.single.additionalDatas!.gatewayTitle, 'Paypal');
    expect(model.offlinePayment!.name, 'Bank');
    expect(model.auctionEntryFeeAmount, 5.5);
    expect(model.isAuctionFeatureEnabled, true);
    expect(model.activeAuctionForVendor, true);
  });

  test('ConfigModel.fromJson tolerates omitted optional sections', () {
    final model = ConfigModel.fromJson({'colors': [], 'unit': []});
    expect(model.systemDefaultCurrency, isNull);
    expect(model.currencyList, isNull);
    expect(model.languageList, isNull);
    expect(model.refundPolicy, isNull);
    expect(model.posActive, 0);
    expect(model.walletStatus, false);
    expect(model.paymentMethods, isNull);
    expect(model.offlinePayment, isNull);
    expect(model.auctionEntryFeeAmount, isNull);
    expect(model.isAuctionFeatureEnabled, false);
    expect(model.activeAuctionForVendor, false);
    expect(model.sellerAppVersionControl, isNull);
    expect(model.maintenanceModeData, isNull);
    expect(model.canVendorEditOrder, 0);
    expect(model.otpResendTime, isNull);
    expect(model.productMaxPriceRange, isNull);
  });

  test('En constructor assigns every named field', () {
    final en = En(
      home: 'home',
      signIn: 'sign_in',
      myCart: 'my_cart',
      shippingMethod: 'shipping_method',
      banner: 'banner',
      addMainBanner: 'add_main_banner',
      addFooterBanner: 'add_footer_banner',
      mainBannerForm: 'main_banner_form',
      bannerUrl: 'banner_url',
      bannerType: 'banner_type',
      published: 'published',
      mainBannerImage: 'main_banner_image',
      footerBannerForm: 'footer_banner_form',
      footerBannerImage: 'footer_banner_image',
      bannerTable: 'banner_table',
      bannerPhoto: 'banner_photo',
      categories: 'categories',
      allCategories: 'all_categories',
      latestProducts: 'latest_products',
      moreProducts: 'more_products',
      brands: 'brands',
      brandUpdate: 'brand_update',
      viewAll: 'view_all',
      brand: 'brand',
      brandForm: 'brand_form',
      name: 'name',
      brandLogo: 'brand_logo',
      brandTable: 'brand_table',
      sl: 'sl',
      image: 'image',
      action: 'action',
      save: 'save',
      update: 'update',
      category: 'category',
      icon: 'icon',
      categoryForm: 'category_form',
      categoryTable: 'category_table',
      slug: 'slug',
      subCategory: 'sub_category',
      subCategoryForm: 'sub_category_form',
      subCategoryTable: 'sub_category_table',
      selectCategoryName: 'select_category_name',
      cashOnDelivery: 'cash_on_delivery',
      sslCommerzPayment: 'ssl_commerz_payment',
      paypal: 'paypal',
      stripe: 'stripe',
      paytm: 'paytm',
    );

    expect(en.home, 'home');
    expect(en.signIn, 'sign_in');
    expect(en.myCart, 'my_cart');
    expect(en.shippingMethod, 'shipping_method');
    expect(en.banner, 'banner');
    expect(en.addMainBanner, 'add_main_banner');
    expect(en.addFooterBanner, 'add_footer_banner');
    expect(en.mainBannerForm, 'main_banner_form');
    expect(en.bannerUrl, 'banner_url');
    expect(en.bannerType, 'banner_type');
    expect(en.published, 'published');
    expect(en.mainBannerImage, 'main_banner_image');
    expect(en.footerBannerForm, 'footer_banner_form');
    expect(en.footerBannerImage, 'footer_banner_image');
    expect(en.bannerTable, 'banner_table');
    expect(en.bannerPhoto, 'banner_photo');
    expect(en.categories, 'categories');
    expect(en.allCategories, 'all_categories');
    expect(en.latestProducts, 'latest_products');
    expect(en.moreProducts, 'more_products');
    expect(en.brands, 'brands');
    expect(en.brandUpdate, 'brand_update');
    expect(en.viewAll, 'view_all');
    expect(en.brand, 'brand');
    expect(en.brandForm, 'brand_form');
    expect(en.name, 'name');
    expect(en.brandLogo, 'brand_logo');
    expect(en.brandTable, 'brand_table');
    expect(en.sl, 'sl');
    expect(en.image, 'image');
    expect(en.action, 'action');
    expect(en.save, 'save');
    expect(en.update, 'update');
    expect(en.category, 'category');
    expect(en.icon, 'icon');
    expect(en.categoryForm, 'category_form');
    expect(en.categoryTable, 'category_table');
    expect(en.slug, 'slug');
    expect(en.subCategory, 'sub_category');
    expect(en.subCategoryForm, 'sub_category_form');
    expect(en.subCategoryTable, 'sub_category_table');
    expect(en.selectCategoryName, 'select_category_name');
    expect(en.cashOnDelivery, 'cash_on_delivery');
    expect(en.sslCommerzPayment, 'ssl_commerz_payment');
    expect(en.paypal, 'paypal');
    expect(en.stripe, 'stripe');
    expect(en.paytm, 'paytm');

    final empty = En(home: 'only-home');
    expect(empty.home, 'only-home');
    expect(empty.signIn, isNull);
    expect(empty.paytm, isNull);
  });

  test('ConfigModel constructor forwards productMaxPriceRange', () {
    final model = ConfigModel(productMaxPriceRange: 999.5);
    expect(model.productMaxPriceRange, 999.5);
  });

  testWidgets('splash renders the animated logo and stops when config fails',
      (tester) async {
    final splash = _FakeSplashController(config: ConfigModel())..result = false;
    final auth = _FakeAuthController();
    addTearDown(splash.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(splash, auth));
    await tester.pump();

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(FadeTransition), findsWidgets);
    expect(splash.calls, ['initConfig']);
    expect(auth.calls, ['setUnAuthorize:false:false']);

    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(splash.calls, ['initConfig']);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'splash success loads pages and shipping types then opens maintenance',
      (tester) async {
    final config = ConfigModel()
      ..maintenanceModeData = MaintenanceMode(
        maintenanceStatus: 1,
        selectedMaintenanceSystem: SelectedMaintenanceSystem(vendorApp: 1),
        maintenanceMessages: MaintenanceMessages(businessNumber: 0, businessEmail: 0),
      );
    final splash = _FakeSplashController(config: config);
    final auth = _FakeAuthController();
    addTearDown(splash.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(splash, auth));
    await tester.pump();

    expect(splash.calls,
        ['initConfig', 'getBusinessPagesList:default', 'initShippingTypeList:']);
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 999));
    expect(find.byType(MaintenanceScreen), findsNothing);

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(MaintenanceScreen), findsOneWidget);
    expect(find.text('maintenance_title'), findsOneWidget);
    expect(find.text('maintenance_body'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('splash without maintenance opens the auth screen when logged out',
      (tester) async {
    final splash = _FakeSplashController(config: ConfigModel());
    final auth = _FakeAuthController();
    addTearDown(splash.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(splash, auth));
    await tester.pump();
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('login'), findsWidgets);
    expect(auth.calls, contains('setUnAuthorize:true:false'));

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('splash refreshes the token before leaving when logged in',
      (tester) async {
    final splash = _FakeSplashController(config: ConfigModel());
    final auth = _FakeAuthController()
      ..loggedIn = true
      ..tokenCompleter = Completer<void>();
    addTearDown(splash.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(splash, auth));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(auth.calls, contains('updateToken'));
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('disposing before the timer fires cancels scheduled navigation',
      (tester) async {
    final splash = _FakeSplashController(config: ConfigModel());
    final auth = _FakeAuthController();
    addTearDown(splash.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(splash, auth));
    await tester.pump();
    expect(splash.calls, contains('getBusinessPagesList:default'));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));

    expect(splash.calls, ['initConfig', 'getBusinessPagesList:default', 'initShippingTypeList:']);
    expect(auth.calls, isNot(contains('updateToken')));
  });

  testWidgets('config completing after dispose schedules no navigation',
      (tester) async {
    final splash = _FakeSplashController(config: ConfigModel())
      ..pending = Completer<bool>();
    final auth = _FakeAuthController();
    addTearDown(splash.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(splash, auth));
    await tester.pump();
    expect(splash.calls, ['initConfig']);

    await tester.pumpWidget(const SizedBox());
    splash.pending!.complete(true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(splash.calls, ['initConfig']);
    expect(auth.calls, ['setUnAuthorize:false:false']);
  });

  testWidgets('token refresh completing after dispose does not navigate',
      (tester) async {
    final splash = _FakeSplashController(config: ConfigModel());
    final auth = _FakeAuthController()
      ..loggedIn = true
      ..tokenCompleter = Completer<void>();
    addTearDown(splash.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(splash, auth));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(auth.calls, contains('updateToken'));

    await tester.pumpWidget(const SizedBox());
    auth.tokenCompleter!.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  });
}
