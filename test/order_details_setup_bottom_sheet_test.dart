import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/controllers/delivery_man_controller.dart';
import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/order/widgets/delivery_man_assign_widget.dart';
import 'package:sixvalley_vendor_app/features/order_details/controllers/order_details_controller.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_setup_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/order_setup_bottom_sheet.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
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
  bool shouldReload(covariant _KeyLabelsDelegate oldDelegate) => false;
}

class _FakeTheme extends Fake
    with ChangeNotifier
    implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;

  @override
  Locale get locale => const Locale('en');
}

class _FakeOrderController extends Fake
    with ChangeNotifier
    implements OrderController {}

class _FakeOrderDetailsController extends Fake
    with ChangeNotifier
    implements OrderDetailsController {
  @override
  OrderSetupModel orderSetupModel = OrderSetupModel();

  @override
  List<String> orderStatusList = [
    'pending',
    'processing',
    'out_for_delivery',
    'delivered',
  ];

  @override
  bool isLoading = false;

  int initializeCalls = 0;
  Order? initializedOrder;
  final List<OrderSetupModel> setUpCalls = [];
  final List<int> paymentIndexes = [];
  Completer<void>? setUpCompleter;

  @override
  void initializeOrderSetupModel({required Order? order}) {
    initializeCalls++;
    initializedOrder = order;
    orderSetupModel = OrderSetupModel(
      orderId: order?.id,
      paymentStatus: order?.paymentStatus,
      orderStatus: order?.orderStatus,
    );
  }

  @override
  void setPaymentMethodIndex(int index) {
    paymentIndexes.add(index);
    notifyListeners();
  }

  @override
  Future<void> setUpOrder({required OrderSetupModel orderSetupModel}) async {
    setUpCalls.add(orderSetupModel);
    isLoading = true;
    notifyListeners();
    if (setUpCompleter != null) {
      await setUpCompleter!.future;
    }
    isLoading = false;
    notifyListeners();
  }
}

class _FakeDeliveryManController extends Fake
    with ChangeNotifier
    implements DeliveryManController {
  @override
  int selectedDeliveryTypeIndex = 0;

  @override
  int? deliveryManIndex = 0;

  @override
  List<int?> deliveryManIds = [0];

  final List<Order?> getDeliveryManListOrders = [];
  @override
  final TextEditingController deliveryManChargeTextEditingController =
      TextEditingController();
  @override
  final TextEditingController expectedDeliveryDateTextEditingController =
      TextEditingController();
  @override
  final TextEditingController thirdPartyShippingNameTextEditingController =
      TextEditingController();
  @override
  final TextEditingController
      thirdPartyShippingTrackingIdTextEditingController =
      TextEditingController();

  @override
  List<String> get deliveryTypeList => const [
        'select_delivery_type',
        'by_self_delivery_man',
        'by_third_party_delivery_service',
      ];

  @override
  void setDeliveryTypeIndex(int index, bool notify) {
    selectedDeliveryTypeIndex = index;
    if (notify) notifyListeners();
  }

  @override
  void setDeliverymanIndex(int? index, bool notify) {
    deliveryManIndex = index;
    if (notify) notifyListeners();
  }

  @override
  Future<void> getDeliveryManList(Order? orderModel) async {
    getDeliveryManListOrders.add(orderModel);
  }

  void disposeControllers() {
    deliveryManChargeTextEditingController.dispose();
    expectedDeliveryDateTextEditingController.dispose();
    thirdPartyShippingNameTextEditingController.dispose();
    thirdPartyShippingTrackingIdTextEditingController.dispose();
  }
}

class _SetupHarness {
  _SetupHarness(this.details, this.deliveryMan);

  final _FakeOrderDetailsController details;
  final _FakeDeliveryManController deliveryMan;
}

