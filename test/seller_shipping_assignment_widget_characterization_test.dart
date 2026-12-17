import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/controllers/order_details_controller.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_list_filter_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_setup_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/screens/seller_shipping_support_screen.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/seller_shipping_assignment_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';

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

class _OrderDetailsFake extends Fake
    with ChangeNotifier
    implements OrderDetailsController {
  @override
  bool isLoading = false;
  @override
  bool actionInProgress = false;
  @override
  String? proofError;
  @override
  List<Map<String, dynamic>> shippingProofs = [];
  final List<String> detailCalls = [];
  final List<OrderSetupModel> setups = [];
  final List<String> respondCalls = [];
  bool respondResult = true;
  Object? respondError;
  Completer<void>? openCompleter;
  Object? openError;
  final List<String> openCalls = [];

  @override
  Future<void> getOrderDetails(String orderID) async {
    detailCalls.add(orderID);
    notifyListeners();
  }

  @override
  Future<void> setUpOrder({required OrderSetupModel orderSetupModel}) async {
    setups.add(orderSetupModel);
  }

  @override
  Future<bool> respondToShipping(
      String orderID, String decision, String reason) async {
    respondCalls.add('$orderID:$decision:$reason');
    if (respondError != null) throw respondError!;
    return respondResult;
  }

  @override
  Future<bool> submitShippingProof(
      String orderID, String status, String proofPath, String note) async {
    return false;
  }

  @override
  Future<void> openShippingProof(
      String orderID, int proofId, String originalName) async {
    openCalls.add('$orderID:$proofId:$originalName');
    if (openError != null) throw openError!;
    if (openCompleter != null) await openCompleter!.future;
  }
}

class _OrderControllerFake extends Fake
    with ChangeNotifier
    implements OrderController {
  @override
  String get orderType => 'all';
  @override
  OrderListFilterModel filterModel = OrderListFilterModel();
  final List<String> listCalls = [];

  @override
  Future<void> getOrderList(BuildContext? context, int offset, String status,
      OrderListFilterModel? filter, {bool reload = true}) async {
    listCalls.add('$offset:$status:${filter != null}');
  }
}

class _WalletControllerFake extends Fake
    with ChangeNotifier
    implements WalletController {
  int overviewCalls = 0;
  int balanceCalls = 0;

  @override
  Future<void> getSellerDashboardOverview() async {
    overviewCalls++;
  }

  @override
  Future<bool> getSellerBalance([BuildContext? context]) async {
    balanceCalls++;
    return true;
  }
}

class _AuthFake extends Fake with ChangeNotifier implements AuthController {
  @override
  String getUserToken() => 'token';
}

class _SplashFake extends Fake with ChangeNotifier implements SplashController {
  @override
  cfg.ConfigModel get configModel {
    final model = cfg.ConfigModel(
      languageList: [cfg.Language(code: 'en')],
      currencyList: [
        cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0)
      ],
      systemDefaultCurrency: 1,
      currencyModel: 'single_currency',
      decimalPointSettings: 2,
    );
    model.currencySymbolPosition = 'right';
    return model;
  }

  @override
  cfg.CurrencyList get myCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
  @override
  cfg.CurrencyList get usdCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
  @override
  cfg.CurrencyList get defaultCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
}

class _Controllers {
  _Controllers(this.details, this.orders, this.wallet);
  final _OrderDetailsFake details;
  final _OrderControllerFake orders;
  final _WalletControllerFake wallet;
}

Order _order(String status, {Map<String, dynamic>? assignment}) {
  return Order.fromJson({
    'id': 12,
    'order_status': status,
    'payment_status': 'unpaid',
    if (assignment != null) 'shipping_assignment': assignment,
  });
}

