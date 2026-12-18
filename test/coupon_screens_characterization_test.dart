import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_loader_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/textfeild/custom_text_feild_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/coupon/controllers/coupon_controller.dart';
import 'package:sixvalley_vendor_app/features/coupon/domain/models/coupon_model.dart';
import 'package:sixvalley_vendor_app/features/coupon/domain/services/coupon_service_interface.dart';
import 'package:sixvalley_vendor_app/features/coupon/screens/add_new_coupon_screen.dart';
import 'package:sixvalley_vendor_app/features/coupon/widgets/coupon_card_widget.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/customer_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';
import 'package:sixvalley_vendor_app/features/pos/screens/customer_search_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/services/profice_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

ApiResponse _ok(dynamic data, [int status = 200]) => ApiResponse.withSuccess(
    Response(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: status,
        data: data));

class _LoadedLocale extends LocalizationsDelegate<AppLocalization> {
  const _LoadedLocale(this.value);
  final AppLocalization value;
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) => SynchronousFuture(value);
  @override
  bool shouldReload(_LoadedLocale old) => false;
}

class _CouponServiceFake implements CouponServiceInterface {
  Completer<ApiResponse>? listCompleter;
  ApiResponse? listResponse;
  ApiResponse? addResponse;
  ApiResponse? deleteResponse;
  ApiResponse? statusResponse;
  ApiResponse? customerResponse;
  final List<int> listCalls = [];
  final List<Map<String, Object?>> addCalls = [];
  bool failDelete = false;
  final List<int?> deleteCalls = [];
  final List<List<Object?>> statusCalls = [];
  final List<String> customerCalls = [];

  @override
  Future<dynamic> getCouponList(int offset) {
    listCalls.add(offset);
    if (listCompleter != null) return listCompleter!.future;
    return Future.value(listResponse ??
        _ok({'total_size': 0, 'limit': 10, 'offset': 1, 'coupons': []}));
  }

  @override
  Future<dynamic> addNewCoupon(Coupons coupons, {bool update = false}) {
    addCalls.add({'coupons': coupons, 'update': update});
    return Future.value(addResponse ?? _ok({'ok': true}, 500));
  }

  @override
  Future<dynamic> deleteCoupon(int? id) {
    deleteCalls.add(id);
    if (failDelete) throw StateError('offline');
    return Future.value(deleteResponse ?? _ok({'ok': true}));
  }

  @override
  Future<dynamic> updateCouponStatus(int? id, int status) {
    statusCalls.add([id, status]);
    return Future.value(statusResponse ?? _ok({'ok': true}));
  }

  @override
  Future<dynamic> getCouponCustomerList(String search) {
    customerCalls.add(search);
    return Future.value(customerResponse ?? _ok({'customers': []}));
  }
}

class _CartServiceFake implements CartServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashServiceFake implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ProfileServiceFake implements ProfileServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashFake extends SplashController {
  _SplashFake(this._config) : super(serviceInterface: _SplashServiceFake());
  final ConfigModel? _config;
  @override
  ConfigModel? get configModel => _config;
  @override
  CurrencyList? get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'ج.م', exchangeRate: 1);
  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(code: 'USD', symbol: r'$', exchangeRate: 1);
}

class _ProfileFake extends ProfileController {
  _ProfileFake(this._id)
      : super(profileServiceInterface: _ProfileServiceFake());
  final int? _id;
  @override
  int? get userId => _id;
}

ConfigModel _config() {
  final config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
    companyPhone: '0100',
    companyEmail: 'support@sigma.test',
  );
  config.currencySymbolPosition = 'right';
  return config;
}

class _Host {
  _Host({int? profileUserId = 7, ConfigModel? config}) {
    coupon = CouponController(couponServiceInterface: couponService);
    cart = CartController(cartServiceInterface: _CartServiceFake());
    customer = CustomerController(cartServiceInterface: _CartServiceFake());
    splash = _SplashFake(config ?? _config());
    theme = ThemeController(sharedPreferences: null);
    profile = _ProfileFake(profileUserId);
  }
  final couponService = _CouponServiceFake();
  late final CouponController coupon;
  late final CartController cart;
  late final CustomerController customer;
  late final SplashController splash;
  late final ThemeController theme;
  late final ProfileController profile;