Order _order({
  int id = 12,
  String orderStatus = 'processing',
  String paymentStatus = 'unpaid',
  String shippingResponsibility = 'inhouse_shipping',
  String? deliveryType,
  String? orderType,
  Map<String, dynamic>? shippingAssignment,
  int? deliveryManId,
  String? deliveryManCharge,
  String? expectedDeliveryDate,
  String? deliveryServiceName,
  String? thirdPartyTrackingId,
}) {
  return Order.fromJson({
    'id': id,
    'order_status': orderStatus,
    'payment_status': paymentStatus,
    'shipping_responsibility': shippingResponsibility,
    if (deliveryType != null) 'delivery_type': deliveryType,
    if (orderType != null) 'order_type': orderType,
    if (shippingAssignment != null) 'shipping_assignment': shippingAssignment,
    if (deliveryManId != null) 'delivery_man_id': deliveryManId,
    if (deliveryManCharge != null) 'deliveryman_charge': deliveryManCharge,
    if (expectedDeliveryDate != null)
      'expected_delivery_date': expectedDeliveryDate,
    if (deliveryServiceName != null)
      'delivery_service_name': deliveryServiceName,
    if (thirdPartyTrackingId != null)
      'third_party_delivery_tracking_id': thirdPartyTrackingId,
  });
}

final List<String> _toastMessages = <String>[];

const MethodChannel _toastChannel = MethodChannel('PonnamKarthik/fluttertoast');

Future<_SetupHarness> _pumpSheet(
  WidgetTester tester, {
  Order? order,
  bool onlyDigital = false,
  bool pushed = false,
  double keyboardInset = 0,
  void Function(_FakeOrderDetailsController details)? setupDetails,
  void Function(_FakeDeliveryManController deliveryMan)? setupDeliveryMan,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final _FakeOrderDetailsController details = _FakeOrderDetailsController();
  final _FakeDeliveryManController deliveryMan = _FakeDeliveryManController();
  setupDetails?.call(details);
  setupDeliveryMan?.call(deliveryMan);
  final _FakeOrderController orderController = _FakeOrderController();
  final _FakeTheme theme = _FakeTheme();
  final _FakeLocalization localization = _FakeLocalization();
  addTearDown(details.dispose);
  addTearDown(() {
    deliveryMan.disposeControllers();
    deliveryMan.dispose();
  });
  addTearDown(orderController.dispose);
  addTearDown(theme.dispose);
  addTearDown(localization.dispose);

  Widget buildSheet(BuildContext sheetContext) {
    final Widget sheet = OrderSetupBottomSheet(
      orderModel: order,
      onlyDigital: onlyDigital,
      bottomContext: sheetContext,
    );
    if (keyboardInset == 0) return sheet;
    return MediaQuery(
      data: MediaQuery.of(sheetContext).copyWith(
        viewInsets: EdgeInsets.only(bottom: keyboardInset),
      ),
      child: sheet,
    );
  }

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<OrderDetailsController>.value(value: details),
      ChangeNotifierProvider<DeliveryManController>.value(value: deliveryMan),
      ChangeNotifierProvider<OrderController>.value(value: orderController),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<LocalizationController>.value(
          value: localization),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: pushed
            ? const Text('root')
            : Builder(builder: (context) => buildSheet(context)),
      ),
    ),
  ));
  if (pushed) {
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        body: Builder(builder: (sheetContext) => buildSheet(sheetContext)),
      ),
    ));
  }
  await tester.pumpAndSettle();
  return _SetupHarness(details, deliveryMan);
}

DropdownButtonFormField<String> _formAt(WidgetTester tester, int index) {
  return tester.widget<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>).at(index));
}

DropdownButton<String> _buttonAt(WidgetTester tester, int index) {
  final Finder formFinder =
      find.byType(DropdownButtonFormField<String>).at(index);
  return tester.widget<DropdownButton<String>>(find.descendant(
      of: formFinder, matching: find.byType(DropdownButton<String>)));
}

