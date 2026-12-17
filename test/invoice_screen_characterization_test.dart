import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/invoice_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';
import 'package:sixvalley_vendor_app/features/pos/screens/invoice_screen.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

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
  bool shouldReload(_KeyLabelsDelegate old) => false;
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel get configModel => ConfigModel(
        currencyModel: 'single_currency',
        decimalPointSettings: 2,
      )..currencySymbolPosition = 'left';

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);

  @override
  CurrencyList get usdCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

class _FakeShop extends Fake with ChangeNotifier implements ShopController {
  _FakeShop(this._shopModel);
  final ShopModel? _shopModel;
  int getShopInfoCalls = 0;

  @override
  ShopModel? get shopModel => _shopModel;

  @override
  Future<ResponseModel> getShopInfo() async {
    getShopInfoCalls++;
    return ResponseModel(true, null);
  }
}

class _FakeCartService implements CartServiceInterface {
  Completer<ApiResponse>? pendingInvoice;
  ApiResponse? nextInvoice;
  int? requestedOrderId;

  @override
  Future<dynamic> getInvoiceData(int? orderId) {
    requestedOrderId = orderId;
    if (pendingInvoice != null) return pendingInvoice!.future;
    return Future.value(nextInvoice ?? _ok(200, null));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ApiResponse _ok(int status, dynamic data) => ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/invoice'),
      statusCode: status,
      data: data,
    ));

Map<String, dynamic> _invoiceJson({
  double orderAmount = 195.5,
  double? paidAmount = 200.0,
  double? discountAmount = 5.0,
  double? extraDiscount = 2.0,
  String? extraDiscountType = 'amount',
  String? paymentMethod = 'cash',
  String? createdAt = '2026-12-10T13:30:00.000',
  double? totalTaxAmount = 5.0,
  List<Map<String, dynamic>>? details,
}) {
  return {
    'order_amount': orderAmount,
    'paid_amount': paidAmount,
    'discount_amount': discountAmount,
    'extra_discount': extraDiscount,
    'extra_discount_type': extraDiscountType,
    'payment_method': paymentMethod,
    'created_at': createdAt,
    'total_tax_amount': totalTaxAmount,
    'details': details ??
        [
          {
            'id': 1,
            'qty': 2,
            'price': '90.20',
            'discount': '12.5',
            'variant': 'Red',
            'product_details': {
              'name': 'Thermometer',
              'unit_price': 90.2,
              'discount': 12.5,
              'discount_type': 'flat',
              'product_type': 'physical',
            },
          },
          {
            'id': 2,
            'qty': 1,
            'price': '10',
            'discount': '0',
            'product_details': null,
          },
        ],
  };
}

class _PreloadedCartController extends CartController {
  _PreloadedCartController({
    required super.cartServiceInterface,
    required this.preloadedInvoice,
  });

  final InvoiceModel? preloadedInvoice;

  @override
  InvoiceModel? get invoice => preloadedInvoice;
}