  void dispose() {
    coupon.dispose();
    cart.dispose();
    customer.dispose();
    splash.dispose();
    theme.dispose();
    profile.dispose();
  }

  Future<void> pump(
      WidgetTester tester, AppLocalization locale, Widget home) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<CouponController>.value(value: coupon),
        ChangeNotifierProvider<CartController>.value(value: cart),
        ChangeNotifierProvider<CustomerController>.value(value: customer),
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
        ChangeNotifierProvider<ProfileController>.value(value: profile),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: [
          _LoadedLocale(locale),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: home,
      ),
    ));
  }
}

Future<AppLocalization> _loadLocale(WidgetTester tester) async {
  final locale = AppLocalization(const Locale('en'));
  await tester.runAsync(locale.load);
  return locale;
}

Future<void> _clearSnackBars(WidgetTester tester) async {
  final messenger =
      tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first);
  messenger.clearSnackBars();
  await tester.pumpAndSettle();
}

Future<void> _tapSubmit(WidgetTester tester) async {
  await tester.tap(find.text('Submit'));
  await tester.pump();
}

Finder _fieldAt(int index) => find.descendant(
    of: find.byType(CustomTextFieldWidget).at(index),
    matching: find.byType(EditableText));

Future<void> _fillField(WidgetTester tester, int index, String text) async {
  await tester.enterText(_fieldAt(index), text);
  await tester.pump();
}

Coupons _coupon({
  int? id = 7,
  String addedBy = 'seller',
  String couponBearer = 'seller',
  int? sellerId = 1,
  String couponType = 'discount_on_purchase',
  String discountType = 'amount',
  double discount = 10,
  double minPurchase = 100,
  double maxDiscount = 20,
  int limit = 5,
  int status = 1,
  String startDate = '2026-05-01',
  String expireDate = '2026-05-31',
  String code = 'CODE10',
  String title = 'Summer Sale',
}) {
  return Coupons(
    id: id,
    addedBy: addedBy,
    couponType: couponType,
    couponBearer: couponBearer,
    sellerId: sellerId,
    customerId: 0,
    title: title,
    code: code,
    startDate: startDate,
    expireDate: expireDate,
    minPurchase: minPurchase,
    maxDiscount: maxDiscount,
    discount: discount,
    discountType: discountType,
    status: status,
    limit: limit,
  );
}

Future<void> _pumpCard(WidgetTester tester, _Host host,
    AppLocalization locale, Coupons coupon) async {
  await host.pump(
      tester,
      locale,
      Scaffold(
        body: SingleChildScrollView(
            child: CouponCardWidget(coupons: coupon, index: 0)),
      ));
  await tester.pumpAndSettle();
}

