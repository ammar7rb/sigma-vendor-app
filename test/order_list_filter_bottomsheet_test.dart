import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_date_picker_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:sixvalley_vendor_app/features/order/domain/services/order_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_list_filter_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/order_list_filter_bottomsheet_widget.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/customer_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/category_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

ApiResponse _ok(dynamic data) => ApiResponse.withSuccess(Response(
    requestOptions: RequestOptions(path: '/orders'),
    statusCode: 200,
    data: data));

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
  bool shouldReload(covariant _KeyLabelsDelegate oldDelegate) => false;
}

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
  ConfigModel? get configModel => _config;

  @override
  CurrencyList? get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);

  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(code: 'USD', symbol: r'$', exchangeRate: 1);
}

class _OrderService extends Fake implements OrderServiceInterface {
  final List<Map<String, Object?>> calls = [];
  ApiResponse response = _ok({'orders': [], 'offset': 1, 'total_size': 0});

  @override
  Future<dynamic> getOrderList(
      int offset, String status, OrderListFilterModel? filter) {
    calls.add({'offset': offset, 'status': status, 'filter': filter});
    return Future.value(response);
  }
}

class _ProductService extends Fake implements ProductServiceInterface {}

class _CategoryService extends Fake implements CategoryServiceInterface {}

class _CartService extends Fake implements CartServiceInterface {}

class _Harness {
  _Harness({
    required this.orderService,
    required this.order,
    required this.products,
    required this.category,
    required this.customer,
    required this.cart,
    required this.splash,
    required this.theme,
    required this.localization,
  });

  final _OrderService orderService;
  final OrderController order;
  final ProductController products;
  final CategoryController category;
  final CustomerController customer;
  final CartController cart;
  final _Splash splash;
  final ThemeController theme;
  final LocalizationController localization;
}

ThemeData _theme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A428A)),
      primaryColor: const Color(0xFF1A428A),
      cardColor: Colors.white,
      hintColor: const Color(0xFF667085),
      highlightColor: const Color(0xFFF2F4F7),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF101828)),
      ),
    );

Future<_Harness> _pump(
  WidgetTester tester, {
  void Function(_Harness harness)? beforeOpen,
  void Function(_Harness harness)? afterOpen,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 3200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final splash = _Splash();
  final theme = ThemeController(sharedPreferences: null);
  final localization = LocalizationController(sharedPreferences: prefs);
  final category = CategoryController(categoryServiceInterface: _CategoryService());
  final products = ProductController(productServiceInterface: _ProductService());
  final cartService = _CartService();
  final cart = CartController(cartServiceInterface: cartService);
  final customer = CustomerController(cartServiceInterface: cartService);
  final orderService = _OrderService();
  final order = OrderController(orderServiceInterface: orderService);
  addTearDown(order.dispose);
  addTearDown(customer.dispose);
  addTearDown(cart.dispose);
  addTearDown(products.dispose);
  addTearDown(category.dispose);
  addTearDown(localization.dispose);
  addTearDown(theme.dispose);
  addTearDown(splash.dispose);

  final harness = _Harness(
    orderService: orderService,
    order: order,
    products: products,
    category: category,
    customer: customer,
    cart: cart,
    splash: splash,
    theme: theme,
    localization: localization,
  );

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<LocalizationController>.value(value: localization),
      ChangeNotifierProvider<CategoryController>.value(value: category),
      ChangeNotifierProvider<ProductController>.value(value: products),
      ChangeNotifierProvider<CartController>.value(value: cart),
      ChangeNotifierProvider<CustomerController>.value(value: customer),
      ChangeNotifierProvider<OrderController>.value(value: order),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: _theme(),
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
      ],
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const OrderListFilterBottomSheet(),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  beforeOpen?.call(harness);
  await tester.pump();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  afterOpen?.call(harness);
  await tester.pump();
  return harness;
}

dynamic _buttonWidget(WidgetTester tester) => tester.widget<Widget>(
    find.byWidgetPredicate((widget) => widget.runtimeType.toString() == '_ButtonWidget'));

