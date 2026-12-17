import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_list_filter_model.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/coupon_discount_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/customer_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/cart_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/place_order_body.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/temporary_cart_for_customer_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';
import 'package:sixvalley_vendor_app/features/pos/screens/invoice_screen.dart';
import 'package:sixvalley_vendor_app/features/pos/screens/pos_screen.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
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
  _FakeSplash({this.walletStatus = false});
  final bool walletStatus;

  @override
  ConfigModel get configModel {
    final config = ConfigModel(
      currencyModel: 'single_currency',
      decimalPointSettings: 2,
      countryCode: 'EG',
    );
    config.currencySymbolPosition = 'left';
    config.walletStatus = walletStatus;
    return config;
  }

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);

  @override
  CurrencyList get usdCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

class _FakeCartService implements CartServiceInterface {
  List<Map<String, dynamic>> customers = [];
  Future<dynamic> Function(PlaceOrderBody body)? placeOrderHandler;
  final List<PlaceOrderBody> placedOrders = [];
  int getTaxAmountCalls = 0;
  int invoiceCalls = 0;
  String? bluetooth;

  @override
  Future<dynamic> getCustomerList(String type) async =>
      _ok(200, {'customers': customers});

  @override
  Future<dynamic> placeOrder(PlaceOrderBody placeOrderBody) async {
    placedOrders.add(placeOrderBody);
    if (placeOrderHandler != null) return placeOrderHandler!(placeOrderBody);
    return _ok(200, {'order_id': 55});
  }

  @override
  Future<dynamic> getTaxAmount(PlaceOrderBody? placeOrderBody) async {
    getTaxAmountCalls++;
    return _ok(200, {'total_tax_amount': '0'});
  }

  @override
  Future<dynamic> getInvoiceData(int? orderId) async {
    invoiceCalls++;
    return _ok(200, null);
  }

  @override
  void addToCartList(List<TemporaryCartListModel> cartProductList) {}

  @override
  List<TemporaryCartListModel> getCartList() => [];

  @override
  Future<void> setBluetoothAddress(String? address) async {
    bluetooth = address;
  }

  @override
  String? getBluetoothAddress() => bluetooth;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeOrderController extends Fake with ChangeNotifier implements OrderController {
  final List<String> calls = [];

  @override
  Future<void> getOrderList(
      BuildContext? context, int offset, String status,
      OrderListFilterModel? filter,
      {bool reload = true}) async {
    calls.add('$offset:$status:${filter == null}');
  }
}

class _FakeShop extends Fake with ChangeNotifier implements ShopController {
  int getShopInfoCalls = 0;

  @override
  ShopModel? get shopModel => ShopModel(name: 'Sigma Medical');

  @override
  Future<ResponseModel> getShopInfo() async {
    getShopInfoCalls++;
    return ResponseModel(true, null);
  }
}

ApiResponse _ok(int status, dynamic data) => ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/pos'),
      statusCode: status,
      data: data,
    ));

class _Harness {
  _Harness({bool walletStatus = false})
      : splash = _FakeSplash(walletStatus: walletStatus) {
    service = _FakeCartService();
    cart = CartController(cartServiceInterface: service);
    customer = CustomerController(cartServiceInterface: service);
    coupon = CouponDiscountController(cartServiceInterface: service);
    theme = ThemeController(sharedPreferences: null);
    order = _FakeOrderController();
    shop = _FakeShop();
  }

  final _FakeSplash splash;
  late final _FakeCartService service;
  late final CartController cart;
  late final CustomerController customer;
  late final CouponDiscountController coupon;
  late final ThemeController theme;
  late final _FakeOrderController order;
  late final _FakeShop shop;

  void dispose() {
    splash.dispose();
    cart.dispose();
    customer.dispose();
    coupon.dispose();
    theme.dispose();
    order.dispose();
    shop.dispose();
  }
}

