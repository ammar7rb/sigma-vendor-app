import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:sixvalley_vendor_app/features/order/domain/services/order_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order_details/controllers/order_details_controller.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_list_filter_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/customer_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

ApiResponse _ok(dynamic data, [int status = 200]) => ApiResponse.withSuccess(
    Response(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: status,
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
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _CartServiceFake implements CartServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OrderDetailsServiceFake implements OrderDetailsServiceInterface {
  final List<String> requested = [];
  @override
  Future<dynamic> getOrderDetails(String orderID) async {
    requested.add(orderID);
    return _ok([]);
  }

  @override
  Future<dynamic> getOrderStatusList(String type) async => _ok([]);

  @override
  Future<dynamic> getShippingProofs(String orderID) async =>
      _ok({'proofs': []});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OrderServiceFake implements OrderServiceInterface {
  final List<Completer<ApiResponse>> pending = [];
  final List<Map<String, Object?>> listCalls = [];
  final List<Map<String, String?>> addressCalls = [];
  bool holdList = false;
  ApiResponse? listResponse;
  bool failAddress = false;
  ApiResponse? addressResponse;
  int? lastOffset;
  String? lastStatus;
  OrderListFilterModel? lastFilter;

  @override
  Future<dynamic> getOrderList(
      int offset, String status, OrderListFilterModel? filter) {
    lastOffset = offset;
    lastStatus = status;
    lastFilter = filter;
    listCalls.add({'offset': offset, 'status': status, 'filter': filter});
    if (holdList) {
      final completer = Completer<ApiResponse>();
      pending.add(completer);
      return completer.future;
    }
    return Future.value(listResponse ??
        _ok({'orders': [], 'offset': offset, 'total_size': 0}));
  }

  @override
  Future<dynamic> orderAddressEdit({
    String? orderID,
    String? addressType,
    String? contactPersonName,
    String? phone,
    String? city,
    String? zip,
    String? address,
    String? email,
    String? latitude,
    String? longitude,
  }) {
    addressCalls.add({
      'orderID': orderID,
      'addressType': addressType,
      'contactPersonName': contactPersonName,
      'phone': phone,
      'city': city,
      'zip': zip,
      'address': address,
      'email': email,
      'latitude': latitude,
      'longitude': longitude,
    });
    if (failAddress) throw StateError('offline');
    return Future.value(addressResponse ?? _ok({'status': 200}));
  }
}

class _HostControllers {
  _HostControllers()
      : service = _OrderServiceFake(),
        cartService = _CartServiceFake(),
        detailsService = _OrderDetailsServiceFake() {
    order = OrderController(orderServiceInterface: service);
    customer = CustomerController(cartServiceInterface: cartService);
    cart = CartController(cartServiceInterface: cartService);
    details = OrderDetailsController(
        orderDetailsServiceInterface: detailsService);
    theme = ThemeController(sharedPreferences: null);
  }
  final _OrderServiceFake service;
  final _CartServiceFake cartService;
  final _OrderDetailsServiceFake detailsService;
  late final OrderController order;
  late final CustomerController customer;
  late final CartController cart;
  late final OrderDetailsController details;
  late final ThemeController theme;

  Future<BuildContext> pump(WidgetTester tester) async {
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<OrderController>.value(value: order),
        ChangeNotifierProvider<CustomerController>.value(value: customer),
        ChangeNotifierProvider<CartController>.value(value: cart),
        ChangeNotifierProvider<OrderDetailsController>.value(value: details),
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
    return navigatorKey.currentContext!;
  }

  void dispose() {
    order.dispose();
    customer.dispose();
    cart.dispose();
    details.dispose();
    theme.dispose();
  }
}

void main() {
  testWidgets(
      'setIndex maps every tab index to its status and resets filters/customer',
      (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    h.service.holdList = true;
    final context = await h.pump(tester);
    expect(h.customer.customerId, 0);

    const mapping = <int, String>{
      0: 'all',
      1: 'pending',
      2: 'processing',
      3: 'delivered',
      4: 'returned',
      5: 'failed',
      6: 'canceled',
      7: 'confirmed',
      8: 'out_for_delivery',
      10: 'active',
      11: 'disputed',
      12: 'pending_vendor',
    };
    for (final entry in mapping.entries) {
      h.customer.resetCustomerId(isUpdate: false, customerId: 7);
      h.cart.searchCustomerController.text = 'Old search';
      h.order.filterModel = OrderListFilterModel(
        filterDateType: 'custom',
        startDate: '2026-01-01',
        endDate: '2026-01-02',
        orderStatus: ['pending'],
        selectedCustomerId: '7',
      );
      var notifications = 0;
      void listener() => notifications++;
      h.order.addListener(listener);

      h.order.setIndex(context, entry.key);
      await tester.pump();

      expect(h.order.orderTypeIndex, entry.key, reason: 'index ${entry.key}');
      expect(h.order.orderType, entry.value, reason: 'type ${entry.key}');
      expect(h.order.orderType, isNot('status'));
      expect(h.service.lastOffset, 1);
      expect(h.service.lastStatus, entry.value);
      expect(h.service.lastFilter, isNull);
      expect(h.order.filterModel.filterDateType, 'all_time');
      expect(h.order.filterModel.startDate, isNull);
      expect(h.order.filterModel.endDate, isNull);
      expect(h.order.filterModel.orderStatus, isEmpty);
      expect(h.customer.customerId, -1);
      expect(h.cart.searchCustomerController.text, isEmpty);
      expect(notifications, 1);
      h.order.removeListener(listener);
    }

    // Unknown index 9 only changes the index and keeps the previous type.
    h.service.listCalls.clear();
    h.order.setIndex(context, 1);
    await tester.pump();
    h.service.listCalls.clear();
    h.order.setIndex(context, 9);
    await tester.pump();
    expect(h.order.orderTypeIndex, 9);
    expect(h.order.orderType, 'pending');
    expect(h.service.listCalls, isEmpty);
  });

  testWidgets('setIndex honours notify flag', (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    h.service.holdList = true;
    final context = await h.pump(tester);
    var notifications = 0;
    h.order.addListener(() => notifications++);

    h.order.setIndex(context, 0, notify: false);
    expect(h.order.orderTypeIndex, 0);
    expect(h.order.orderType, 'all');
    expect(notifications, 0);
    expect(h.service.pending.length, 1);

    h.order.setIndex(context, 2, notify: true);
    expect(notifications, 1);
    expect(h.order.orderType, 'processing');
    expect(h.service.pending.length, 2);
  });

  testWidgets('resetFilters clears state, customer and cart and reloads orders',
      (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    await h.pump(tester);
    h.customer.resetCustomerId(isUpdate: false, customerId: 9);
    h.cart.searchCustomerController.text = 'Search';
    h.order.filterModel = OrderListFilterModel(
        filterDateType: 'custom', startDate: '2026-01-01', endDate: '2026-02-01');
    var orderNotifications = 0;
    var customerNotifications = 0;
    h.order.addListener(() => orderNotifications++);
    h.customer.addListener(() => customerNotifications++);

    h.order.resetFilters();

    expect(h.order.filterModel.filterDateType, 'all_time');
    expect(h.order.filterModel.startDate, isNull);
    expect(h.order.filterModel.endDate, isNull);
    expect(h.order.startDateFilter, isNull);
    expect(h.order.endDateFilter, isNull);
    expect(h.customer.customerId, -1);
    expect(customerNotifications, 1);
    expect(h.cart.searchCustomerController.text, isEmpty);
    expect(orderNotifications, 1);
    expect(h.service.lastOffset, 1);
    expect(h.service.lastStatus, '');
    expect(h.service.lastFilter, isNull);
    await tester.pump();
    final settledNotifications = orderNotifications;

    // refreshOrderList: false skips the request, notify: false skips notify.
    h.service.listCalls.clear();
    h.order.resetFilters(refreshOrderList: false, notify: false);
    expect(h.service.listCalls, isEmpty);
    expect(orderNotifications, settledNotifications);
  });

  testWidgets('getOrderList appends pages, deduplicates ids and reports filter',
      (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    await h.pump(tester);

    h.service.listResponse = _ok({
      'orders': [
        {'id': 1, 'payment_status': 'unpaid'}
      ],
      'offset': 1,
      'total_size': 3,
    });
    await h.order.getOrderList(
        null, 1, 'all', OrderListFilterModel(filterDateType: null));
    expect(h.order.orderModel!.orders!.single.id, 1);
    expect(h.order.paymentStatus, 'unpaid');
    expect(h.order.isFilterActive, isFalse);
    expect(h.order.isLoading, isFalse);

    h.service.listResponse = _ok({
      'orders': [
        {'id': 1, 'payment_status': 'unpaid'},
        {'id': null, 'payment_status': 'paid'},
        {'id': 2, 'payment_status': 'paid'},
      ],
      'offset': 2,
      'total_size': 3,
    });
    await h.order.getOrderList(null, 2, 'all', OrderListFilterModel());
    expect(h.order.orderModel!.orders!.map((o) => o.id), [1, null, 2]);
    expect(h.order.orderModel!.offset, 2);
    expect(h.order.orderModel!.totalSize, 3);
    expect(h.order.paymentStatus, 'paid');
    expect(h.order.isFilterActive, isTrue);
  });

  testWidgets('getOrderList ignores mismatched pages, null orders and errors',
      (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    await h.pump(tester);

    // offset > 1 without a current model does nothing.
    h.service.listResponse = _ok({
      'orders': [
        {'id': 5, 'payment_status': 'paid'}
      ],
      'offset': 2,
      'total_size': 5,
    });
    await h.order.getOrderList(null, 2, 'all', null);
    expect(h.order.orderModel, isNull);
    expect(h.order.paymentStatus, isNull);

    // offset == 1 replaces the page.
    h.service.listResponse = _ok({
      'orders': [
        {'id': 1, 'payment_status': 'unpaid'}
      ],
      'offset': 1,
      'total_size': 5,
    });
    await h.order.getOrderList(null, 1, 'all', null);
    expect(h.order.orderModel!.orders!.map((o) => o.id), [1]);

    // Non-consecutive offset is ignored entirely.
    h.service.listResponse = _ok({
      'orders': [
        {'id': 9, 'payment_status': 'paid'}
      ],
      'offset': 3,
      'total_size': 5,
    });
    await h.order.getOrderList(null, 3, 'all', null);
    expect(h.order.orderModel!.orders!.map((o) => o.id), [1]);
    expect(h.order.orderModel!.offset, 1);

    // Page without orders keeps the current list.
    h.service.listResponse = _ok({'orders': null, 'offset': 2, 'total_size': 5});
    await h.order.getOrderList(null, 2, 'all', null);
    expect(h.order.orderModel!.orders!.map((o) => o.id), [1]);
    expect(h.order.orderModel!.offset, 1);

    // Server error releases loading and notifies.
    var notifications = 0;
    h.order.addListener(() => notifications++);
    h.service.listResponse = _ok(null, 500);
    await h.order.getOrderList(null, 1, 'all', null, reload: false);
    expect(h.order.isLoading, isFalse);
    expect(h.order.orderModel!.orders!.map((o) => o.id), [1]);
    expect(notifications, 1);
  });

  testWidgets('getOrderList appends to a page whose orders list was null',
      (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    await h.pump(tester);
    h.service.listResponse = _ok({'orders': null, 'offset': 1, 'total_size': 2});
    await h.order.getOrderList(null, 1, 'all', null);
    expect(h.order.orderModel!.orders, isNull);

    h.service.listResponse = _ok({
      'orders': [
        {'id': 4, 'payment_status': 'paid'}
      ],
      'offset': 2,
      'total_size': 2,
    });
    await h.order.getOrderList(null, 2, 'all', null);
    expect(h.order.orderModel!.orders!.single.id, 4);
    expect(h.order.orderModel!.offset, 2);
  });

  testWidgets('selectDate stores chosen date and clears it on cancel',
      (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    final context = await h.pump(tester);
    var notifications = 0;
    h.order.addListener(() => notifications++);

    final first = h.order.selectDate(context, dateTime: DateTime(2026, 5, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await first;
    expect(h.order.startDate, DateTime(2026, 5, 10));
    expect(notifications, 1);

    final second = h.order.selectDate(context, dateTime: DateTime(2026, 5, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await second;
    expect(h.order.startDate, isNull);
    expect(notifications, 2);
  });

  testWidgets('selectFilterDate sets start/end and clears an earlier end date',
      (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    final context = await h.pump(tester);
    var notifications = 0;
    h.order.addListener(() => notifications++);

    final now = DateTime.now();
    h.order.selectFilterDate('end', context);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(h.order.endDateFilter, DateTime(now.year, now.month, now.day));
    expect(h.order.filterModel.endDate,
        DateTime(now.year, now.month, now.day).toString());
    expect(h.order.startDateFilter, isNull);
    expect(notifications, 1);

    // Selecting a later start date clears the earlier end date.
    h.order.selectFilterDate('start', context);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final later = DateTime(now.year, now.month + 1, 15);
    expect(h.order.startDateFilter, later);
    expect(h.order.filterModel.startDate, later.toString());
    expect(h.order.endDateFilter, isNull);
    expect(h.order.filterModel.endDate, isNull);
    expect(notifications, 2);

    // Cancelling leaves existing dates untouched.
    h.order.selectFilterDate('start', context);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(h.order.startDateFilter, later);
    expect(h.order.filterModel.startDate, later.toString());
    expect(notifications, 2);

    // An end date not earlier than the start date is preserved when the
    // start date is re-selected.
    h.order.selectFilterDate('end', context);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(h.order.endDateFilter, later);
    expect(h.order.filterModel.endDate, later.toString());
    expect(notifications, 3);
    h.order.selectFilterDate('start', context);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(h.order.startDateFilter, later);
    expect(h.order.endDateFilter, later);
    expect(h.order.filterModel.endDate, later.toString());
    expect(notifications, 4);
  });

  testWidgets(
      'editShippingAndBillingAddress failure resets loading and flags',
      (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    await h.pump(tester);
    h.service.addressResponse = _ok(null, 500);
    var notifications = 0;
    h.order.addListener(() => notifications++);

    final response = await h.order.editShippingAndBillingAddress(
      orderID: '42',
      addressType: 'shipping',
      contactPersonName: 'Buyer',
      phone: '+201000000000',
      city: 'Cairo',
      zip: '12345',
      address: 'Street',
      email: 'a@b.com',
      latitude: '30.1',
      longitude: '31.2',
    );
    expect(response.response?.statusCode, 500);
    expect(h.service.addressCalls.single, {
      'orderID': '42',
      'addressType': 'shipping',
      'contactPersonName': 'Buyer',
      'phone': '+201000000000',
      'city': 'Cairo',
      'zip': '12345',
      'address': 'Street',
      'email': 'a@b.com',
      'latitude': '30.1',
      'longitude': '31.2',
    });
    expect(h.order.assigning, isFalse);
    expect(h.order.isAddressLoading, isFalse);
    expect(notifications, 2); // start loading + finish
  });

  testWidgets('address transport failure releases both loading flags', (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    await h.pump(tester);
    h.service.failAddress = true;
    final result = await h.order.editShippingAndBillingAddress(orderID: '77');
    expect(result.response, isNull);
    expect(h.order.assigning, isFalse);
    expect(h.order.isAddressLoading, isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets(
      'editShippingAndBillingAddress success pops, notifies and refreshes details',
      (tester) async {
    final h = _HostControllers();
    addTearDown(h.dispose);
    await h.pump(tester);
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('edit-address-route'))));
    await tester.pumpAndSettle();
    expect(find.text('edit-address-route'), findsOneWidget);

    h.service.addressResponse = _ok({'status': 200});
    final response = await h.order.editShippingAndBillingAddress(
      orderID: '77',
      addressType: 'billing',
      contactPersonName: 'Seller',
      phone: '+201111111111',
      city: 'Giza',
      zip: '54321',
      address: 'Second street',
      email: 's@b.com',
      latitude: '29.9',
      longitude: '31.1',
    );
    await tester.pumpAndSettle();

    expect(response.response?.statusCode, 200);
    expect(h.order.assigning, isFalse);
    expect(h.order.isAddressLoading, isFalse);
    expect(find.text('edit-address-route'), findsNothing);
    expect(h.detailsService.requested, ['77']);
    expect(find.text('address_updated_successfully'), findsOneWidget);
  });
}