void main() {
  testWidgets('renders every filter section with initial values', (tester) async {
    final harness = await _pump(tester);
    expect(tester.takeException(), isNull);
    expect(harness.products.minPrice, isNull);
    expect(harness.products.maxPrice, 100.0);
    expect(harness.order.filterModel.filterDateType, 'all_time');

    for (final key in [
      'filter_data',
      'date_type',
      'all_time',
      'show_order_for',
      'only_pos_orders',
      'only_website_orders',
      'edit_order_amount_settlement',
      'has_return_amount',
      'has_due_amount',
      'order_status',
      'pending',
      'confirmed',
      'packaging',
      'out_for_delivery',
      'delivered',
      'canceled',
      'returned',
      'failed',
      'payment_status',
      'paid',
      'unpaid',
      'customer',
      'select_customer',
      'clear_filter',
      'filter',
    ]) {
      expect(find.text(key), findsOneWidget, reason: key);
    }
  });

  testWidgets('checkboxes toggle each filter field and untoggle back',
      (tester) async {
    final harness = await _pump(tester);
    final filter = harness.order.filterModel;

    Future<void> toggle(String key) async {
      await tester.ensureVisible(find.text(key));
      await tester.pumpAndSettle();
      await tester.tap(find.text(key));
      await tester.pump();
    }

    await toggle('only_pos_orders');
    expect(harness.order.filterModel.onlyPosOrder, 1);
    await toggle('only_pos_orders');
    expect(harness.order.filterModel.onlyPosOrder, 0);

    await toggle('only_website_orders');
    expect(harness.order.filterModel.onlyWebsiteOrders, 1);
    await toggle('only_website_orders');
    expect(harness.order.filterModel.onlyWebsiteOrders, 0);

    await toggle('has_return_amount');
    expect(harness.order.filterModel.hasReturnAmount, 1);
    await toggle('has_return_amount');
    expect(harness.order.filterModel.hasReturnAmount, 0);

    await toggle('has_due_amount');
    expect(harness.order.filterModel.hasDueAmount, 1);
    await toggle('has_due_amount');
    expect(harness.order.filterModel.hasDueAmount, 0);

    final statusKeys = {
      'pending': 'pending',
      'confirmed': 'confirmed',
      'packaging': 'processing',
      'out_for_delivery': 'out_for_delivery',
      'delivered': 'delivered',
      'canceled': 'canceled',
      'returned': 'returned',
      'failed': 'failed',
    };
    for (final entry in statusKeys.entries) {
      await toggle(entry.key);
    }
    expect(harness.order.filterModel.orderStatus.toSet(),
        statusKeys.values.toSet());
    expect(harness.order.filterModel.orderStatus.length, 8);

    await toggle('pending');
    expect(harness.order.filterModel.orderStatus, isNot(contains('pending')));
    expect(harness.order.filterModel.orderStatus.length, 7);
    await toggle('packaging');
    expect(harness.order.filterModel.orderStatus, isNot(contains('processing')));

    await toggle('paid');
    expect(harness.order.filterModel.paymentStatusPaid, 1);
    await toggle('paid');
    expect(harness.order.filterModel.paymentStatusPaid, 0);
    await toggle('unpaid');
    expect(harness.order.filterModel.paymentStatusUnpaid, 1);
    await toggle('unpaid');
    expect(harness.order.filterModel.paymentStatusUnpaid, 0);

    expect(identical(harness.order.filterModel, filter), isTrue);
  });

  testWidgets('custom date type reveals date pickers and validates selection',
      (tester) async {
    final harness = await _pump(tester);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('custom_date').last);
    await tester.pumpAndSettle();

    expect(harness.order.filterModel.filterDateType, 'custom_date');
    expect(find.text('from'), findsOneWidget);
    expect(find.text('to'), findsOneWidget);
    expect(find.text('select_date'), findsNWidgets(2));
    expect(find.byType(CustomDatePickerWidget), findsNWidgets(2));

    await tester.tap(find.text('filter'));
    await tester.pumpAndSettle();

    expect(find.text('please_select_start_and_end_date'), findsOneWidget);
    expect(harness.orderService.calls, isEmpty);
    expect(find.byType(OrderListFilterBottomSheet), findsNothing);
  });

  testWidgets('filter button assigns selected customer and reloads orders',
      (tester) async {
    final harness = await _pump(
      tester,
      beforeOpen: (h) {
        h.order.filterModel.filterDateType = 'today';
        h.customer.resetCustomerId(customerId: 7);
      },
    );

    await tester.tap(find.text('filter'));
    await tester.pumpAndSettle();

    expect(find.byType(OrderListFilterBottomSheet), findsNothing);
    expect(harness.orderService.calls, hasLength(1));
    final call = harness.orderService.calls.single;
    expect(call['offset'], 1);
    expect(call['status'], 'all');
    expect(identical(call['filter'], harness.order.filterModel), isTrue);
    expect(harness.order.filterModel.selectedCustomerId, '7');
    expect(harness.order.filterModel.filterDateType, 'today');
    expect(harness.order.isFilterActive, isTrue);
  });

  testWidgets('filter button maps the zero customer id to its string',
      (tester) async {
    final harness = await _pump(
      tester,
      beforeOpen: (h) {
        h.order.filterModel.filterDateType = 'today';
        h.customer.resetCustomerId(customerId: 0);
      },
    );

    await tester.tap(find.text('filter'));
    await tester.pumpAndSettle();

    expect(harness.orderService.calls, hasLength(1));
    expect(harness.order.filterModel.selectedCustomerId, '0');
  });

  testWidgets('filter button maps the reset minus-one customer to all',
      (tester) async {
    final harness = await _pump(
      tester,
      beforeOpen: (h) {
        h.order.filterModel.filterDateType = 'today';
        h.customer.resetCustomerId(customerId: -1);
      },
    );

    await tester.tap(find.text('filter'));
    await tester.pumpAndSettle();

    expect(harness.orderService.calls, hasLength(1));
    expect(harness.order.filterModel.selectedCustomerId, 'all');
  });

  testWidgets('filter button stays disabled when nothing is filterable',
      (tester) async {
    final harness = await _pump(
      tester,
      beforeOpen: (h) {
        h.order.filterModel = OrderListFilterModel(filterDateType: null);
        h.customer.resetCustomerId(customerId: 0);
      },
    );

    var buttons =
        tester.widgetList<CustomButtonWidget>(find.byType(CustomButtonWidget));
    var filter = buttons.singleWhere((button) => button.btnTxt == 'filter');
    final clear = buttons.singleWhere((button) => button.btnTxt == 'clear_filter');
    expect(filter.onTap, isNull);
    expect(filter.backgroundColor, _theme().hintColor.withValues(alpha: .5));
    expect(clear.onTap, isNotNull);

    await tester.tap(find.text('filter'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(harness.orderService.calls, isEmpty);
    expect(find.byType(OrderListFilterBottomSheet), findsOneWidget);
  });

  testWidgets('selected customer still requires a filter to enable apply',
      (tester) async {
    final harness = await _pump(
      tester,
      beforeOpen: (h) {
        h.order.filterModel = OrderListFilterModel(filterDateType: null);
        h.customer.resetCustomerId(customerId: 7);
      },
    );

    final buttons =
        tester.widgetList<CustomButtonWidget>(find.byType(CustomButtonWidget));
    final filter = buttons.singleWhere((button) => button.btnTxt == 'filter');
    expect(filter.backgroundColor, _theme().primaryColor);
    expect(filter.onTap, isNull);
    expect(harness.orderService.calls, isEmpty);
  });

  testWidgets('clear filter resets model, customer, cart field and reloads',
      (tester) async {
    final harness = await _pump(
      tester,
      beforeOpen: (h) {
        h.order.filterModel = OrderListFilterModel(
          filterDateType: 'today',
          onlyPosOrder: 1,
          onlyWebsiteOrders: 1,
          hasReturnAmount: 1,
          hasDueAmount: 1,
          orderStatus: ['pending', 'delivered'],
          paymentStatusPaid: 1,
          paymentStatusUnpaid: 1,
          selectedCustomerId: '5',
        );
        h.customer.resetCustomerId(customerId: 9);
        h.cart.searchCustomerController.text = 'Walk-in';
      },
    );

    expect(find.text('Walk-in'), findsOneWidget);
    expect(find.text('select_customer'), findsNothing);

    await tester.tap(find.text('clear_filter'));
    await tester.pumpAndSettle();

    expect(harness.orderService.calls, hasLength(2));
    final resetCall = harness.orderService.calls[0];
    expect(resetCall['offset'], 1);
    expect(resetCall['status'], '');
    expect(resetCall['filter'], isNull);
    final call = harness.orderService.calls[1];
    expect(call['offset'], 1);
    expect(call['status'], 'all');
    expect(identical(call['filter'], harness.order.filterModel), isTrue);
    expect(harness.order.filterModel.filterDateType, 'all_time');
    expect(harness.order.filterModel.onlyPosOrder, isNull);
    expect(harness.order.filterModel.onlyWebsiteOrders, isNull);
    expect(harness.order.filterModel.hasReturnAmount, isNull);
    expect(harness.order.filterModel.hasDueAmount, isNull);
    expect(harness.order.filterModel.orderStatus, isEmpty);
    expect(harness.order.filterModel.paymentStatusPaid, isNull);
    expect(harness.order.filterModel.paymentStatusUnpaid, isNull);
    expect(harness.order.filterModel.selectedCustomerId, isNull);
    expect(harness.customer.customerId, -1);
    expect(harness.cart.searchCustomerController.text, '');
    expect(find.byType(OrderListFilterBottomSheet), findsOneWidget);
    expect(find.text('select_customer'), findsOneWidget);
  });

  testWidgets('order status section is hidden outside the all orders tab',
      (tester) async {
    final harness = await _pump(
      tester,
      beforeOpen: (h) {
        h.order.setIndex(navigatorKey.currentContext!, 1);
      },
    );
    expect(harness.order.orderType, 'pending');
    expect(find.text('order_status'), findsNothing);
    expect(find.text('pending'), findsNothing);
    expect(find.text('payment_status'), findsOneWidget);
    expect(find.text('show_order_for'), findsOneWidget);
  });

  testWidgets('tapping the sheet clamps invalid price ranges to system rules',
      (tester) async {
    final harness = await _pump(tester);
    final dynamic button = _buttonWidget(tester);
    final minController = button.minPriceController as TextEditingController;
    final maxController = button.maxPriceController as TextEditingController;
    expect(minController.text, '0');
    expect(maxController.text, '100');

    harness.products
        .setPriceRangeValidity(minPrice: 200, maxPrice: 50, isValid: false);
    await tester.pump();
    await tester.tap(find.text('filter_data'));
    await tester.pump();

    expect(harness.products.minPrice, 100.0);
    expect(harness.products.maxPrice, 100.0);
    expect(harness.products.isPriceRangeValid, isTrue);
    expect(minController.text, '100.0');
    expect(maxController.text, '100.0');

    harness.products
        .setPriceRangeValidity(minPrice: 80, maxPrice: 20, isValid: false);
    await tester.pump();
    await tester.tap(find.text('filter_data'));
    await tester.pump();

    expect(harness.products.minPrice, 80.0);
    expect(harness.products.maxPrice, 80.0);
    expect(harness.products.isPriceRangeValid, isTrue);
    expect(minController.text, '80.0');
    expect(maxController.text, '80.0');
  });

  testWidgets('disposes both price controllers when the sheet is unmounted',
      (tester) async {
    await _pump(tester);
    final dynamic button = _buttonWidget(tester);
    final minController = button.minPriceController as TextEditingController;
    final maxController = button.maxPriceController as TextEditingController;

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(() => minController.addListener(() {}), throwsFlutterError,
        reason: 'min price controller must be disposed with the sheet');
    expect(() => maxController.addListener(() {}), throwsFlutterError,
        reason: 'max price controller must be disposed with the sheet');
  });
}