Map<String, dynamic> _assignment({
  String status = 'assigned',
  String party = 'seller',
  dynamic entitlement = 85,
  dynamic sellerCost,
  List<String> allowed = const [],
  Map<String, dynamic>? response,
  dynamic tracking,
  String? instructions,
  String? expected,
  String? dueAt,
}) {
  return {
    'status': status,
    'responsible_party': party,
    'seller_entitlement': entitlement,
    'seller_cost': sellerCost,
    'allowed_seller_statuses': allowed,
    'seller_shipping_response': response ?? {'required': false},
    if (tracking != null) 'tracking_number': tracking,
    if (instructions != null) 'instructions': instructions,
    if (expected != null) 'expected_delivery_date': expected,
    if (dueAt != null) 'sales_due_at': dueAt,
  };
}

String _fmt(String iso) =>
    DateFormat.yMMMd('en').format(DateTime.parse(iso).toLocal());

Future<_Controllers> _pump(WidgetTester tester, Order order) async {
  tester.view.physicalSize = const Size(500, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final details = _OrderDetailsFake();
  final orders = _OrderControllerFake();
  final wallet = _WalletControllerFake();
  final splash = _SplashFake();
  final auth = _AuthFake();
  addTearDown(() {
    details.dispose();
    orders.dispose();
    wallet.dispose();
    splash.dispose();
    auth.dispose();
  });
  await tester.pumpWidget(MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<OrderDetailsController>.value(value: details),
      ChangeNotifierProvider<OrderController>.value(value: orders),
      ChangeNotifierProvider<WalletController>.value(value: wallet),
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<AuthController>.value(value: auth),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
          body: SingleChildScrollView(
              child: SellerShippingAssignmentWidget(order: order))),
    ),
  ));
  await tester.pumpAndSettle();
  return _Controllers(details, orders, wallet);
}

Future<_Controllers> _pumpPushed(WidgetTester tester, Order order) async {
  tester.view.physicalSize = const Size(500, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final details = _OrderDetailsFake();
  final orders = _OrderControllerFake();
  final wallet = _WalletControllerFake();
  final splash = _SplashFake();
  final auth = _AuthFake();
  addTearDown(() {
    details.dispose();
    orders.dispose();
    wallet.dispose();
    splash.dispose();
    auth.dispose();
  });
  final navKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<OrderDetailsController>.value(value: details),
      ChangeNotifierProvider<OrderController>.value(value: orders),
      ChangeNotifierProvider<WalletController>.value(value: wallet),
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<AuthController>.value(value: auth),
    ],
    child: MaterialApp(
      navigatorKey: navKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const Scaffold(body: Text('root')),
    ),
  ));
  await tester.pump();
  navKey.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
          body: SingleChildScrollView(
              child: SellerShippingAssignmentWidget(order: order)))));
  await tester.pumpAndSettle();
  return _Controllers(details, orders, wallet);
}

