import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/wallet/domain/models/seller_balance_model.dart';

void main() {
  for (final entry in {
    'local_purchase': [147.5, 162.5],
    'repeated_proof': [112.5, 212.5],
  }.entries) {
    test(
        '${entry.key} two isolated seller lists reconcile to separately released balances',
        () {
      final file = File('test/fixtures/${entry.key}.json');
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final ids = <int>{};
      for (var index = 0; index < 2; index++) {
        final page = OrderModel.fromJson(data['vendorSnapshots'][index]);
        expect(page.totalSize, 1);
        final order = page.orders!.single;
        expect(ids.add(order.id!), isTrue);
        expect(order.orderStatus, 'confirmed');
        final balance = SellerBalanceModel.fromJson(data['balances'][index]);
        final expected = entry.value[index];
        expect(order.orderAmount, expected);
        expect(balance.summary['available'], expected);
        expect(balance.summary['pending'], 0);
        expect(balance.summary['sales_total'], expected);
        expect(balance.summary['operating'], 990);
      }
      expect(ids, hasLength(2));
    });
  }
}