Future<void> _tapUpdate(WidgetTester tester) async {
  await tester.tap(find.byType(CustomButtonWidget));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUp(() {
    _toastMessages.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_toastChannel, (call) async {
      if (call.method == 'showToast') {
        final Map<String, dynamic> args =
            Map<String, dynamic>.from(call.arguments as Map);
        _toastMessages.add(args['msg'] as String);
      }
      return true;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_toastChannel, null);
  });

  testWidgets(
      'inhouse order initializes controllers, clears delivery fields, and renders info and payment controls',
      (tester) async {
    final Order order = _order(
      orderStatus: 'out_for_delivery',
      deliveryType: 'by_self_delivery_man',
    );
    final _SetupHarness harness = await _pumpSheet(
      tester,
      order: order,
      setupDeliveryMan: (deliveryMan) {
        deliveryMan.deliveryManChargeTextEditingController.text = 'old';
        deliveryMan.expectedDeliveryDateTextEditingController.text = 'old';
        deliveryMan.thirdPartyShippingNameTextEditingController.text = 'old';
        deliveryMan.thirdPartyShippingTrackingIdTextEditingController.text =
            'old';
      },
    );

    expect(tester.takeException(), isNull);
    expect(harness.details.initializeCalls, 1);
    expect(identical(harness.details.initializedOrder, order), isTrue);
    expect(harness.details.orderSetupModel.orderId, 12);
    expect(harness.details.orderSetupModel.orderStatus, 'out_for_delivery');
    expect(harness.details.orderSetupModel.paymentStatus, 'unpaid');
    expect(harness.deliveryMan.selectedDeliveryTypeIndex, 1);
    expect(harness.deliveryMan.getDeliveryManListOrders, [order]);
    expect(harness.deliveryMan.deliveryManChargeTextEditingController.text, '');
    expect(harness.deliveryMan.expectedDeliveryDateTextEditingController.text,
        '');
    expect(harness.deliveryMan.thirdPartyShippingNameTextEditingController.text,
        '');
    expect(
        harness.deliveryMan
            .thirdPartyShippingTrackingIdTextEditingController.text,
        '');

    expect(find.text('order_setup'), findsOneWidget);
    expect(find.text('out_for_delivery'), findsOneWidget);
    expect(find.text('order_status'), findsNothing);
    expect(find.text('payment_status'), findsOneWidget);
    expect(
        find.text('this_order_was_placed_with_the_inhouse_shipping'),
        findsOneWidget);
    expect(find.byType(DeliveryManAssignWidget), findsNothing);
    expect(find.text('update'), findsOneWidget);
    expect(find.text('unpaid'), findsOneWidget);

    final DropdownButtonFormField<String> payment =
        _formAt(tester, 0);
    expect(payment.onChanged, isNotNull);
    payment.onChanged!('paid');
    await tester.pump();
    expect(harness.details.orderSetupModel.paymentStatus, 'paid');
    expect(harness.details.paymentIndexes, [0]);
    payment.onChanged!('unpaid');
    await tester.pump();
    expect(harness.details.orderSetupModel.paymentStatus, 'unpaid');
    expect(harness.details.paymentIndexes, [0, 1]);
    expect(_toastMessages, isEmpty);
  });

  testWidgets('paid order disables payment status dropdown', (tester) async {
    await _pumpSheet(
      tester,
      order: _order(orderStatus: 'out_for_delivery', paymentStatus: 'paid'),
    );
    expect(find.text('paid'), findsOneWidget);
    expect(find.text('update'), findsOneWidget);
    expect(_formAt(tester, 0).onChanged, isNull);
    expect(_buttonAt(tester, 0).onChanged, isNull);
  });

  testWidgets(
      'inhouse shipping before out-for-delivery shows status dropdown and inhouse info',
      (tester) async {
    final _SetupHarness harness = await _pumpSheet(
      tester,
      order: _order(orderStatus: 'pending'),
    );
    expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(2));
    expect(find.text('order_status'), findsOneWidget);
    expect(
        find.text('this_order_was_placed_with_the_inhouse_shipping'),
        findsOneWidget);
    expect(find.text('pending'), findsOneWidget);
    expect(_buttonAt(tester, 0).value, 'pending');
    expect(
      _buttonAt(tester, 0)
          .items!
          .map((DropdownMenuItem<String> item) => item.value)
          .toList(),
      ['pending', 'processing', 'out_for_delivery', 'delivered'],
    );
    expect(_buttonAt(tester, 1).value, 'unpaid');

    final DropdownButtonFormField<String> status = _formAt(tester, 0);
    expect(status.onChanged, isNotNull);
    status.onChanged!('out_for_delivery');
    await tester.pump();
    expect(harness.details.orderSetupModel.orderStatus, 'out_for_delivery');
    expect(_formAt(tester, 1).onChanged, isNotNull);
  });

  testWidgets(
      'seller-wise delivery filters delivered status and renders delivery setup',
      (tester) async {
    final _SetupHarness harness = await _pumpSheet(
      tester,
      order: _order(
        shippingResponsibility: 'sellerwise_shipping',
        orderStatus: 'processing',
        orderType: 'digital',
        deliveryType: 'third_party_delivery',
        shippingAssignment: {'status': 'assigned'},
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(DeliveryManAssignWidget), findsOneWidget);
    expect(find.text('delivery_type'), findsOneWidget);
    expect(find.text('third_party_delivery_service'), findsOneWidget);
    expect(find.text('third_party_delivery_tracking_id'), findsOneWidget);
    expect(
        find.text('this_order_was_placed_with_the_inhouse_shipping'),
        findsNothing);
    expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(2));
    expect(find.text('order_status'), findsOneWidget);
    expect(_buttonAt(tester, 0).value, 'processing');
    expect(
      _buttonAt(tester, 0)
          .items!
          .map((DropdownMenuItem<String> item) => item.value)
          .toList(),
      ['pending', 'processing', 'out_for_delivery'],
    );
    final DropdownButtonFormField<String> status = _formAt(tester, 0);
    expect(status.onChanged, isNotNull);
    status.onChanged!('out_for_delivery');
    await tester.pump();
    expect(harness.details.orderSetupModel.orderStatus, 'out_for_delivery');
  });

  testWidgets('delivered order locks status dropdown while payment is editable',
      (tester) async {
    await _pumpSheet(
      tester,
      order: _order(
        shippingResponsibility: 'sellerwise_shipping',
        orderStatus: 'delivered',
        orderType: 'digital',
        deliveryType: 'third_party_delivery',
        shippingAssignment: {'status': 'assigned'},
      ),
    );
    expect(find.byType(DeliveryManAssignWidget), findsOneWidget);
    expect(_buttonAt(tester, 0).value, 'delivered');
    expect(
      _buttonAt(tester, 0)
          .items!
          .map((DropdownMenuItem<String> item) => item.value)
          .toList(),
      ['pending', 'processing', 'out_for_delivery', 'delivered'],
    );
    expect(_formAt(tester, 0).onChanged, isNull);
    expect(_formAt(tester, 1).onChanged, isNotNull);
    expect(find.text('delivered'), findsOneWidget);
  });

  testWidgets('delivery setup hidden for digital-only and POS orders',
      (tester) async {
    await _pumpSheet(
      tester,
      order: _order(
        shippingResponsibility: 'sellerwise_shipping',
        orderType: 'digital',
      ),
      onlyDigital: true,
    );
    expect(find.byType(DeliveryManAssignWidget), findsNothing);
    expect(find.text('order_status'), findsOneWidget);

    await _pumpSheet(
      tester,
      order: _order(
        shippingResponsibility: 'sellerwise_shipping',
        orderType: 'POS',
      ),
    );
    expect(find.byType(DeliveryManAssignWidget), findsNothing);
    expect(find.text('delivery_type'), findsNothing);
    expect(find.text('order_status'), findsOneWidget);
  });

  testWidgets('keyboard inset adds bottom padding to the scroll content',
      (tester) async {
    await _pumpSheet(tester, order: _order(), keyboardInset: 96);
    final Iterable<Padding> paddings = tester
        .widgetList<Padding>(find.byType(Padding))
        .where((Padding padding) =>
            padding.padding == const EdgeInsets.only(bottom: 96));
    expect(paddings.length, 1);
  });

  testWidgets('close button pops the bottom sheet', (tester) async {
    await _pumpSheet(tester, order: _order(), pushed: true);
    expect(find.byType(OrderSetupBottomSheet), findsOneWidget);
    await tester.tap(find.byIcon(Icons.cancel_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(OrderSetupBottomSheet), findsNothing);
    expect(find.text('root'), findsOneWidget);
  });

  testWidgets('no changes shows the no-change toast and does not submit',
      (tester) async {
    final _SetupHarness harness = await _pumpSheet(tester, order: _order());
    await _tapUpdate(tester);
    expect(harness.details.setUpCalls, isEmpty);
    expect(_toastMessages, ['there_is_no_change_to_update']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('self delivery without a chosen delivery man shows a toast',
      (tester) async {
    final _SetupHarness harness = await _pumpSheet(tester, order: _order());
    harness.deliveryMan.selectedDeliveryTypeIndex = 1;
    harness.deliveryMan.deliveryManIndex = 0;
    await _tapUpdate(tester);
    expect(harness.details.setUpCalls, isEmpty);
    expect(_toastMessages, ['please_select_delivery_man']);
  });

  testWidgets('self delivery without a charge shows a toast', (tester) async {
    final _SetupHarness harness = await _pumpSheet(
      tester,
      order: _order(deliveryManId: 5),
    );
    harness.deliveryMan.selectedDeliveryTypeIndex = 1;
    harness.deliveryMan.deliveryManIndex = 1;
    harness.deliveryMan.deliveryManIds = [0, 5, 6];
    await _tapUpdate(tester);
    expect(harness.details.setUpCalls, isEmpty);
    expect(_toastMessages, ['please_enter_delivery_incentive']);
  });

  testWidgets('third party delivery without a service name shows a toast',
      (tester) async {
    final _SetupHarness harness = await _pumpSheet(tester, order: _order());
    harness.deliveryMan.selectedDeliveryTypeIndex = 2;
    harness.deliveryMan.deliveryManIndex = 0;
    await _tapUpdate(tester);
    expect(harness.details.setUpCalls, isEmpty);
    expect(_toastMessages, ['please_enter_delivery_service_name']);
  });

  testWidgets('third party delivery without a tracking id shows a toast',
      (tester) async {
    final _SetupHarness harness = await _pumpSheet(
      tester,
      order: _order(deliveryServiceName: 'DHL'),
    );
    harness.deliveryMan.selectedDeliveryTypeIndex = 2;
    harness.deliveryMan.deliveryManIndex = 0;
    harness.deliveryMan.thirdPartyShippingNameTextEditingController.text =
        'DHL';
    await _tapUpdate(tester);
    expect(harness.details.setUpCalls, isEmpty);
    expect(_toastMessages, ['please_enter_tracking_id']);
  });

  testWidgets(
      'matching delivery fields skip submit and show the no-change toast',
      (tester) async {
    final _SetupHarness harness = await _pumpSheet(
      tester,
      order: _order(
        deliveryManId: 6,
        deliveryManCharge: '25.0',
        expectedDeliveryDate: '2026-12-20',
        deliveryServiceName: 'DHL',
        thirdPartyTrackingId: 'TRK',
      ),
    );
    harness.deliveryMan.selectedDeliveryTypeIndex = 2;
    harness.deliveryMan.deliveryManIndex = 2;
    harness.deliveryMan.deliveryManIds = [0, 5, 6];
    harness.deliveryMan.deliveryManChargeTextEditingController.text = '25.0';
    harness.deliveryMan.thirdPartyShippingNameTextEditingController.text =
        'DHL';
    harness.deliveryMan.thirdPartyShippingTrackingIdTextEditingController.text =
        'TRK';
    harness.deliveryMan.expectedDeliveryDateTextEditingController.text =
        '2026-12-20';
    await _tapUpdate(tester);
    expect(harness.details.setUpCalls, isEmpty);
    expect(_toastMessages, ['there_is_no_change_to_update']);
  });

  testWidgets(
      'update submits populated delivery fields, shows loader and pops on completion',
      (tester) async {
    final _SetupHarness harness = await _pumpSheet(
      tester,
      order: _order(),
      pushed: true,
    );
    harness.deliveryMan.selectedDeliveryTypeIndex = 2;
    harness.deliveryMan.deliveryManIndex = 2;
    harness.deliveryMan.deliveryManIds = [0, 5, 6];
    harness.deliveryMan.deliveryManChargeTextEditingController.text = '25';
    harness.deliveryMan.thirdPartyShippingNameTextEditingController.text =
        'DHL';
    harness.deliveryMan.thirdPartyShippingTrackingIdTextEditingController.text =
        'TRK';
    harness.deliveryMan.expectedDeliveryDateTextEditingController.text =
        '2026-12-20';
    harness.details.setUpCompleter = Completer<void>();

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();

    expect(find.text('loading'), findsOneWidget);
    expect(find.text('update'), findsNothing);
    expect(harness.details.setUpCalls.length, 1);
    final OrderSetupModel model = harness.details.setUpCalls.single;
    expect(identical(model, harness.details.orderSetupModel), isTrue);
    expect(model.orderId, 12);
    expect(model.paymentStatus, 'unpaid');
    expect(model.orderStatus, 'processing');
    expect(model.deliveryManId, 6);
    expect(model.deliveryManCharge, '25');
    expect(model.thirdPartyDeliveryServiceName, 'DHL');
    expect(model.thirdPartyDeliveryServiceTrackingId, 'TRK');
    expect(model.expectedDeliveryDate, '2026-12-20');
    expect(model.deliveryType, 'third_party_delivery');

    harness.details.setUpCompleter!.complete();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('root'), findsOneWidget);
    expect(find.byType(OrderSetupBottomSheet), findsNothing);
    expect(find.text('loading'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('self delivery submits delivery man id and delivery type',
      (tester) async {
    final _SetupHarness harness = await _pumpSheet(
      tester,
      order: _order(),
      pushed: true,
    );
    harness.deliveryMan.selectedDeliveryTypeIndex = 1;
    harness.deliveryMan.deliveryManIndex = 1;
    harness.deliveryMan.deliveryManIds = [0, 5, 6];
    harness.deliveryMan.deliveryManChargeTextEditingController.text = '10';

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(harness.details.setUpCalls.length, 1);
    final OrderSetupModel model = harness.details.setUpCalls.single;
    expect(model.deliveryManId, 5);
    expect(model.deliveryManCharge, '10');
    expect(model.deliveryType, 'by_self_delivery_man');
    expect(find.text('root'), findsOneWidget);
    expect(find.byType(OrderSetupBottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('payment change alone submits the updated payment status',
      (tester) async {
    final _SetupHarness harness = await _pumpSheet(
      tester,
      order: _order(orderStatus: 'out_for_delivery'),
      pushed: true,
    );
    _formAt(tester, 0).onChanged!('paid');
    await tester.pump();
    expect(harness.details.orderSetupModel.paymentStatus, 'paid');

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(harness.details.setUpCalls.length, 1);
    final OrderSetupModel model = harness.details.setUpCalls.single;
    expect(model.orderId, 12);
    expect(model.paymentStatus, 'paid');
    expect(model.orderStatus, 'out_for_delivery');
    expect(_toastMessages, isEmpty);
    expect(harness.details.paymentIndexes, [0]);
  });
}
