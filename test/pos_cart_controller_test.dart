import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:sixvalley_vendor_app/features/order/domain/services/order_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_list_filter_model.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/customer_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/cart_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/place_order_body.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/temporary_cart_for_customer_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';
import 'package:sixvalley_vendor_app/features/pos/screens/invoice_screen.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/services/shop_service_interface.dart';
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
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _FakeCartService implements CartServiceInterface {
  Future<dynamic> Function(PlaceOrderBody body)? placeOrderHandler;
  int taxCalls = 0;
  final List<List<TemporaryCartListModel>> savedCarts = [];
  String? bluetooth;

  @override
  Future<dynamic> placeOrder(PlaceOrderBody placeOrderBody) async {
    if (placeOrderHandler != null) return placeOrderHandler!(placeOrderBody);
    return _ok(200, {'order_id': 77});
  }

  @override
  Future<dynamic> getTaxAmount(PlaceOrderBody? placeOrderBody) async {
    taxCalls++;
    return _ok(200, {'total_tax_amount': '0'});
  }

  @override
  Future<dynamic> getInvoiceData(int? orderId) async => _ok(200, null);

  @override
  void addToCartList(List<TemporaryCartListModel> cartProductList) {
    savedCarts.add(List<TemporaryCartListModel>.from(cartProductList));
  }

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

ApiResponse _ok(int status, dynamic data) => ApiResponse.withSuccess(Response(
    requestOptions: RequestOptions(path: '/pos'),
    statusCode: status,
    data: data));

class _RecordingCartController extends CartController {
  int taxCalls = 0;
  _RecordingCartController(CartServiceInterface service)
      : super(cartServiceInterface: service);

  @override
  Future<void> getTaxAmount() async {
    taxCalls++;
  }
}

class _FakeOrderService implements OrderServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingOrderController extends OrderController {
  final List<String> calls = [];
  _RecordingOrderController() : super(orderServiceInterface: _FakeOrderService());

  @override
  Future<void> getOrderList(BuildContext? context, int offset, String status,
      OrderListFilterModel? filter,
      {bool reload = true}) async {
    calls.add('$offset:$status:${filter == null}');
  }
}

class _FakeShopService implements ShopServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubShopController extends ShopController {
  _StubShopController() : super(shopServiceInterface: _FakeShopService());

  @override
  Future<ResponseModel> getShopInfo() async => ResponseModel(true, null);
}

Product _product({
  String type = 'physical',
  int stock = 5,
  String taxModel = 'exclude',
  double tax = 0,
  double unitPrice = 100,
  double discount = 0,
  String discountType = 'flat',
  ClearanceSale? clearanceSale,
}) {
  return Product(
    id: 1,
    name: 'Item',
    productType: type,
    unitPrice: unitPrice,
    discount: discount,
    discountType: discountType,
    tax: tax,
    taxModel: taxModel,
    currentStock: stock,
    thumbnailFullUrl: ImageFullUrl(path: ''),
    clearanceSale: clearanceSale,
  );
}

CartModel _item({
  required Product product,
  int quantity = 1,
  double price = 50,
  Variation? variation,
  String? variant,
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

void main() {
  testWidgets(
      'setQuantity increments physical stock, resets discounts and notifies',
      (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Builder(builder: (context) {
          ctx = context;
          return const SizedBox();
        }),
      ),
    ));
    final service = _FakeCartService();
    final controller = CartController(cartServiceInterface: service);
    addTearDown(controller.dispose);
    controller.resetUserCard();
    final item = _item(product: _product(stock: 5), quantity: 2, price: 50);
    controller.currentCartModel!.cart!.add(item);
    controller.calculateTotalAmount();
    controller.setCouponCodeAndAmount(9, 'CODE', isUpdate: false);
    controller.setExtraDiscountAmount(4, isUpdate: false);
    controller.extraDiscountController.text = '4';
    expect(controller.amount, 100);

    controller.setQuantity(ctx, true, 0, showToaster: true);
    expect(item.quantity, 3);
    expect(controller.amount, 150);
    expect(controller.currentCartModel!.couponAmount, 0);
    expect(controller.currentCartModel!.extraDiscount, 0);
    expect(controller.extraDiscountAmount, 0);
    expect(controller.extraDiscountController.text, isEmpty);
    expect(controller.couponCodeAmount, 9);

    await tester.pump();
    expect(find.text('quantity_updated'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'setQuantity refuses physical stock overflow and digital increments ignore stock',
      (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Builder(builder: (context) {
          ctx = context;
          return const SizedBox();
        }),
      ),
    ));
    final service = _FakeCartService();
    final controller = CartController(cartServiceInterface: service);
    addTearDown(controller.dispose);
    controller.resetUserCard();
    final physical =
        _item(product: _product(stock: 5), quantity: 5, price: 50);
    controller.currentCartModel!.cart!.add(physical);
    controller.calculateTotalAmount();
    expect(controller.amount, 250);

    controller.setQuantity(ctx, true, 0);
    expect(physical.quantity, 5);
    expect(controller.amount, 250);
    await tester.pump();
    expect(find.text('stock_out'), findsOneWidget);
    await _clearSnackBars(tester);

    controller.resetUserCard();
    final digital = _item(
        product: _product(type: 'digital', stock: 0), quantity: 1, price: 50);
    controller.currentCartModel!.cart!.add(digital);
    controller.calculateTotalAmount();
    controller.setQuantity(ctx, true, 0);
    expect(digital.quantity, 2);
    expect(controller.amount, 100);
    await tester.pump();
    expect(find.text('quantity_updated'), findsNothing);

    controller.setQuantity(ctx, true, 0, showToaster: true);
    expect(digital.quantity, 3);
    expect(controller.amount, 150);
    await tester.pump();
    expect(find.text('quantity_updated'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('setQuantity decrements and blocks going below one',
      (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Builder(builder: (context) {
          ctx = context;
          return const SizedBox();
        }),
      ),
    ));
    final service = _FakeCartService();
    final controller = CartController(cartServiceInterface: service);
    addTearDown(controller.dispose);
    controller.resetUserCard();
    final item = _item(product: _product(stock: 5), quantity: 2, price: 50);
    controller.currentCartModel!.cart!.add(item);
    controller.calculateTotalAmount();

    controller.setQuantity(ctx, false, 0);
    expect(item.quantity, 1);
    expect(controller.amount, 50);
    await tester.pump();
    expect(find.text('quantity_updated'), findsOneWidget);
    await _clearSnackBars(tester);

    controller.setQuantity(ctx, false, 0, showToaster: true);
    expect(item.quantity, 1);
    expect(controller.amount, 50);
    await tester.pump();
    expect(find.text('minimum_quantity_1'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  test('calculateTotalAmount uses variation, digital variation and included tax prices',
      () {
    final controller = CartController(cartServiceInterface: _FakeCartService());
    addTearDown(controller.dispose);
    controller.resetUserCard();
    final variationItem = _item(
      product: _product(stock: 5),
      quantity: 2,
      price: 100,
      variation: Variation(type: 'Red-S', price: 120),
    );
    final taxedItem = _item(
      product: _product(stock: 5, taxModel: 'include', tax: 10),
      quantity: 1,
      price: 110,
    );
    final digitalItem = _item(
      product: _product(type: 'digital', stock: 0),
      quantity: 3,
      price: 50,
      varientKey: 'doc-pdf',
      digitalVariationPrice: 65,
    );
    controller.currentCartModel!.cart!
        .addAll([variationItem, taxedItem, digitalItem]);
    controller.calculateTotalAmount();
    expect(controller.calculateIncludedTax(110, 10), 11);
    expect(controller.amount, closeTo(240 + 99 + 195, 1e-9));

    controller.setCouponCodeAndAmount(7, 'C', isUpdate: false);
    controller.setExtraDiscountAmount(2, isUpdate: false);
    controller.extraDiscountController.text = '2';
    controller.removeFromCart(1);
    expect(controller.currentCartModel!.cart!.length, 2);
    expect(controller.amount, closeTo(240 + 195, 1e-9));
    expect(controller.couponCodeAmount, 0);
    expect(controller.currentCartModel!.couponAmount, 0);
    expect(controller.currentCartModel!.extraDiscount, 0);
    expect(controller.extraDiscountAmount, 0);
    expect(controller.extraDiscountController.text, isEmpty);
  });

  test('calculateProductPrice applies flat and percent discounts and clearance sale',
      () {
    final controller = CartController(cartServiceInterface: _FakeCartService());
    addTearDown(controller.dispose);
    final percent = Product(
      id: 1,
      name: 'P',
      unitPrice: 100,
      discount: 10,
      discountType: 'percent',
      thumbnailFullUrl: ImageFullUrl(path: ''),
    );
    final percentItem = CartModel(
      100,
      0,
      2,
      0,
      'Red-S',
      Variation(type: 'Red-S', price: 120),
      null,
      null,
      percent,
      'exclude',
    );
    expect(controller.calculateProductPrice(percentItem), closeTo(216, 1e-9));

    final flat = Product(
      id: 2,
      name: 'P',
      unitPrice: 100,
      discount: 15,
      discountType: 'flat',
      thumbnailFullUrl: ImageFullUrl(path: ''),
    );
    final flatItem = CartModel(
      100,
      0,
      2,
      0,
      null,
      null,
      null,
      null,
      flat,
      'exclude',
    );
    expect(controller.calculateProductPrice(flatItem), closeTo(170, 1e-9));

    final clearance = Product(
      id: 3,
      name: 'P',
      unitPrice: 100,
      discount: 10,
      discountType: 'percent',
      thumbnailFullUrl: ImageFullUrl(path: ''),
      clearanceSale: ClearanceSale(
          isActive: 1, discountType: 'flat', discountAmount: 20),
    );
    final clearanceItem = CartModel(
      100,
      0,
      2,
      0,
      null,
      null,
      null,
      null,
      clearance,
      'exclude',
    );
    expect(controller.calculateProductPrice(clearanceItem), closeTo(160, 1e-9));
    expect(controller.getVariantKey(percentItem), 'Red-S');
    expect(controller.getVariantKey(flatItem), '');
    expect(controller.containsNumberExceptZero('A0B1'), isTrue);
    expect(controller.containsNumberExceptZero('ABC0'), isFalse);
  });

  testWidgets(
      'addToCart resets discounts, adds a new line, calculates total and debounces tax',
      (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Builder(builder: (context) {
          ctx = context;
          return const SizedBox();
        }),
      ),
    ));
    final service = _FakeCartService();
    final controller = _RecordingCartController(service);
    addTearDown(controller.dispose);
    controller.resetUserCard();
    controller.currentCartModel!.couponAmount = 12;
    controller.currentCartModel!.extraDiscount = 3;
    controller.extraDiscountController.text = '3';

    final item = _item(product: _product(stock: 5), quantity: 2, price: 50);
    controller.addToCart(ctx, item);
    expect(controller.currentCartModel!.cart!.length, 1);
    expect(controller.amount, 100);
    expect(controller.currentCartModel!.couponAmount, 0);
    expect(controller.currentCartModel!.extraDiscount, 0);
    expect(controller.extraDiscountController.text, isEmpty);
    expect(controller.extraDiscountAmount, 0);
    expect(controller.taxCalls, 0);
    await tester.pump();
    expect(find.text('added_cart_successfully'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 550));
    await tester.pump();
    expect(controller.taxCalls, 1);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'placeOrder success resets financial fields, reloads orders and opens the invoice',
      (tester) async {
    final service = _FakeCartService();
    final cart = CartController(cartServiceInterface: service);
    final customer = CustomerController(cartServiceInterface: service);
    final order = _RecordingOrderController();
    final shop = _StubShopController();
    final theme = ThemeController(sharedPreferences: null);
    addTearDown(cart.dispose);
    addTearDown(customer.dispose);
    addTearDown(order.dispose);
    addTearDown(shop.dispose);
    addTearDown(theme.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<CartController>.value(value: cart),
        ChangeNotifierProvider<CustomerController>.value(value: customer),
        ChangeNotifierProvider<OrderController>.value(value: order),
        ChangeNotifierProvider<ShopController>.value(value: shop),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          _KeyLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const Scaffold(body: SizedBox()),
      ),
    ));

    cart.resetUserCard();
    cart.currentCartModel!.cart!
        .add(_item(product: _product(stock: 5), quantity: 2, price: 50));
    cart.calculateTotalAmount();
    cart.setCouponCodeAndAmount(10, 'CODE', isUpdate: false);
    cart.setExtraDiscountAmount(5, isUpdate: false);
    cart.extraDiscountController.text = '5';
    cart.collectedCashController.text = '150';
    cart.customerWalletController.text = '20';
    cart.searchCustomerController.text = 'Ahmed';

    final response = await cart.placeOrder(
        navigatorKey.currentContext!, PlaceOrderBody(cart: []));

    expect(response.response?.statusCode, 200);
    expect(cart.isLoading, isFalse);
    expect(cart.couponCodeAmount, 0);
    expect(cart.currentCartModel!.couponAmount, isNull);
    expect(cart.currentCartModel!.couponCode, isNull);
    expect(cart.productDiscount, 0);
    expect(cart.extraDiscountAmount, 0);
    expect(cart.currentCartModel!.extraDiscount, isNull);
    expect(cart.extraDiscountController.text, isEmpty);
    expect(cart.collectedCashController.text, isEmpty);
    expect(cart.customerWalletController.text, isEmpty);
    expect(cart.amount, 0);
    expect(cart.updatePaidAmount, isTrue);
    expect(cart.searchCustomerController.text, 'Walk-In Customer');
    expect(cart.currentCartModel!.userId, 0);
    expect(cart.currentCartModel!.customerName, 'Walk-In Customer');
    expect(cart.currentCartModel!.phoneNumber, '');
    expect(order.calls, ['1:all:true']);
    expect(customer.customerId, 0);
    expect(customer.customerSelectedName, 'Walk-In Customer');
    expect(customer.customerSelectedMobile, '');
    expect(service.savedCarts, isNotEmpty);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(InVoiceScreen), findsOneWidget);
    final invoice =
        tester.widget<InVoiceScreen>(find.byType(InVoiceScreen));
    expect(invoice.orderId, 77);
    expect(find.text('order_placed_successfully'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'placeOrder clears loading and reports a server error response',
      (tester) async {
    final service = _FakeCartService();
    service.placeOrderHandler = (body) async => ApiResponse(
        Response(
            requestOptions: RequestOptions(path: '/pos'), statusCode: 500),
        'Order failed');
    final cart = CartController(cartServiceInterface: service);
    final customer = CustomerController(cartServiceInterface: service);
    final order = _RecordingOrderController();
    final shop = _StubShopController();
    final theme = ThemeController(sharedPreferences: null);
    addTearDown(cart.dispose);
    addTearDown(customer.dispose);
    addTearDown(order.dispose);
    addTearDown(shop.dispose);
    addTearDown(theme.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<CartController>.value(value: cart),
        ChangeNotifierProvider<CustomerController>.value(value: customer),
        ChangeNotifierProvider<OrderController>.value(value: order),
        ChangeNotifierProvider<ShopController>.value(value: shop),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          _KeyLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const Scaffold(body: SizedBox()),
      ),
    ));

    final response = await cart.placeOrder(
        navigatorKey.currentContext!, PlaceOrderBody(cart: []));

    expect(response.response?.statusCode, 500);
    expect(cart.isLoading, isFalse);
    expect(order.calls, isEmpty);
    await tester.pump();
    expect(find.text('Order failed'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('placeOrder handles a missing response without throwing',
      (tester) async {
    final service = _FakeCartService();
    service.placeOrderHandler = (body) async => ApiResponse.withError('Network down');
    final cart = CartController(cartServiceInterface: service);
    final customer = CustomerController(cartServiceInterface: service);
    final order = _RecordingOrderController();
    final shop = _StubShopController();
    final theme = ThemeController(sharedPreferences: null);
    addTearDown(cart.dispose);
    addTearDown(customer.dispose);
    addTearDown(order.dispose);
    addTearDown(shop.dispose);
    addTearDown(theme.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<CartController>.value(value: cart),
        ChangeNotifierProvider<CustomerController>.value(value: customer),
        ChangeNotifierProvider<OrderController>.value(value: order),
        ChangeNotifierProvider<ShopController>.value(value: shop),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          _KeyLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const Scaffold(body: SizedBox()),
      ),
    ));

    final response = await cart.placeOrder(
        navigatorKey.currentContext!, PlaceOrderBody(cart: []));

    expect(response.response, isNull);
    expect(response.error, 'Network down');
    expect(cart.isLoading, isFalse);
    await tester.pump();
    expect(find.text('Network down'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  test('holding the same customer again updates the first stored cart', () {
    final service = _FakeCartService();
    final controller = CartController(cartServiceInterface: service);
    addTearDown(controller.dispose);
    controller.resetUserCard();
    controller.currentCartModel!.userId = 123;
    controller.currentCartModel!.userIndex = 0;
    controller.currentCartModel!.customerName = 'Repeat Customer';
    controller.currentCartModel!.cart!
        .add(_item(product: _product(stock: 5), quantity: 1));
    controller.addToHoldUserList();
    expect(controller.customerCartList.length, 1);
    expect(controller.customerCartList.first.userId, 123);

    controller.resetUserCard();
    controller.currentCartModel!.userId = 123;
    controller.currentCartModel!.userIndex = 1;
    controller.currentCartModel!.customerName = 'Repeat Customer';
    controller.currentCartModel!.cart!
        .add(_item(product: _product(stock: 5), quantity: 2));
    controller.addToHoldUserList();
    expect(controller.isUserExists(123), isTrue);
    expect(controller.customerCartList.length, 1);
    expect(controller.customerCartList.first.userId, 123);
    expect(controller.customerCartList.first.cart!.single.quantity, 2);
  });

  testWidgets('disposing CartController cancels the pending tax debounce',
      (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Builder(builder: (context) {
          ctx = context;
          return const SizedBox();
        }),
      ),
    ));
    final service = _FakeCartService();
    final controller = _RecordingCartController(service);
    controller.resetUserCard();
    controller.addToCart(
        ctx, _item(product: _product(stock: 5), quantity: 1, price: 50));
    controller.dispose();
    await tester.pump(const Duration(milliseconds: 600));
    expect(controller.taxCalls, 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('placeOrder warns when walk-in customers cannot buy the cart',
      (tester) async {
    final service = _FakeCartService();
    service.placeOrderHandler = (body) async => _ok(200, {
          'checkProductTypeForWalkingCustomer': true,
          'message': 'Walk-in blocked',
        });
    final cart = CartController(cartServiceInterface: service);
    final customer = CustomerController(cartServiceInterface: service);
    final order = _RecordingOrderController();
    final shop = _StubShopController();
    final theme = ThemeController(sharedPreferences: null);
    addTearDown(cart.dispose);
    addTearDown(customer.dispose);
    addTearDown(order.dispose);
    addTearDown(shop.dispose);
    addTearDown(theme.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<CartController>.value(value: cart),
        ChangeNotifierProvider<CustomerController>.value(value: customer),
        ChangeNotifierProvider<OrderController>.value(value: order),
        ChangeNotifierProvider<ShopController>.value(value: shop),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          _KeyLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const Scaffold(body: SizedBox()),
      ),
    ));

    cart.resetUserCard();
    cart.currentCartModel!.cart!
        .add(_item(product: _product(stock: 5), quantity: 2, price: 50));
    cart.calculateTotalAmount();
    cart.setCouponCodeAndAmount(10, 'CODE', isUpdate: false);

    final response = await cart.placeOrder(
        navigatorKey.currentContext!, PlaceOrderBody(cart: []));

    expect(response.response?.statusCode, 200);
    expect(cart.isLoading, isFalse);
    expect(cart.amount, 100);
    expect(cart.couponCodeAmount, 10);
    expect(order.calls, isEmpty);
    await tester.pump();
    expect(find.text('Walk-in blocked'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });
}
