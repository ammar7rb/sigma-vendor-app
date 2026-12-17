import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('product form screens dispose owned controllers and focus nodes', () {
    final addProduct = File(
            'lib/features/addProduct/screens/add_product_screen.dart')
        .readAsStringSync();
    final next = File(
            'lib/features/addProduct/screens/add_product_next_screen.dart')
        .readAsStringSync();
    final addDispose = addProduct.substring(addProduct.indexOf('void dispose()'),
        addProduct.indexOf('Future<void> _callGetImages()'));
    expect(addDispose, contains('_tabController?.dispose()'));
    final nextDispose = next.substring(
        next.indexOf('void dispose()'), next.indexOf('void initState()'));
    for (final node in [
      '_unitPriceNode.dispose()',
      '_totalQuantityNode.dispose()',
      '_minimumOrderQuantityNode.dispose()',
    ]) {
      expect(nextDispose, contains(node));
    }
  });
}
