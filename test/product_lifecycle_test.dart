import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('product metadata can render without a category identifier', () {
    final source = File('lib/features/product_details/widgets/product_details_widget.dart').readAsStringSync();
    expect(source, isNot(contains('categoryIds![0]')));
    expect(source, contains('widget.productModel?.category'));
  });

  test('product screen owns and releases its text controllers', () {
    for (final name in ['add_product_next_screen', 'add_product_seo_screen']) {
      final source = File('lib/features/addProduct/screens/$name.dart').readAsStringSync();
      final owned = RegExp(r'final TextEditingController (_\w+)\s*=\s*TextEditingController\(')
          .allMatches(source).map((m) => m[1]!);
      expect(owned, isNotEmpty);
      for (final field in owned) {
        expect(source.contains('$field.dispose();'), isTrue, reason: field);
      }
    }
  });

  test('product setup does not require a locale country or stale global context', () {
    final source = File('lib/features/addProduct/screens/add_product_next_screen.dart').readAsStringSync();
    final setup = source.substring(source.indexOf('Future<void> _loadData()'), source.indexOf('ProductCombinedData getCurrentFormData'));
    expect(source, isNot(contains('.countryCode!')));
    expect(setup, isNot(contains('Get.context!')));
    expect(setup, contains('finally'));
  });
}