Product _product({
  int id = 1,
  String name = 'Gloves',
  String type = 'physical',
  double unitPrice = 100,
  double discount = 10,
  String discountType = 'percent',
  double tax = 0,
  String taxModel = 'exclude',
  int stock = 10,
  ClearanceSale? clearanceSale,
}) {
  return Product(
    id: id,
    name: name,
    productType: type,
    unitPrice: unitPrice,
    discount: discount,
    discountType: discountType,
    tax: tax,
    taxModel: taxModel,
    currentStock: stock,
    minimumOrderQty: 1,
    thumbnailFullUrl: ImageFullUrl(path: ''),
    imagesFullUrl: const [],
    clearanceSale: clearanceSale,
  );
}

CartModel _item({
  required Product product,
  double price = 100,
  int quantity = 1,
  String? variant,
  Variation? variation,
  String? varientKey,
  double? digitalVariationPrice,
}) {
  return CartModel(
    price,
    0,
    quantity,
    0,
    variant,
    variation,
    varientKey,
    digitalVariationPrice,
    product,
    product.taxModel,
  );
}

Future<void> _clearSnackBars(WidgetTester tester) async {
  final scaffolds = find.byType(Scaffold);
  if (scaffolds.evaluate().isNotEmpty) {
    ScaffoldMessenger.of(tester.element(scaffolds.first)).clearSnackBars();
  }
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

Widget _wrap(_Harness h, {Widget? home}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: h.splash),
      ChangeNotifierProvider<ThemeController>.value(value: h.theme),
      ChangeNotifierProvider<CartController>.value(value: h.cart),
      ChangeNotifierProvider<CustomerController>.value(value: h.customer),
      ChangeNotifierProvider<CouponDiscountController>.value(value: h.coupon),
      ChangeNotifierProvider<OrderController>.value(value: h.order),
      ChangeNotifierProvider<ShopController>.value(value: h.shop),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: home ?? const PosScreen(),
    ),
  );
}

