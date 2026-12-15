import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/order/domain/services/order_service_interface.dart';

class _Service implements OrderServiceInterface {
  final requests = <Completer<ApiResponse>>[];

  @override
  Future<ApiResponse> getOrderList(int offset, String status, dynamic filter) {
    final next = Completer<ApiResponse>();
    requests.add(next);
    return next.future;
  }

  void respond(int index, int id, {int page = 1}) {
    requests[index].complete(ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/orders'),
      statusCode: 200,
      data: {
        'orders': [{'id': id}],
        'offset': page,
        'total_size': 2,
      },
    )));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Service service;
  late OrderController controller;
  setUp(() {
    service = _Service();
    controller = OrderController(orderServiceInterface: service);
    addTearDown(controller.dispose);
  });

  test('a later refresh wins when responses arrive in reverse', () async {
    final first = controller.getOrderList(null, 1, 'all', null);
    final second = controller.getOrderList(null, 1, 'all', null);
    service.respond(1, 22);
    await second;
    service.respond(0, 11);
    await first;
    expect(controller.orderModel!.orders!.single.id, 22);
  });

  test('page metadata and decimal amounts accept Laravel JSON variants', () {
    final page = OrderModel.fromJson({
      'limit': '10', 'offset': 1, 'total_size': '1',
      'orders': [{
        'id': '12', 'shipping_cost': '9.25', 'order_amount': '32.10',
        'billing_address_data': '', 'is_guest': true, 'temporary_close': 0,
      }],
    });
    expect(page.totalSize, 1);
    expect(page.limit.toString(), '10');
    expect(page.offset.toString(), '1');
    final order = page.orders!.single;
    expect(order.id, 12);
    expect(order.isGuest, true);
    expect(order.shippingCost, 9.25);
    expect(order.orderAmount, 32.10);
    expect(order.billingAddressData, isNull);
  });

  test('overlapping pages do not repeat an order', () async {
    final first = controller.getOrderList(null, 1, 'all', null);
    service.respond(0, 10);
    await first;
    final next = controller.getOrderList(null, 2, 'all', null);
    service.respond(1, 10, page: 2);
    await next;
    expect(controller.orderModel!.orders!.single.id, 10);
    expect(controller.orderModel!.offset.toString(), '2');
  });

  test('a failed request releases the loading state', () async {
    final first = controller.getOrderList(null, 1, 'all', null);
    service.requests.single.completeError(StateError('interrupted'));
    await expectLater(first, throwsStateError);
    expect(controller.isLoading, isFalse);
  });
}