Widget _wrap({
  required CartController cart,
  required _FakeShop shop,
}) {
  final theme = ThemeController(sharedPreferences: null);
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<CartController>.value(value: cart),
      ChangeNotifierProvider<ShopController>.value(value: shop),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const InVoiceScreen(orderId: 42),
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await (FontLoader('VendorCare')
          ..addFont(rootBundle
              .load('assets/font/vendor-care/IBMPlexSansArabic-400.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });

  testWidgets('loads order invoice, computes totals and renders every row',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final service = _FakeCartService()..pendingInvoice = Completer<ApiResponse>();
    final cart = CartController(cartServiceInterface: service);
    final shop = _FakeShop(
        ShopModel(name: 'Sigma Medical', contact: '01001234567'));
    addTearDown(cart.dispose);
    addTearDown(shop.dispose);

    await tester.pumpWidget(_wrap(cart: cart, shop: shop));
    await tester.pump();

    expect(service.requestedOrderId, 42);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(shop.getShopInfoCalls, 0);

    service.pendingInvoice!.complete(_ok(200, _invoiceJson()));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(cart.invoice, isNotNull);
    expect(shop.getShopInfoCalls, 1);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Sigma Medical'), findsOneWidget);
    expect(find.text('phone : 01001234567'), findsOneWidget);
    expect(find.text('INVOICE # 42'), findsOneWidget);
    expect(find.text('payment_method'), findsOneWidget);
    expect(find.text('print'), findsOneWidget);
    expect(find.text('paid_by cash'), findsOneWidget);
    expect(find.text('Thermometer (Red)'), findsOneWidget);
    expect(find.text('no_data_found'), findsOneWidget);
    expect(find.text('Red'), findsNothing);
    expect(find.text('2'), findsNWidgets(2)); // line qty + second line number
    expect(find.text('1'), findsNWidgets(2)); // line number + second line qty
    expect(find.text('\$180.40'), findsOneWidget); // first line price
    expect(find.text('\$10.00'), findsOneWidget); // second line price
    expect(find.text('\$190.40'), findsOneWidget); // computed subtotal
    expect(find.text('- \$12.50'), findsOneWidget);
    expect(find.text('- \$5.00'), findsOneWidget);
    expect(find.text(' - \$2.00'), findsOneWidget);
    expect(find.text(' \$5.00'), findsOneWidget);
    expect(find.text('\$195.50'), findsOneWidget);
    expect(find.text('total'), findsOneWidget);
    expect(find.text('paid_amount'), findsOneWidget);
    expect(find.text('\$200.00'), findsOneWidget);
    expect(find.text('change_amount'), findsOneWidget);
    expect(find.text('\$4.50'), findsOneWidget);
    expect(find.text('"""thank_you"""'), findsOneWidget);
  });

  testWidgets('shows no_data_found when the invoice snapshot is absent',
      (tester) async {
    final service = _FakeCartService()..nextInvoice = _ok(200, null);
    final cart = CartController(cartServiceInterface: service);
    final shop = _FakeShop(ShopModel(name: 'Sigma Medical'));
    addTearDown(cart.dispose);
    addTearDown(shop.dispose);

    await tester.pumpWidget(_wrap(cart: cart, shop: shop));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('no_data_found'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(shop.getShopInfoCalls, 1);
  });

  testWidgets(
      'null paid, discount, extra and tax amounts render as zero without crashing',
      (tester) async {
    final service = _FakeCartService()
      ..nextInvoice = _ok(
          200,
          _invoiceJson(
            paidAmount: null,
            discountAmount: null,
            createdAt: null,
            paymentMethod: null,
            extraDiscount: null,
            extraDiscountType: null,
            totalTaxAmount: null,
          ));
    final cart = CartController(cartServiceInterface: service);
    final shop = _FakeShop(ShopModel(name: 'Sigma Medical'));
    addTearDown(cart.dispose);
    addTearDown(shop.dispose);

    await tester.pumpWidget(_wrap(cart: cart, shop: shop));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('paid_by cash'), findsOneWidget);
    expect(find.text('change_amount'), findsNothing);
    expect(find.text('- \$0.00'), findsOneWidget);
    expect(find.text(' - \$0.00'), findsOneWidget);
    expect(find.text(' \$0.00'), findsOneWidget);
    expect(find.text('\$0.00'), findsOneWidget);
    expect(find.text('\$195.50'), findsOneWidget);
  });

  testWidgets('empty details invoice still shows header and shop without detail rows',
      (tester) async {
    final service = _FakeCartService()..nextInvoice = _ok(200, null);
    final cart = _PreloadedCartController(
      cartServiceInterface: service,
      preloadedInvoice: InvoiceModel(
        orderAmount: 10,
        details: [],
      ),
    );
    final shop = _FakeShop(ShopModel(name: 'Sigma Medical', contact: '123'));
    addTearDown(cart.dispose);
    addTearDown(shop.dispose);

    await tester.pumpWidget(_wrap(cart: cart, shop: shop));
    await tester.pump();

    expect(find.text('Sigma Medical'), findsOneWidget);
    expect(find.text('phone : 123'), findsOneWidget);
    expect(find.text('print'), findsOneWidget);
    expect(find.text('INVOICE # 42'), findsNothing);
    expect(find.text('total'), findsNothing);
    expect(find.text('paid_amount'), findsNothing);
    expect(find.text('thank_you'), findsNothing);
  });

  testWidgets('does not load shop info when unmounted before the invoice arrives',
      (tester) async {
    final service = _FakeCartService()..pendingInvoice = Completer<ApiResponse>();
    final cart = CartController(cartServiceInterface: service);
    final shop = _FakeShop(ShopModel(name: 'Sigma Medical'));
    addTearDown(cart.dispose);
    addTearDown(shop.dispose);

    await tester.pumpWidget(_wrap(cart: cart, shop: shop));
    await tester.pump();
    expect(service.requestedOrderId, 42);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    service.pendingInvoice!.complete(_ok(200, _invoiceJson()));
    await tester.pump();
    await tester.pump();

    expect(shop.getShopInfoCalls, 0);
    expect(tester.takeException(), isNull);
  });
}
