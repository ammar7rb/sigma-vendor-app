import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/no_data_screen.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/paginated_list_view_widget.dart';
import 'package:sixvalley_vendor_app/features/home/widgets/order_widget.dart';
import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/order/domain/services/order_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order/screens/order_screen.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_list_filter_model.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/customer_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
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

class _CartServiceFake implements CartServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashServiceFake implements SplashServiceInterface {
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

class _OrderServiceFake implements OrderServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingOrderController extends OrderController {
  _RecordingOrderController() : super(orderServiceInterface: _OrderServiceFake());
  final List<String> calls = [];
  final List<int> setIndexCalls = [];
  OrderModel? model;
  int index = 0;
  String type = 'all';

  void setModel(OrderModel? value) {
    model = value;
    notifyListeners();
  }

  void setIndexValue(int value) {
    index = value;
    notifyListeners();
  }

  @override
  OrderModel? get orderModel => model;
  @override
  int get orderTypeIndex => index;
  @override
  String get orderType => type;

  @override
  Future<void> getOrderList(BuildContext? context, int offset, String status,
      OrderListFilterModel? filter,
      {bool reload = true}) async {
    calls.add('$offset:$status:${filter == null}:$reload');
  }

  @override
  void setIndex(BuildContext context, int idx, {bool notify = true}) {
    setIndexCalls.add(idx);
  }
}

ConfigModel _config() {
  final config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  );
  config.currencySymbolPosition = 'right';
  return config;
}

class _Host {
  _Host() {
    order = _RecordingOrderController();
    customer = CustomerController(cartServiceInterface: _CartServiceFake());
    splash = _SplashFake(_config());
    theme = ThemeController(sharedPreferences: null);
  }
  late final _RecordingOrderController order;
  late final CustomerController customer;
  late final _SplashFake splash;
  late final ThemeController theme;

  void dispose() {
    order.dispose();
    customer.dispose();
    splash.dispose();
    theme.dispose();
  }

  Future<void> pump(WidgetTester tester, {Locale locale = const Locale('en')}) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<OrderController>.value(value: order),
        ChangeNotifierProvider<CustomerController>.value(value: customer),
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          _KeyLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const OrderScreen(),
      ),
    ));
    await tester.pump();
  }
}

Order _order(int id, {String status = 'pending', double amount = 100}) {
  return Order.fromJson({
    'id': id,
    'order_status': status,
    'order_amount': amount,
    'order_details': [
      {
        'id': id * 10,
        'order_id': id,
        'product_id': 1,
        'seller_id': 1,
        'qty': 1,
        'price': 100,
        'tax': 0,
        'discount': 0,
      }
    ],
  });
}

void main() {
  testWidgets('initial load resets customer and shows shimmer until data',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    host.customer.resetCustomerId(isUpdate: false, customerId: 7);

    await host.pump(tester);

    expect(host.customer.customerId, -1);
    expect(host.order.calls, ['1:all:false:true']);
    expect(find.text('my_order'), findsOneWidget);
    expect(find.byType(OrderShimmer), findsOneWidget);
    expect(find.byType(OrderWidget), findsNothing);
    expect(find.byType(NoDataScreen), findsNothing);

    // A fresh screen uses the controller's current order type and filter.
    await tester.pumpWidget(const SizedBox());
    final pendingHost = _Host();
    addTearDown(pendingHost.dispose);
    pendingHost.order.type = 'pending';
    await pendingHost.pump(tester);
    expect(pendingHost.order.calls, ['1:pending:false:true']);
  });

  testWidgets('empty order list shows no data screen', (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    host.order.model = OrderModel(totalSize: 0, limit: 10, offset: 1, orders: []);

    await host.pump(tester);

    expect(find.byType(OrderShimmer), findsNothing);
    expect(find.byType(NoDataScreen), findsOneWidget);
    expect(find.text('no_order_found'), findsOneWidget);
    expect(find.byType(OrderWidget), findsNothing);
    expect(find.byType(PaginatedListViewWidget), findsNothing);
  });

  testWidgets('order list renders items, pagination and refresh callbacks',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    host.order.model = OrderModel(
      totalSize: 25,
      limit: 10,
      offset: 1,
      orders: [_order(1), _order(2, status: 'delivered', amount: 50)],
    );

    await host.pump(tester);

    expect(find.byType(OrderWidget), findsNWidgets(2));
    expect(find.text('#1'), findsOneWidget);
    expect(find.text('#2'), findsOneWidget);
    expect(find.byType(PaginatedListViewWidget), findsOneWidget);
    final paginated = tester
        .widget<PaginatedListViewWidget>(find.byType(PaginatedListViewWidget));
    expect(paginated.totalSize, 25);
    expect(paginated.offset, 1);

    host.order.calls.clear();
    await paginated.onPaginate(2);
    expect(host.order.calls, ['2:all:false:false']);

    host.order.calls.clear();
    final refresh =
        tester.widget<RefreshIndicator>(find.byType(RefreshIndicator));
    await refresh.onRefresh();
    expect(host.order.calls, ['1:all:false:true']);
  });

  testWidgets('order without orders list shows no data instead of crashing',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    host.order.model =
        OrderModel(totalSize: 0, limit: 10, offset: 1, orders: null);

    await host.pump(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(NoDataScreen), findsOneWidget);
    expect(find.byType(OrderShimmer), findsNothing);
  });

  testWidgets('order page with missing offset does not crash pagination',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    host.order.model = OrderModel(
      totalSize: 1,
      limit: 10,
      offset: null,
      orders: [_order(1)],
    );

    await host.pump(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(OrderWidget), findsOneWidget);
    final paginated = tester
        .widget<PaginatedListViewWidget>(find.byType(PaginatedListViewWidget));
    expect(paginated.offset, isNull);
  });

  testWidgets('tabs render localized labels, selection and setIndex callback',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);

    await host.pump(tester);
    expect(find.byType(OrderTypeButton), findsNWidgets(4));
    expect(find.text('All'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('vendor_orders_delivered'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    final allChip = tester.widget<ChoiceChip>(find.ancestor(
        of: find.text('All'), matching: find.byType(ChoiceChip)));
    expect(allChip.selected, isTrue);

    await tester.tap(find.text('New'));
    await tester.pump();
    expect(host.order.setIndexCalls, [1]);

    host.order.setIndexValue(3);
    await tester.pump();
    final deliveredChip = tester.widget<ChoiceChip>(find.ancestor(
        of: find.text('vendor_orders_delivered'),
        matching: find.byType(ChoiceChip)));
    expect(deliveredChip.selected, isTrue);
    final allChipAfter = tester.widget<ChoiceChip>(find.ancestor(
        of: find.text('All'), matching: find.byType(ChoiceChip)));
    expect(allChipAfter.selected, isFalse);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    final arabicHost = _Host();
    addTearDown(arabicHost.dispose);
    await arabicHost.pump(tester, locale: const Locale('ar'));
    expect(find.text('الكل'), findsOneWidget);
    expect(find.text('جديد'), findsOneWidget);
    expect(find.text('vendor_orders_delivered'), findsOneWidget);
    expect(find.text('طلبات معلقة'), findsOneWidget);
    await tester.tap(find.text('جديد'));
    await tester.pump();
    expect(arabicHost.order.setIndexCalls, [1]);
  });
}