Finder _buttonWithText(String text, Type type) =>
    find.ancestor(of: find.text(text), matching: find.byType(type));

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  testWidgets('hidden unless shipping assignment is assigned', (tester) async {
    await _pump(
        tester, Order.fromJson({'id': 12, 'order_status': 'processing'}));
    expect(find.byType(Card), findsNothing);
    expect(find.text('shipping_assignment'), findsNothing);

    await _pump(
        tester,
        _order('processing',
            assignment: _assignment(status: 'pending')));
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('assigned seller order shows details, status controls and proof form',
      (tester) async {
    final c = await _pump(
        tester,
        _order('processing',
            assignment: _assignment(
              party: 'seller',
              entitlement: 85,
              tracking: 'TRK-123',
              instructions: 'Call before delivery',
              expected: '2026-12-20T10:00:00Z',
              dueAt: '2026-12-25T10:00:00Z',
              allowed: [
                'confirmed',
                'processing',
                'out_for_delivery',
                'delivered'
              ],
            )));

    expect(find.byIcon(Icons.local_shipping_outlined), findsOneWidget);
    expect(find.text('shipping_assignment'), findsOneWidget);
    expect(find.text('shipping_party'), findsOneWidget);
    expect(find.text('seller_shipping'), findsOneWidget);
    expect(find.text('company_shipping'), findsNothing);
    expect(find.text('finance_shipping_due'), findsOneWidget);
    expect(find.text('85.00EGP'), findsOneWidget);
    expect(find.text('expected_delivery_date'), findsOneWidget);
    expect(find.text(_fmt('2026-12-20T10:00:00Z')), findsOneWidget);
    expect(find.text('sales_due_date'), findsOneWidget);
    expect(find.text(_fmt('2026-12-25T10:00:00Z')), findsOneWidget);
    expect(find.text('tracking_id'), findsOneWidget);
    expect(find.text('TRK-123'), findsOneWidget);
    expect(find.text('Call before delivery'), findsOneWidget);
    expect(find.text('vendor_fulfillment_cta'), findsOneWidget);
    expect(find.text('company_manages_shipping_status_after_packaging'),
        findsNothing);

    for (final status in [
      'confirmed',
      'processing',
      'out_for_delivery',
      'delivered'
    ]) {
      final button = tester
          .widget<OutlinedButton>(_buttonWithText(status, OutlinedButton));
      expect(button.onPressed, isNotNull, reason: status);
    }
    expect(
        find.descendant(
            of: _buttonWithText('processing', OutlinedButton),
            matching: find.byIcon(Icons.check_circle)),
        findsOneWidget);
    expect(
        find.descendant(
            of: _buttonWithText('confirmed', OutlinedButton),
            matching: find.byIcon(Icons.circle_outlined)),
        findsOneWidget);

    // Proof form is visible and waits for a file.
    expect(find.text('seller_journey_delivery_proof'), findsOneWidget);
    expect(find.text('seller_journey_proof_notice'), findsOneWidget);
    final noteField = tester.widget<TextField>(find.byType(TextField));
    expect(noteField.maxLines, 2);
    expect(noteField.maxLength, 1000);
    expect(noteField.enabled, isTrue);
    expect(noteField.decoration?.labelText, 'note');
    final attach =
        tester.widget<OutlinedButton>(_buttonWithText(
            'seller_journey_select_document', OutlinedButton));
    expect(attach.onPressed, isNotNull);
    final submit = tester.widget<FilledButton>(
        _buttonWithText('delivered', FilledButton));
    expect(submit.onPressed, isNull);

    // Proof history is empty and support action exists.
    expect(find.text('seller_journey_proof_history'), findsOneWidget);
    expect(find.text('finance_empty'), findsOneWidget);
    final support = tester.widget<OutlinedButton>(
        _buttonWithText('shipping_due_support_action', OutlinedButton));
    expect(support.onPressed, isNotNull);
    expect(c.details.actionInProgress, isFalse);
  });

  testWidgets('actionInProgress and isLoading disable controls appropriately',
      (tester) async {
    final c = await _pump(
        tester,
        _order('processing',
            assignment: _assignment(
              allowed: [
                'confirmed',
                'processing',
                'out_for_delivery',
                'delivered'
              ],
            )));

    c.details.actionInProgress = true;
    c.details.notifyListeners();
    await tester.pump();
    for (final status in [
      'confirmed',
      'processing',
      'out_for_delivery',
      'delivered'
    ]) {
      final button = tester
          .widget<OutlinedButton>(_buttonWithText(status, OutlinedButton));
      expect(button.onPressed, isNull, reason: status);
    }
    expect(
        tester
            .widget<OutlinedButton>(_buttonWithText(
                'seller_journey_select_document', OutlinedButton))
            .onPressed,
        isNull);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);

    c.details.actionInProgress = false;
    c.details.isLoading = true;
    c.details.notifyListeners();
    await tester.pump();
    for (final status in [
      'confirmed',
      'processing',
      'out_for_delivery',
      'delivered'
    ]) {
      final button = tester
          .widget<OutlinedButton>(_buttonWithText(status, OutlinedButton));
      expect(button.onPressed, isNull, reason: status);
    }
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
    expect(
        tester
            .widget<OutlinedButton>(_buttonWithText(
                'seller_journey_select_document', OutlinedButton))
            .onPressed,
        isNotNull);
  });

  testWidgets('status buttons set up order or scroll for delivered',
      (tester) async {
    final c = await _pump(
        tester,
        _order('processing',
            assignment: _assignment(
              allowed: ['confirmed', 'out_for_delivery', 'delivered'],
            )));

    final outForDelivery = _buttonWithText('out_for_delivery', OutlinedButton);
    await tester.ensureVisible(outForDelivery);
    await tester.tap(outForDelivery);
    await tester.pump();
    expect(c.details.setups.length, 1);
    expect(c.details.setups.single.orderId, 12);
    expect(c.details.setups.single.orderStatus, 'out_for_delivery');
    expect(c.details.setups.single.paymentStatus, 'unpaid');

    // Delivered status only scrolls to the proof section without updating order.
    final deliveredButton = _buttonWithText('delivered', OutlinedButton);
    await tester.ensureVisible(deliveredButton);
    await tester.tap(deliveredButton);
    await tester.pump();
    expect(c.details.setups.length, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('completed order hides proof form and shows completion state',
      (tester) async {
    await _pump(
        tester,
        _order('delivered',
            assignment: _assignment(
              party: 'seller',
            )));
    expect(find.text('seller_journey_completed'), findsOneWidget);
    expect(find.byIcon(Icons.task_alt), findsOneWidget);
    expect(find.byIcon(Icons.local_shipping_outlined), findsNothing);
    expect(find.text('seller_journey_delivery_proof'), findsNothing);
    expect(find.text('seller_journey_proof_notice'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.widgetWithText(FilledButton, 'delivered'), findsNothing);
    final delivered =
        tester.widget<OutlinedButton>(_buttonWithText('delivered', OutlinedButton));
    expect(delivered.onPressed, isNull);
  });

  testWidgets('terminal states hide proof form while processing keeps it',
      (tester) async {
    for (final status in ['canceled', 'cancelled', 'returned', 'failed']) {
      await _pump(
          tester,
          _order(status,
              assignment: _assignment(allowed: ['delivered'])));
      expect(find.text('seller_journey_delivery_proof'), findsNothing,
          reason: status);
      expect(find.text('seller_journey_completed'), findsNothing,
          reason: status);
    }
    await _pump(
        tester,
        _order('processing',
            assignment: _assignment(allowed: ['delivered'])));
    expect(find.text('seller_journey_delivery_proof'), findsOneWidget);
    final delivered =
        tester.widget<OutlinedButton>(_buttonWithText('delivered', OutlinedButton));
    expect(delivered.onPressed, isNotNull);
  });

  testWidgets('company shipping shows company note and hides proof form',
      (tester) async {
    await _pump(
        tester,
        _order('processing',
            assignment: _assignment(
              party: 'company',
              allowed: ['delivered'],
            )));
    expect(find.text('company_shipping'), findsOneWidget);
    expect(find.text('seller_shipping'), findsNothing);
    expect(find.text('company_manages_shipping_status_after_packaging'),
        findsOneWidget);
    expect(find.text('seller_journey_delivery_proof'), findsNothing);
  });

  testWidgets('missing or invalid dates and missing entitlement fall back',
      (tester) async {
    await _pump(
        tester,
        _order('processing',
            assignment: {
              'status': 'assigned',
              'responsible_party': 'seller',
              'seller_cost': 40.5,
              'allowed_seller_statuses': [],
              'seller_shipping_response': {'required': false},
              'expected_delivery_date': 'bad-date',
              'sales_due_at': null,
            }));
    expect(find.text('40.50EGP'), findsOneWidget);
    expect(find.text('finance_not_set'), findsNWidgets(2));
    expect(find.text('tracking_id'), findsNothing);

    await _pump(
        tester,
        _order('processing',
            assignment: _assignment(entitlement: null, sellerCost: null)));
    expect(find.text('0.00EGP'), findsOneWidget);
  });

  testWidgets('needsResponse shows response actions and accept refreshes lists',
      (tester) async {
    final c = await _pump(
        tester,
        _order('processing',
            assignment: _assignment(
              response: {
                'required': true,
                'due_at': '2026-12-22T10:00:00Z'
              },
              allowed: ['confirmed'],
            )));

    expect(find.text('seller_journey_accept_terms'), findsOneWidget);
    expect(find.text('seller_journey_response_due'), findsOneWidget);
    expect(find.text(_fmt('2026-12-22T10:00:00Z')), findsOneWidget);
    expect(find.text('seller_journey_delivery_proof'), findsNothing);

    final reject = _buttonWithText('seller_journey_reject', OutlinedButton);
    expect(tester.widget<OutlinedButton>(reject).onPressed, isNotNull);
    expect(
        tester
            .widget<OutlinedButton>(_buttonWithText('confirmed', OutlinedButton))
            .onPressed,
        isNotNull);
    for (final status in ['processing', 'out_for_delivery', 'delivered']) {
      expect(
          tester
              .widget<OutlinedButton>(_buttonWithText(status, OutlinedButton))
              .onPressed,
          isNull,
          reason: status);
    }

    await tester.ensureVisible(_buttonWithText('confirmed', OutlinedButton));
    await tester.tap(_buttonWithText('confirmed', OutlinedButton));
    await tester.pumpAndSettle();
    expect(c.details.respondCalls, ['12:accept:']);
    expect(c.orders.listCalls.length, 1);
    expect(c.orders.listCalls.single.startsWith('1:all:'), isTrue);
    expect(c.wallet.overviewCalls, 1);
    expect(c.wallet.balanceCalls, 1);

    // actionInProgress disables reject; isLoading alone does not.
    c.details.isLoading = true;
    c.details.notifyListeners();
    await tester.pump();
    expect(tester.widget<OutlinedButton>(reject).onPressed, isNotNull);
    expect(
        tester
            .widget<OutlinedButton>(_buttonWithText('confirmed', OutlinedButton))
            .onPressed,
        isNull);
    c.details.isLoading = false;
    c.details.actionInProgress = true;
    c.details.notifyListeners();
    await tester.pump();
    expect(tester.widget<OutlinedButton>(reject).onPressed, isNull);
  });

  testWidgets('reject dialog validates, submits reason and pops on success',
      (tester) async {
    final c = await _pumpPushed(
        tester,
        _order('processing',
            assignment: _assignment(
              response: {'required': true},
              allowed: [],
            )));
    await tester.tap(_buttonWithText('seller_journey_reject', OutlinedButton));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    // Empty reason keeps dialog open and does not call controller.
    await tester.tap(find.widgetWithText(FilledButton, 'submit'));
    await tester.pump();
    expect(c.details.respondCalls, isEmpty);
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Damaged item');
    await tester.tap(find.widgetWithText(FilledButton, 'submit'));
    await tester.pumpAndSettle();
    expect(c.details.respondCalls, ['12:reject:Damaged item']);
    expect(c.orders.listCalls.length, 1);
    expect(c.wallet.overviewCalls, 1);
    expect(c.wallet.balanceCalls, 1);
    // Reject pops the pushed page after success.
    expect(find.text('root'), findsOneWidget);
    expect(find.byType(SellerShippingAssignmentWidget), findsNothing);
  });

  testWidgets('reject cancel, failure and thrown errors keep page state',
      (tester) async {
    final c = await _pumpPushed(
        tester,
        _order('processing',
            assignment: _assignment(
              response: {'required': true},
              allowed: [],
            )));
    await tester.tap(_buttonWithText('seller_journey_reject', OutlinedButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(c.details.respondCalls, isEmpty);
    expect(find.byType(SellerShippingAssignmentWidget), findsOneWidget);

    // False result does not refresh or pop.
    c.details.respondResult = false;
    await tester.tap(_buttonWithText('seller_journey_reject', OutlinedButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'No reason');
    await tester.tap(find.widgetWithText(FilledButton, 'submit'));
    await tester.pumpAndSettle();
    expect(c.details.respondCalls, ['12:reject:No reason']);
    expect(c.orders.listCalls, isEmpty);
    expect(find.byType(SellerShippingAssignmentWidget), findsOneWidget);

    // Thrown error shows failure snackbar and stays on page.
    c.details.respondError = Exception('offline');
    await tester.tap(_buttonWithText('seller_journey_reject', OutlinedButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Again');
    await tester.tap(find.widgetWithText(FilledButton, 'submit'));
    await tester.pumpAndSettle();
    expect(find.text('seller_journey_action_failed'), findsOneWidget);
    expect(find.byType(SellerShippingAssignmentWidget), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('proof history error retries and proof tiles open files',
      (tester) async {
    final c = await _pump(tester,
        _order('processing', assignment: _assignment(allowed: ['delivered'])));
    c.details.proofError = 'custom_proof_error';
    c.details.notifyListeners();
    await tester.pump();
    expect(find.text('custom_proof_error'), findsOneWidget);
    expect(find.text('finance_empty'), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'custom_proof_error'));
    await tester.pump();
    expect(c.details.detailCalls, ['12']);

    c.details.proofError = null;
    c.details.shippingProofs = [
      {
        'id': 9,
        'original_name': 'delivery.pdf',
        'shipping_status': 'delivered',
        'created_at': '2026-12-01T10:00:00Z',
        'note': 'signed',
        'review_note': 'approved',
      },
      {
        'id': 10,
        'shipping_status': 'processing',
        'created_at': 'bad-date',
        'note': null,
        'review_note': null,
      },
    ];
    c.details.notifyListeners();
    await tester.pump();
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('delivery.pdf'), findsOneWidget);
    expect(find.text('seller_journey_delivery_proof'), findsNWidgets(2));
    expect(
        find.text(
            'delivered • ${_fmt('2026-12-01T10:00:00Z')}\nsigned\napproved'),
        findsOneWidget);
    expect(find.text('processing • finance_not_set\n'), findsOneWidget);

    final openButtons = find.byIcon(Icons.open_in_new);
    expect(openButtons, findsNWidgets(2));
    c.details.openCompleter = Completer<void>();
    await tester.tap(openButtons.first);
    await tester.pump();
    expect(c.details.openCalls, ['12:9:delivery.pdf']);
    expect(
        tester.widget<IconButton>(find.byType(IconButton).first).onPressed,
        isNull);
    c.details.openCompleter!.complete();
    await tester.pump();
    await tester.pump();
    expect(
        tester.widget<IconButton>(find.byType(IconButton).first).onPressed,
        isNotNull);

    // Open failures show a snackbar and re-enable the button.
    c.details.openError = Exception('download');
    await tester.tap(openButtons.last);
    await tester.pump();
    expect(find.text('seller_journey_proof_load_failed'), findsOneWidget);
    expect(
        tester.widget<IconButton>(find.byType(IconButton).last).onPressed,
        isNotNull);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('support action navigates with order id and entitlement',
      (tester) async {
    await _pump(
        tester,
        _order('processing',
            assignment: _assignment(entitlement: 85, allowed: ['delivered'])));
    final support = _buttonWithText('shipping_due_support_action', OutlinedButton);
    await tester.ensureVisible(support);
    await tester.tap(support);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(SellerShippingSupportScreen), findsOneWidget);
    final screen = tester
        .widget<SellerShippingSupportScreen>(find.byType(SellerShippingSupportScreen));
    expect(screen.orderId, 12);
    expect(screen.shippingEntitlement, 85.0);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
