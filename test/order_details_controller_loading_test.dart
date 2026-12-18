import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/controllers/order_details_controller.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/services/order_details_service_interface.dart';

ApiResponse _reply(dynamic data, [int status = 200]) => ApiResponse.withSuccess(
      Response(
        requestOptions: RequestOptions(path: '/fixture'),
        statusCode: status,
        data: data,
      ),
    );

Map<String, dynamic> _orderItem({int orderId = 12}) => {
      'id': 1,
      'order_id': orderId,
      'product_id': 5,
      'seller_id': 1,
      'price': 10,
      'tax': 0,
      'discount': 0,
      'qty': 1,
      'order': {
        'id': orderId,
        'order_status': 'processing',
        'shipping_responsibility': 'sellerwise_shipping',
      },
    };

class _OrderDetailsServiceFake implements OrderDetailsServiceInterface {
  final List<String> calls = [];
  Future<ApiResponse> Function(String orderID)? onDetails;
  Future<ApiResponse> Function(String type)? onStatus;
  Future<ApiResponse> Function(String orderID)? onProofs;

  @override
  Future<ApiResponse> getOrderDetails(String orderID) {
    calls.add('details:$orderID');
    return onDetails!(orderID);
  }

  @override
  Future<ApiResponse> getOrderStatusList(String type) {
    calls.add('status:$type');
    return onStatus?.call(type) ??
        Future<ApiResponse>.value(_reply(['processing', 'delivered']));
  }

  @override
  Future<ApiResponse> getShippingProofs(String orderID) {
    calls.add('proofs:$orderID');
    return onProofs?.call(orderID) ??
        Future<ApiResponse>.value(_reply({'proofs': []}));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('loads order details, status list and shipping proofs in order', () async {
    final service = _OrderDetailsServiceFake();
    service.onDetails = (id) async => _reply([_orderItem(orderId: 12)]);
    service.onStatus = (type) async {
      expect(type, 'sellerwise_shipping');
      return _reply(['processing', 'delivered']);
    };
    service.onProofs = (id) async {
      expect(id, '12');
      return _reply({
        'proofs': [
          {
            'id': 1,
            'original_name': 'delivery.pdf',
            'shipping_status': 'delivered',
          }
        ]
      });
    };
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getOrderDetails('12');

    expect(service.calls, ['details:12', 'status:sellerwise_shipping', 'proofs:12']);
    expect(controller.orderDetails!.single.order!.id, 12);
    expect(controller.orderStatusList, ['processing', 'delivered']);
    expect(controller.orderStatusType, 'processing');
    expect(controller.shippingProofs.single['original_name'], 'delivery.pdf');
    expect(controller.loadError, isNull);
    expect(controller.proofError, isNull);
    expect(controller.restrictedFulfillment, isNull);
    expect(controller.actionInProgress, isFalse);
    expect(notifications, greaterThanOrEqualTo(2));
  });

  test('restricted fulfillment replaces order details and skips status/proofs', () async {
    final service = _OrderDetailsServiceFake();
    service.onDetails = (id) async => _reply({
          'fulfillment_request': {
            'reason': 'locked',
            'fulfillment_eligibility': {
              'has_restrictions': true,
              'portion_actions_enabled': false,
            },
          }
        });
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    await controller.getOrderDetails('12');

    expect(service.calls, ['details:12']);
    expect(controller.restrictedFulfillment, isNotNull);
    expect(controller.restrictedFulfillment!['reason'], 'locked');
    expect(controller.orderDetails, isEmpty);
    expect(controller.shippingProofs, isEmpty);
    expect(controller.loadError, isNull);
    expect(controller.actionInProgress, isFalse);
  });

  test('portion action eligibility also locks the order', () async {
    final service = _OrderDetailsServiceFake();
    service.onDetails = (id) async => _reply({
          'fulfillment_request': {
            'fulfillment_eligibility': {
              'has_restrictions': false,
              'portion_actions_enabled': true,
            },
          }
        });
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    await controller.getOrderDetails('12');

    expect(controller.restrictedFulfillment, isNotNull);
    expect(controller.orderDetails, isEmpty);
    expect(controller.loadError, isNull);
  });

  test('non-list or map payload reports load error and releases loading', () async {
    final service = _OrderDetailsServiceFake();
    service.onDetails = (id) async => _reply({
          'fulfillment_request': {
            'fulfillment_eligibility': {
              'has_restrictions': false,
              'portion_actions_enabled': false,
            },
          }
        });
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    await controller.getOrderDetails('12');
    expect(controller.orderDetails, isEmpty);
    expect(controller.loadError, 'seller_journey_load_failed');
    expect(controller.restrictedFulfillment, isNull);
    expect(controller.actionInProgress, isFalse);

    service.onDetails = (id) async => _reply({'unexpected': true}, 500);
    await controller.getOrderDetails('12');
    expect(controller.orderDetails, isEmpty);
    expect(controller.loadError, 'seller_journey_load_failed');
  });

  test('proof fetch failure records proofError and preserves same-order proofs', () async {
    final service = _OrderDetailsServiceFake();
    service.onDetails = (id) async => _reply([_orderItem(orderId: 12)]);
    service.onProofs = (id) async => _reply({
          'proofs': [
            {'id': 1, 'original_name': 'first.pdf'}
          ]
        });
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    await controller.getOrderDetails('12');
    expect(controller.shippingProofs.single['original_name'], 'first.pdf');

    service.onProofs = (id) async => _reply({'error': 'denied'}, 500);
    await controller.getOrderDetails('12');
    expect(controller.orderDetails!.single.order!.id, 12);
    expect(controller.proofError, 'seller_journey_proof_load_failed');
    expect(controller.shippingProofs.single['original_name'], 'first.pdf');
  });

  test('switching order clears stale order and proofs before reload', () async {
    final service = _OrderDetailsServiceFake();
    service.onDetails = (id) async => _reply([_orderItem(orderId: 12)]);
    service.onProofs = (id) async => _reply({
          'proofs': [
            {'id': 1, 'original_name': 'first.pdf'}
          ]
        });
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    await controller.getOrderDetails('12');

    final pending = Completer<ApiResponse>();
    service.onDetails = (id) => pending.future;
    final reload = controller.getOrderDetails('13');
    expect(controller.orderDetails, isNull);
    expect(controller.shippingProofs, isEmpty);
    expect(controller.actionInProgress, isTrue);

    pending.complete(_reply([_orderItem(orderId: 13)]));
    await reload;
    expect(controller.orderDetails!.single.order!.id, 13);
    expect(controller.actionInProgress, isFalse);
    expect(controller.loadError, isNull);
  });

  test('stale response is ignored when newer load owns the generation', () async {
    final service = _OrderDetailsServiceFake();
    final first = Completer<ApiResponse>();
    final second = Completer<ApiResponse>();
    service.onDetails = (id) => id == '12' ? first.future : second.future;
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    final firstLoad = controller.getOrderDetails('12');
    final secondLoad = controller.getOrderDetails('13');
    first.complete(_reply([_orderItem(orderId: 12)]));
    await firstLoad;
    expect(controller.orderDetails, isNull);
    expect(controller.actionInProgress, isTrue);

    second.complete(_reply([_orderItem(orderId: 13)]));
    await secondLoad;
    expect(controller.orderDetails!.single.order!.id, 13);
    expect(controller.actionInProgress, isFalse);
    expect(service.calls, [
      'details:12',
      'details:13',
      'status:sellerwise_shipping',
      'proofs:13',
    ]);
  });

  test('stale proof response from superseded order is dropped', () async {
    final service = _OrderDetailsServiceFake();
    final proofReply = Completer<ApiResponse>();
    final secondDetails = Completer<ApiResponse>();
    service.onDetails = (id) =>
        id == '12' ? Future.value(_reply([_orderItem(orderId: 12)])) : secondDetails.future;
    service.onProofs = (id) =>
        id == '12' ? proofReply.future : Future.value(_reply({'proofs': []}));
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    final firstLoad = controller.getOrderDetails('12');
    await Future<void>.delayed(Duration.zero);
    expect(service.calls, contains('proofs:12'));

    final secondLoad = controller.getOrderDetails('13');
    proofReply.complete(_reply({
      'proofs': [
        {'id': 9, 'original_name': 'stale.pdf'}
      ]
    }));
    await firstLoad;
    expect(controller.orderDetails, isNull);
    expect(controller.shippingProofs, isEmpty);
    expect(controller.actionInProgress, isTrue);

    secondDetails.complete(_reply([_orderItem(orderId: 13)]));
    await secondLoad;
    expect(controller.orderDetails!.single.order!.id, 13);
    expect(controller.shippingProofs, isEmpty);
    expect(controller.actionInProgress, isFalse);
  });

  test('emptyOrderDetails clears state and invalidates in-flight loads', () async {
    final service = _OrderDetailsServiceFake();
    final pending = Completer<ApiResponse>();
    service.onDetails = (id) => pending.future;
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: service);
    addTearDown(controller.dispose);

    final load = controller.getOrderDetails('12');
    controller.emptyOrderDetails();
    expect(controller.orderDetails, isNull);
    expect(controller.loadError, isNull);
    expect(controller.shippingProofs, isEmpty);
    expect(controller.restrictedFulfillment, isNull);
    expect(controller.actionInProgress, isFalse);

    pending.complete(_reply([_orderItem(orderId: 12)]));
    await load;
    expect(controller.orderDetails, isNull);
    expect(controller.actionInProgress, isFalse);
  });