void main() {
  group('AddNewCouponScreen', () {
    testWidgets('shows loader until eligibility is checked, then quota lock',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      host.couponService.listCompleter = Completer<ApiResponse>();

      await host.pump(tester, locale, const AddNewCouponScreen());
      await tester.pump();

      expect(find.text('Coupon Setup'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(CustomTextFieldWidget), findsNothing);

      host.couponService.listCompleter!.complete(_ok({
        'coupon_entitlement': {
          'allowed': false,
          'limit': 2,
          'used': 2,
          'adjustment': 0,
          'remaining': 0,
        },
        'coupons': [],
      }));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      expect(find.text('Your current package has no coupons remaining.'),
          findsOneWidget);
      expect(find.text('View packages'), findsOneWidget);
      expect(find.byType(CustomTextFieldWidget), findsNothing);
      expect(host.couponService.listCalls, [1]);
      expect(host.couponService.customerCalls, ['']);
      expect(host.coupon.customerSelectedName, 'All Customer');
      expect(host.coupon.searchCustomerController.text, 'All Customer');
    });

    testWidgets('allows creation when entitlement is missing, allowed or failed',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);

      host.couponService.listResponse = _ok({'coupons': []});
      await host.pump(tester, locale, const AddNewCouponScreen());
      await tester.pumpAndSettle();
      expect(find.byType(CustomTextFieldWidget), findsNWidgets(5));
      expect(find.text('Submit'), findsOneWidget);
      expect(find.text('Coupon Title', findRichText: true), findsOneWidget);
      expect(find.text('Limit For Same User', findRichText: true), findsOneWidget);
      expect(find.text('Discount Amount', findRichText: true), findsOneWidget);
      expect(find.text('Maximum Discount', findRichText: true), findsNothing);
      expect(find.text('Select Date'), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));

      final allowedHost = _Host();
      addTearDown(allowedHost.dispose);
      allowedHost.couponService.listResponse = _ok({
        'coupon_entitlement': {
          'allowed': true,
          'limit': 5,
          'used': 1,
          'adjustment': 0,
          'remaining': 4,
        },
        'coupons': [],
      });
      await allowedHost.pump(tester, locale, const AddNewCouponScreen());
      await tester.pumpAndSettle();
      expect(find.byType(CustomTextFieldWidget), findsNWidgets(5));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));

      final failedHost = _Host();
      addTearDown(failedHost.dispose);
      failedHost.couponService.listResponse =
          _ok({'error': 'failed'}, 500);
      await failedHost.pump(tester, locale, const AddNewCouponScreen());
      await tester.pumpAndSettle();
      expect(find.byType(CustomTextFieldWidget), findsNWidgets(5));
      expect(failedHost.coupon.couponModel, isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('update mode prefills amount coupon fields from the model',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      final coupon = _coupon(
        id: 5,
        title: 'Summer Sale',
        code: 'SUMMER10',
        discountType: 'amount',
        discount: 12.5,
        minPurchase: 100,
        maxDiscount: 20,
        limit: 3,
        startDate: '2026-05-01',
        expireDate: '2026-05-31',
      );

      await host.pump(
          tester, locale, AddNewCouponScreen(coupons: coupon));
      await tester.pumpAndSettle();

      expect(host.couponService.listCalls, isEmpty);
      expect(host.couponService.customerCalls, ['']);
      expect(find.text('Update'), findsOneWidget);
      expect(find.text('Summer Sale'), findsOneWidget);
      expect(find.text('SUMMER10'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('12.50'), findsOneWidget);
      expect(find.text('100.00'), findsOneWidget);
      expect(find.text('2026-05-1'), findsOneWidget);
      expect(find.text('2026-05-31'), findsOneWidget);
      expect(host.coupon.startDate, DateTime(2026, 5, 1));
      expect(host.coupon.endDate, DateTime(2026, 5, 31));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('update mode keeps raw percentage discount and existing customer',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      host.coupon.setSelectedDiscountNameType('percentage');
      host.coupon.setCustomerInfo(3, 'Ahmed', false);
      host.coupon.searchCustomerController.text = 'Ahmed';
      final coupon = _coupon(
        id: 6,
        discountType: 'percentage',
        discount: 15.5,
        minPurchase: 50,
        maxDiscount: 10,
        limit: 2,
      );

      await host.pump(
          tester, locale, AddNewCouponScreen(coupons: coupon));
      await tester.pumpAndSettle();

      expect(find.text('15.5'), findsOneWidget);
      expect(find.text('50.00'), findsOneWidget);
      expect(find.text('10.00'), findsOneWidget);
      expect(find.text('Ahmed'), findsOneWidget);
      expect(find.text('Maximum Discount', findRichText: true), findsOneWidget);
      expect(host.couponService.listCalls, isEmpty);
    });

    testWidgets('toggles coupon type and discount type sections',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      host.couponService.listResponse = _ok({'coupons': []});
      await host.pump(tester, locale, const AddNewCouponScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Free Delivery').last);
      await tester.pumpAndSettle();
      expect(host.coupon.selectedCouponType, 'free_delivery');
      expect(find.text('Discount Amount', findRichText: true), findsNothing);
      expect(find.text('Discount Type', findRichText: false), findsNothing);
      expect(find.text('Maximum Discount', findRichText: true), findsNothing);
      expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discount on Purchase').last);
      await tester.pumpAndSettle();
      expect(host.coupon.selectedCouponType, 'discount_on_purchase');
      expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(2));

      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Percentage %').last);
      await tester.pumpAndSettle();
      expect(host.coupon.discountTypeName, 'percentage');
      expect(find.text('Discount Amount', findRichText: true), findsOneWidget);
      expect(find.text('Maximum Discount', findRichText: true), findsOneWidget);
      expect(find.byType(CustomTextFieldWidget), findsNWidgets(6));
    });

    testWidgets('generate code fills a 10 character alphanumeric code',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      host.couponService.listResponse = _ok({'coupons': []});
      await host.pump(tester, locale, const AddNewCouponScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Generate code'));
      await tester.pump();

      final values = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .map((e) => e.controller.text)
          .toList();
      final generated =
          values.where((v) => RegExp(r'^[A-Za-z0-9]{10}$').hasMatch(v)).toList();
      expect(generated, hasLength(1));
    });

    testWidgets('customer row shows selected customer and opens search screen',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      host.couponService.listResponse = _ok({'coupons': []});
      await host.pump(tester, locale, const AddNewCouponScreen());
      await tester.pumpAndSettle();

      expect(find.text('All Customer'), findsOneWidget);
      await tester.tap(find.text('All Customer'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerSearchScreen), findsOneWidget);
    });

    testWidgets('validates required fields in order', (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      host.couponService.listResponse = _ok({'coupons': []});
      await host.pump(tester, locale, const AddNewCouponScreen());
      await tester.pumpAndSettle();

      await _tapSubmit(tester);
      expect(find.text('Coupon title is required'), findsOneWidget);
      expect(host.couponService.addCalls, isEmpty);
      await _clearSnackBars(tester);

      await _fillField(tester, 0, '  Title  ');
      await _tapSubmit(tester);
      expect(find.text('Coupon Code is required'), findsOneWidget);
      await _clearSnackBars(tester);

      await _fillField(tester, 1, '  ABC123  ');
      await _tapSubmit(tester);
      expect(find.text('Limit is required'), findsOneWidget);
      await _clearSnackBars(tester);

      await _fillField(tester, 2, ' 5 ');
      await _tapSubmit(tester);
      expect(find.text('Amount is required'), findsOneWidget);
      await _clearSnackBars(tester);

      await _fillField(tester, 3, '10..');
      await _tapSubmit(tester);
      expect(find.text('Amount is required'), findsOneWidget);
      expect(host.couponService.addCalls, isEmpty);
      await _clearSnackBars(tester);

      await _fillField(tester, 3, ' 10 ');
      await _tapSubmit(tester);
      expect(find.text('Minimum purchase is required'), findsOneWidget);
      await _clearSnackBars(tester);

      await _fillField(tester, 4, ' 100 ');
      await _tapSubmit(tester);
      expect(find.text('Start date is required'), findsOneWidget);
      await _clearSnackBars(tester);

      host.coupon.startDate = DateTime(2026, 5, 1);
      await _tapSubmit(tester);
      expect(find.text('End date is required'), findsOneWidget);
      await _clearSnackBars(tester);

      host.coupon.endDate = DateTime(2026, 5, 31);
      await _tapSubmit(tester);
      expect(find.text('Minimum purchase amount should be greater than discount amount'),
          findsNothing);
      expect(host.couponService.addCalls, hasLength(1));
      final submitted = host.couponService.addCalls.single;
      final coupons = submitted['coupons'] as Coupons;
      expect(submitted['update'], isFalse);
      expect(coupons.id, isNull);
      expect(coupons.title, 'Title');
      expect(coupons.code, 'ABC123');
      expect(coupons.limit, 5);
      expect(coupons.couponType, 'discount_on_purchase');
      expect(coupons.customerId, 0);
      expect(coupons.discountType, 'amount');
      expect(coupons.discount, 10);
      expect(coupons.minPurchase, 100);
      expect(coupons.maxDiscount, 0);
      expect(coupons.startDate, '2026-05-1');
      expect(coupons.expireDate, '2026-05-31');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('validates percentage bounds and max discount', (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      host.couponService.listResponse = _ok({'coupons': []});
      await host.pump(tester, locale, const AddNewCouponScreen());
      await tester.pumpAndSettle();
      host.coupon.setSelectedDiscountNameType('percentage');
      await tester.pump();

      await _fillField(tester, 0, 'Title');
      await _fillField(tester, 1, 'CODE');
      await _fillField(tester, 2, '5');
      await _fillField(tester, 3, '10');
      await _fillField(tester, 4, '100');
      await _tapSubmit(tester);
      expect(find.text('Max discount is required'), findsOneWidget);
      await _clearSnackBars(tester);

      await _fillField(tester, 5, '20');
      await _tapSubmit(tester);
      expect(find.text('Start date is required'), findsOneWidget);
      await _clearSnackBars(tester);

      host.coupon.startDate = DateTime(2026, 5, 1);
      host.coupon.endDate = DateTime(2026, 5, 31);
      await _fillField(tester, 3, '150');
      await _tapSubmit(tester);
      expect(find.text('Discount should be less then 100 percent'), findsOneWidget);
      await _clearSnackBars(tester);
      expect(host.couponService.addCalls, isEmpty);

      host.coupon.setSelectedDiscountNameType('amount');
      await tester.pump();
      await _fillField(tester, 3, '120');
      await _tapSubmit(tester);
      expect(
          find.text(
              'Minimum purchase amount should be greater than discount amount'),
          findsOneWidget);
      await _clearSnackBars(tester);
      expect(host.couponService.addCalls, isEmpty);

      // Free delivery skips discount-based validation and submits zero discount.
      host.coupon.setSelectedCouponType('free_delivery');
      await tester.pump();
      await tester.tap(find.text('Submit'));
      await tester.pump();
      expect(host.couponService.addCalls, hasLength(1));
      final coupons =
          host.couponService.addCalls.single['coupons'] as Coupons;
      expect(coupons.couponType, 'free_delivery');
      expect(coupons.discount, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('update mode submits id, update flag and prefilled values',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      host.coupon.setSelectedDiscountNameType('percentage');
      final coupon = _coupon(
        id: 5,
        title: '  Summer Sale  ',
        code: '  SUMMER10  ',
        discountType: 'percentage',
        discount: 15.5,
        minPurchase: 100,
        maxDiscount: 20,
        limit: 4,
        startDate: '2026-05-01',
        expireDate: '2026-05-31',
      );
      await host.pump(
          tester, locale, AddNewCouponScreen(coupons: coupon));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Update'));
      await tester.pump();

      expect(host.couponService.addCalls, hasLength(1));
      final call = host.couponService.addCalls.single;
      final submitted = call['coupons'] as Coupons;
      expect(call['update'], isTrue);
      expect(submitted.id, 5);
      expect(submitted.title, 'Summer Sale');
      expect(submitted.code, 'SUMMER10');
      expect(submitted.discount, 15.5);
      expect(submitted.minPurchase, 100);
      expect(submitted.maxDiscount, 20);
      expect(submitted.limit, 4);
      expect(submitted.startDate, '2026-05-1');
      expect(submitted.expireDate, '2026-05-31');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('CouponCardWidget', () {
    testWidgets('renders percentage coupon details and copies the code',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      String? copied;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      final coupon = _coupon(
        title: 'Percentage Deal',
        discountType: 'percentage',
        discount: 15,
        code: 'PCT15',
      );
      await _pumpCard(tester, host, locale, coupon);

      expect(find.text('Percentage Deal'), findsOneWidget);
      expect(find.text('15.0% OFF'), findsOneWidget);
      expect(find.text('Discount on Purchase'), findsOneWidget);
      expect(find.text('Limit for 5 Customer'), findsOneWidget);
      expect(find.text('1 May, 2026 - 31 May, 2026'), findsOneWidget);
      expect(find.text('PCT15'), findsOneWidget);

      await tester.tap(find.text('PCT15'));
      await tester.pump();
      expect(copied, 'PCT15');
      expect(find.text('Coupon code copied'), findsOneWidget);
      await _clearSnackBars(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('renders amount and free delivery coupon variants',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);

      await _pumpCard(tester, host, locale, _coupon(discount: 10));
      expect(find.text(r'$10.0 OFF'), findsOneWidget);
      expect(find.text('Discount on Purchase'), findsOneWidget);

      final free = _coupon(
        couponType: 'free_delivery',
        discount: 0,
        title: 'Free Ship',
        code: 'FREE',
      );
      await _pumpCard(tester, host, locale, free);
      expect(find.text('Free Ship'), findsOneWidget);
      expect(find.text('Free Delivery'), findsOneWidget);
      expect(find.text('Limit for 5 Customer'), findsOneWidget);
      expect(find.textContaining('OFF'), findsNothing);
    });

    testWidgets('menu marks seller/admin coupons and pushes edit for seller',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host(profileUserId: 7);
      addTearDown(host.dispose);

      await _pumpCard(
          tester,
          host,
          locale,
          _coupon(
              addedBy: 'admin', couponBearer: 'seller', sellerId: 8));
      expect(find.byIcon(Icons.more_vert), findsOneWidget);
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      expect(find.text('Status'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      expect(
          tester
              .widget<Opacity>(find.ancestor(
                  of: find.text('Delete'), matching: find.byType(Opacity)))
              .opacity,
          0.5);
      // Admin coupon edit shows the tooltip instead of navigating.
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Some status buttons are disabled'),
          findsOneWidget);
      await _clearSnackBars(tester);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));

      // Admin + seller bearer + same seller id is editable by this vendor.
      final editable = _Host(profileUserId: 7);
      addTearDown(editable.dispose);
      await _pumpCard(
          tester,
          editable,
          locale,
          _coupon(
              addedBy: 'admin',
              couponBearer: 'seller',
              sellerId: 7,
              title: 'Editable Deal'));
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<Opacity>(find.ancestor(
                  of: find.text('Delete'), matching: find.byType(Opacity)))
              .opacity,
          1.0);
      expect(
          tester
              .widget<Opacity>(find.ancestor(
                  of: find.text('Edit'), matching: find.byType(Opacity)))
              .opacity,
          1.0);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(AddNewCouponScreen), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(AddNewCouponScreen),
              matching: find.text('Editable Deal')),
          findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('admin coupon status and delete actions show tooltip',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      await _pumpCard(
          tester,
          host,
          locale,
          _coupon(addedBy: 'admin', couponBearer: 'admin'));

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      expect(find.byType(FlutterSwitch), findsOneWidget);
      await tester.tap(find.text('Status'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Some status buttons are disabled'),
          findsOneWidget);
      await _clearSnackBars(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Some status buttons are disabled'),
          findsOneWidget);
      expect(host.couponService.deleteCalls, isEmpty);
      expect(host.couponService.statusCalls, isEmpty);
      await _clearSnackBars(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('seller coupon status toggle and delete call controller',
        (tester) async {
      final locale = await _loadLocale(tester);
      final host = _Host();
      addTearDown(host.dispose);
      final coupon = _coupon(id: 7, title: 'Seller Deal', status: 1);
      host.couponService.listResponse = _ok({
        'total_size': 1,
        'limit': '10',
        'offset': '1',
        'coupons': [
          {
            'id': 7,
            'added_by': 'seller',
            'coupon_type': 'discount_on_purchase',
            'coupon_bearer': 'seller',
            'seller_id': 1,
            'customer_id': 0,
            'title': 'Seller Deal',
            'code': 'CODE10',
            'start_date': '2026-05-01',
            'expire_date': '2026-05-31',
            'min_purchase': 100,
            'max_discount': 20,
            'discount': 10,
            'discount_type': 'amount',
            'status': 1,
            'limit': 5,
          }
        ],
      });
      await host.pump(
          tester,
          locale,
          Scaffold(
            body: SingleChildScrollView(
                child: CouponCardWidget(coupons: coupon, index: 0)),
          ));
      await tester.pumpAndSettle();
      await host.coupon.getCouponList(navigatorKey.currentContext!, 1);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      final toggle = tester.widget<FlutterSwitch>(find.byType(FlutterSwitch));
      expect(toggle.value, isTrue);
      await tester.tap(find.byType(FlutterSwitch));
      await tester.pumpAndSettle();
      expect(host.couponService.statusCalls, [
        [7, 0]
      ]);
      expect(find.text('Coupon Status Updated Successfully'), findsOneWidget);
      await _clearSnackBars(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(host.couponService.deleteCalls, [7]);
      expect(find.byType(CustomLoaderWidget), findsNothing);
      expect(find.text('Coupon Deleted Successfully'), findsOneWidget);
      await _clearSnackBars(tester);
      host.couponService.failDelete = true;
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(host.couponService.deleteCalls, [7, 7]);
      expect(host.coupon.isLoading, isFalse);
      expect(find.byType(CustomLoaderWidget), findsNothing);
      expect(find.byIcon(Icons.more_vert), findsOneWidget);
      await _clearSnackBars(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  });
}
