import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/features/order/domain/repositories/order_repository.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_list_filter_model.dart';

class _OrdersClient implements DioClient {
  final bodies = <Map<String, dynamic>>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    expect(invocation.memberName, #post);
    expect(invocation.positionalArguments.single, '/api/v3/seller/orders/list');
    bodies.add(Map<String, dynamic>.from(invocation.namedArguments[#data]));
    return Future.value(Response<dynamic>(
      requestOptions: RequestOptions(path: '/api/v3/seller/orders/list'),
      data: {'orders': [], 'total_size': 0},
      statusCode: 200,
    ));
  }
}

void main() {
  late _OrdersClient client;
  late OrderRepository orders;
  setUp(() {
    client = _OrdersClient();
    orders = OrderRepository(dioClient: client);
  });

  for (final status in [
    'all',
    'active',
    'pending_vendor',
    'pending',
    'delivered',
    'disputed'
  ]) {
    test('seller order query for $status preserves paging and seller scope',
        () async {
      final response = await orders.getOrderList(2, status, null);
      expect(response.response?.statusCode, 200);
      expect(response.response?.data['orders'], isEmpty);
      final body = client.bodies.single;
      expect(body['limit'], 10);
      expect(body['offset'], 2);
      expect(body['status'], status);
      expect(body.containsKey('seller_id'), isFalse);
      final stages = switch (status) {
        'active' => ['pending', 'confirmed', 'processing', 'out_for_delivery'],
        'pending' => ['pending', 'confirmed'],
        'delivered' => ['delivered'],
        _ => null,
      };
      expect(body['order_current_status'],
          stages == null ? isNull : jsonEncode(stages));
      if (status == 'disputed') expect(body['seller_disputed_only'], 1);
    });
  }

  test('explicit stage filters avoid conflicting status selectors', () async {
    final filter = OrderListFilterModel(orderStatus: ['returned', 'failed']);
    await orders.getOrderList(1, 'all', filter);
    final body = client.bodies.single;
    expect(body.containsKey('status'), isFalse);
    expect(body.containsKey('order_status'), isFalse);
    expect(jsonDecode(body['order_current_status']), filter.orderStatus);
  });
}