  test('getAddressForMap prefers shipping coordinates then billing then shipping', () {
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: _OrderDetailsServiceFake());
    addTearDown(controller.dispose);
    final shippingWith =
        BillingAddressData(latitude: '30.1', longitude: '31.2');
    final shippingWithout = BillingAddressData(address: 'ship');
    final shippingHalf = BillingAddressData(latitude: '30.1');
    final billingWith = BillingAddressData(latitude: '1.0', longitude: '2.0');
    final billingWithout = BillingAddressData(address: 'bill');

    expect(
        identical(controller.getAddressForMap(shippingWith, billingWith),
            shippingWith),
        isTrue);
    expect(
        identical(controller.getAddressForMap(shippingWithout, billingWith),
            billingWith),
        isTrue);
    expect(
        identical(controller.getAddressForMap(shippingWithout, billingWithout),
            shippingWithout),
        isTrue);
    expect(
        identical(
            controller.getAddressForMap(shippingWithout, null), shippingWithout),
        isTrue);
    expect(
        identical(controller.getAddressForMap(shippingHalf, billingWith),
            billingWith),
        isTrue);
  });

  test('getFileExtension keeps the last extension or returns empty', () {
    final controller =
        OrderDetailsController(orderDetailsServiceInterface: _OrderDetailsServiceFake());
    addTearDown(controller.dispose);

    expect(controller.getFileExtension('report'), '');
    expect(controller.getFileExtension('report.pdf'), '.pdf');
    expect(controller.getFileExtension('archive.tar.gz'), '.gz');
    expect(controller.getFileExtension('REPORT.PDF'), '.PDF');
    expect(controller.getFileExtension('.hidden'), '.hidden');
  });
}