Future<void> _pumpPos(WidgetTester tester, _Harness h) async {
  await tester.binding.setSurfaceSize(const Size(450, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(_wrap(h));
  await tester.pump();
  await tester.pump();
}

void _seedCart(_Harness h, List<CartModel> items) {
  h.cart.resetUserCard();
  h.cart.currentCartModel!.cart!.addAll(items);
  h.cart.calculateTotalAmount();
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

  testWidgets('renders customer, cart item, payment methods and computed totals',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(product: _product(), price: 100, quantity: 2),
    ]);

    await _pumpPos(tester, h);

    expect(find.text('billing_section'), findsOneWidget);
    expect(find.text('Walk-In Customer'), findsOneWidget);
    expect(find.text('customer_information :'), findsOneWidget);
    expect(find.text('name     : Walk-In Customer'), findsOneWidget);
    expect(find.text('cart_product_list'), findsOneWidget);
    expect(find.text('Gloves'), findsOneWidget);
    expect(find.text('bill_summery'), findsOneWidget);
    expect(find.text('edit_discount'), findsOneWidget);
    expect(find.text('subtotal'), findsOneWidget);
    expect(find.text('product_discount'), findsOneWidget);
    expect(find.text('coupon_discount'), findsOneWidget);
    expect(find.text('extra_discount'), findsOneWidget);
    expect(find.text('vat'), findsOneWidget);
    expect(find.text('total'), findsOneWidget);
    expect(find.text('paid_by'), findsOneWidget);
    expect(find.text('paid_amount :'), findsOneWidget);
    expect(find.text('change_amount :'), findsOneWidget);
    expect(find.text('clear'), findsOneWidget);
    expect(find.text('hold'), findsOneWidget);
    expect(find.text('place_order'), findsOneWidget);
    expect(find.text('cash'), findsOneWidget);
    expect(find.text('card'), findsOneWidget);
    expect(find.text('wallet'), findsNothing);
    expect(find.text('\$200.00'), findsOneWidget); // subtotal
    expect(find.text('\$20.00'), findsOneWidget); // product discount
    expect(find.text('\$180.00'), findsOneWidget); // total
    final amountField = tester.widget<EditableText>(find.byType(EditableText));
    expect(amountField.controller.text, '180.00');
    expect(h.cart.isPaidAmountLess, isFalse);

    await tester.tap(find.text('card'));
    await tester.pump();
    expect(h.cart.paymentTypeIndex, 1);
  });

  testWidgets('combines variation and clearance discounts in the bill',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(
        product: _product(
          id: 1,
          name: 'Bandage',
          unitPrice: 100,
          discount: 10,
          discountType: 'flat',
        ),
        price: 50,
        quantity: 2,
        variant: 'Red-S',
        variation: Variation(type: 'Red-S', price: 120),
      ),
      _item(
        product: _product(
          id: 2,
          name: 'Mask',
          unitPrice: 80,
          discount: 0,
          discountType: 'flat',
          clearanceSale: ClearanceSale(
            isActive: 1,
            discountType: 'percent',
            discountAmount: 25,
          ),
        ),
        price: 80,
        quantity: 1,
      ),
    ]);

    await _pumpPos(tester, h);

    expect(find.text('\$320.00'), findsOneWidget); // subtotal 240 + 80
    expect(find.text('\$40.00'), findsOneWidget); // 20 + 20 discount
    expect(find.text('\$280.00'), findsOneWidget); // total
    final amountField = tester.widget<EditableText>(find.byType(EditableText));
    expect(amountField.controller.text, '280.00');
  });

  testWidgets('applies percent extra discount, coupon and modified tax',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(product: _product(), price: 100, quantity: 2),
    ]);
    h.cart.currentCartModel!.couponAmount = 10;
    h.cart.currentCartModel!.couponCode = 'C';
    h.cart.currentCartModel!.extraDiscount = 20;
    h.coupon.setSelectedDiscountType('percent');
    h.cart.modifiedCart = PlaceOrderBody(
      cart: const [],
      totalTaxAmount: 7,
      modifiedCart: [ModifiedCart(id: 1, price: 90)],
    );

    await _pumpPos(tester, h);

    // 200 - 20 product - 10 coupon = 170; 20% = 34; total = 170 - 34 + 7.
    expect(find.text('\$ 34.00'), findsOneWidget); // extra discount row
    expect(find.text('\$7.00'), findsOneWidget); // vat row
    expect(find.text('\$143.00'), findsOneWidget); // total
    final amountField = tester.widget<EditableText>(find.byType(EditableText));
    expect(amountField.controller.text, '143.00');
  });

  testWidgets('blocks walk-in orders containing digital products',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(
        product: _product(
          id: 3,
          name: 'Guide PDF',
          type: 'digital',
          unitPrice: 50,
          discount: 0,
          discountType: 'flat',
          stock: 0,
        ),
        price: 50,
        quantity: 1,
      ),
    ]);

    await _pumpPos(tester, h);
    await tester.tap(find.text('place_order'));
    await tester.pump();

    expect(find.text('orders_with_digital_products'), findsOneWidget);
    expect(find.text('confirm_purchase'), findsNothing);
    expect(h.service.placedOrders, isEmpty);
    await _clearSnackBars(tester);
  });

  testWidgets('validates paid amount before opening the confirmation dialog',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(product: _product(), price: 100, quantity: 2),
    ]);

    await _pumpPos(tester, h);
    final amountField = find.byType(TextFormField);
    expect(amountField, findsOneWidget);

    await tester.enterText(amountField, '50');
    await tester.pump();
    expect(h.cart.isPaidAmountLess, isTrue);
    await tester.tap(find.text('place_order'));
    await tester.pump();
    expect(find.text('paid_amount_cannot_less_then_order_amount'),
        findsOneWidget);
    await _clearSnackBars(tester);

    await tester.tap(find.text('card'));
    await tester.pump();
    expect(h.cart.paymentTypeIndex, 1);
    expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .enabled,
        isFalse);

    await tester.tap(find.text('cash'));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), '180');
    await tester.pump();
    expect(h.cart.isPaidAmountLess, isFalse);
    await tester.tap(find.text('place_order'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('confirm_purchase'), findsOneWidget);
  });

  testWidgets('blocks a zero paid amount when the payable total is zero',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(
        product: _product(
          unitPrice: 100,
          discount: 100,
          discountType: 'percent',
        ),
        price: 100,
        quantity: 1,
      ),
    ]);

    await _pumpPos(tester, h);
    final amountField = tester.widget<EditableText>(find.byType(EditableText));
    expect(amountField.controller.text, '0.00');
    expect(h.cart.isPaidAmountLess, isFalse);

    await tester.tap(find.text('place_order'));
    await tester.pump();
    expect(find.text('paid_amount_cannot_zero'), findsOneWidget);
    expect(find.text('confirm_purchase'), findsNothing);
    await _clearSnackBars(tester);
  });

  testWidgets(
      'confirms purchase, submits place order body and opens invoice screen',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(
        product: _product(
          id: 7,
          name: 'Gloves',
          unitPrice: 100,
          discount: 10,
          discountType: 'flat',
        ),
        price: 100,
        quantity: 2,
      ),
    ]);
    h.cart.setCouponCodeAndAmount(7, 'SAVE', isUpdate: false);
    h.cart.currentCartModel!.extraDiscount = 5;
    h.coupon.setSelectedDiscountType('amount');
    h.coupon.extraDiscountController.text = '5';
    h.cart.modifiedCart = PlaceOrderBody(
      cart: const [],
      totalTaxAmount: 3,
      modifiedCart: [ModifiedCart(id: 11, price: 50)],
    );

    await _pumpPos(tester, h);
    final amountField = tester.widget<EditableText>(find.byType(EditableText));
    expect(amountField.controller.text, '171.00');

    await tester.tap(find.text('place_order'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('confirm_purchase'), findsOneWidget);

    await tester.tap(find.text('yes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(h.service.placedOrders, hasLength(1));
    final body = h.service.placedOrders.single;
    expect(body.cart, hasLength(1));
    final line = body.cart!.single;
    expect(line.productId, '7');
    expect(line.price, '100.0');
    expect(line.discountAmount, 10.0);
    expect(line.quantity, 2);
    expect(line.variation, isEmpty);
    expect(body.couponDiscountAmount, 0.0); // cleared by PosScreen initState
    expect(body.couponCode, 'SAVE');
    expect(body.couponAmount, 7.0);
    expect(body.orderAmount, 200.0);
    expect(body.userId, 0);
    expect(body.extraDiscountType, 'amount');
    expect(body.extraDiscount, 5.0);
    expect(body.paymentMethod, 'cash');
    expect(body.totalTaxAmount, 3.0);
    expect(body.paidAmount, 171.0);
    expect(body.modifiedCart, hasLength(1));
    expect(body.modifiedCart!.single.id, 11);

    expect(h.cart.modifiedCart, isNull);
    expect(find.byType(InVoiceScreen), findsOneWidget);
    expect(h.order.calls, ['1:all:true']);
    await _clearSnackBars(tester);
  });

  testWidgets(
      'order placement without a server response reports the error without crashing',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(product: _product(), price: 100, quantity: 2),
    ]);
    h.service.placeOrderHandler =
        (body) async => ApiResponse.withError('Network down');

    await _pumpPos(tester, h);
    await tester.tap(find.text('place_order'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('yes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(tester.takeException(), isNull);
    expect(find.text('Network down'), findsOneWidget);
    expect(h.cart.isLoading, isFalse);
    await _clearSnackBars(tester);
  });

  testWidgets('wallet option requires registered customer and enough balance',
      (tester) async {
    final h = _Harness(walletStatus: true);
    addTearDown(h.dispose);
    h.service.customers = [
      {
        'id': 123,
        'f_name': 'Ahmed',
        'l_name': 'Ali',
        'phone': '01001234567',
        'wallet_balance': '10',
      }
    ];
    _seedCart(h, [
      _item(product: _product(), price: 100, quantity: 2),
    ]);

    await _pumpPos(tester, h);
    expect(find.text('wallet'), findsNothing);

    h.customer.setCustomerInfo(123, 'Ahmed Ali', '01001234567', true, 10);
    await tester.pump();
    expect(find.text('wallet'), findsOneWidget);

    await tester.tap(find.text('wallet'));
    await tester.pump();
    expect(h.cart.paymentTypeIndex, 2);
    expect(find.text('insufficient_balance'), findsOneWidget);

    await tester.tap(find.text('place_order'));
    await tester.pump();
    expect(find.text('your_wallet_balance_is_less_then_order_amount'),
        findsOneWidget);
    await _clearSnackBars(tester);

    h.service.customers = [
      {
        'id': 123,
        'f_name': 'Ahmed',
        'l_name': 'Ali',
        'phone': '01001234567',
        'wallet_balance': '500',
      }
    ];
    await h.customer.getCustomerList('all');
    await tester.pump();
    expect(find.text('insufficient_balance'), findsNothing);
  });

  testWidgets('hold button stores the cart and clears modified tax',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(product: _product(), price: 100, quantity: 2),
    ]);
    h.cart.modifiedCart = PlaceOrderBody(cart: const [], totalTaxAmount: 2);

    await _pumpPos(tester, h);
    await tester.tap(find.text('hold'));
    await tester.pump();

    expect(h.cart.customerCartList, hasLength(1));
    expect(h.cart.modifiedCart, isNull);
    expect(find.text('scan_item_or_add_from_item'), findsOneWidget);
    expect(find.text('bill_summery'), findsNothing);
  });

  testWidgets('clear button empties the cart and restores empty state',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(product: _product(), price: 100, quantity: 2),
    ]);

    await _pumpPos(tester, h);
    expect(find.text('bill_summery'), findsOneWidget);
    await tester.tap(find.text('clear'));
    await tester.pump();

    expect(h.cart.currentCartModel!.cart, isEmpty);
    expect(find.text('bill_summery'), findsNothing);
    expect(find.text('scan_item_or_add_from_item'), findsOneWidget);
  });

  testWidgets('builds onPlaceOrder payload for variations, discounts and wallet',
      (tester) async {
    final h = _Harness(walletStatus: true);
    addTearDown(h.dispose);
    await tester.binding.setSurfaceSize(const Size(450, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_wrap(h, home: const Scaffold(body: SizedBox())));
    await tester.pump();

    _seedCart(h, [
      _item(
        product: _product(
          id: 1,
          unitPrice: 100,
          discount: 10,
          discountType: 'flat',
        ),
        price: 100,
        quantity: 2,
      ),
      _item(
        product: _product(
          id: 2,
          unitPrice: 50,
          discount: 20,
          discountType: 'percent',
        ),
        price: 40,
        quantity: 3,
        variant: 'Red',
        variation: Variation(type: 'Red', price: 60),
      ),
      _item(
        product: _product(
          id: 3,
          type: 'digital',
          unitPrice: 50,
          discount: 10,
          discountType: 'percent',
          stock: 0,
        ),
        price: 50,
        quantity: 1,
        varientKey: 'doc-pdf',
        digitalVariationPrice: 65,
      ),
    ]);
    expect(h.cart.amount, 445);
    h.customer.setCustomerInfo(1234, 'Ahmed', '01001234567', false, 0);
    h.cart.setPaymentTypeIndex(1, false);
    h.coupon.setSelectedDiscountType('percent');
    h.coupon.extraDiscountController.text = '10';
    h.cart.currentCartModel!.extraDiscount = 10;
    h.cart.setCouponCodeAndAmount(12, 'OFF12', isUpdate: false);
    h.cart.modifiedCart = PlaceOrderBody(
      cart: const [],
      totalTaxAmount: 5,
      modifiedCart: [ModifiedCart(id: 9, price: 50)],
    );

    final body = onPlaceOrder(paidAmount: '100');
    expect(body.cart, hasLength(3));
    final first = body.cart![0];
    expect(first.productId, '1');
    expect(first.price, '100.0');
    expect(first.discountAmount, 10.0);
    expect(first.quantity, 2);
    expect(first.variation, isEmpty);

    final second = body.cart![1];
    expect(second.productId, '2');
    expect(second.price, '40.0');
    expect(second.discountAmount, 10.0); // 20% of product unit price
    expect(second.quantity, 3);
    expect(second.variant, 'Red');
    expect(second.variation, hasLength(1));
    expect(second.variation!.single!.price, 60);

    final third = body.cart![2];
    expect(third.productId, '3');
    expect(third.price, '50.0');
    expect(third.discountAmount, 6.5); // 10% of digital variation price
    expect(third.quantity, 1);
    expect(third.digitalVariationPrice, 65);
    expect(third.variation, isEmpty);

    expect(body.couponDiscountAmount, 12.0);
    expect(body.couponCode, 'OFF12');
    expect(body.couponAmount, 12.0);
    expect(body.orderAmount, 445.0);
    expect(body.userId, 0); // 4-digit customer IDs are treated as walk-in
    expect(body.extraDiscountType, 'percent');
    expect(body.extraDiscount, 10.0);
    expect(body.paymentMethod, 'card');
    expect(body.totalTaxAmount, 5.0);
    expect(body.paidAmount, 100.0);
    expect(body.modifiedCart, hasLength(1));
    expect(body.modifiedCart!.single.id, 9);

    h.customer.setCustomerInfo(123, 'Ahmed', '01001234567', false, 0);
    h.cart.currentCartModel!.extraDiscount = 10;
    h.cart.setPaymentTypeIndex(2, false);
    h.coupon.setSelectedDiscountType('amount');
    h.coupon.extraDiscountController.text = '4';
    final walletBody = onPlaceOrder();
    expect(walletBody.userId, 123);
    expect(walletBody.paymentMethod, 'wallet');
    expect(walletBody.extraDiscountType, 'amount');
    expect(walletBody.extraDiscount, 10.0);
    expect(walletBody.paidAmount, isNull);
    expect(walletBody.totalTaxAmount, 5.0);

    h.coupon.extraDiscountController.text = '';
    final noDiscountBody = onPlaceOrder();
    expect(noDiscountBody.extraDiscount, 0.0);
  });

  testWidgets('getPayableWithExtraDiscount subtracts flat, percent and clearance discounts',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    await tester.pumpWidget(_wrap(h, home: const Scaffold(body: SizedBox())));
    await tester.pump();

    _seedCart(h, [
      _item(
        product: _product(
          id: 1,
          unitPrice: 100,
          discount: 10,
          discountType: 'flat',
        ),
        price: 100,
        quantity: 2,
      ),
      _item(
        product: _product(
          id: 2,
          unitPrice: 80,
          discount: 0,
          discountType: 'flat',
          clearanceSale: ClearanceSale(
            isActive: 1,
            discountType: 'percent',
            discountAmount: 25,
          ),
        ),
        price: 80,
        quantity: 2,
        variant: 'V',
        variation: Variation(type: 'V', price: 120),
      ),
    ]);

    expect(h.cart.amount, 440);
    expect(getPayableWithExtraDiscount(), 360);
  });

  testWidgets('disposes scroll, text and focus controllers when removed',
      (tester) async {
    final h = _Harness();
    addTearDown(h.dispose);
    _seedCart(h, [
      _item(product: _product(), price: 100, quantity: 2),
    ]);

    await _pumpPos(tester, h);
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    final scrollController = tester
        .widget<CustomScrollView>(find.byType(CustomScrollView))
        .controller!;

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(() => editable.controller.addListener(() {}), throwsFlutterError);
    expect(() => editable.focusNode.addListener(() {}), throwsFlutterError);
    expect(() => scrollController.addListener(() {}), throwsFlutterError);
  });
}
