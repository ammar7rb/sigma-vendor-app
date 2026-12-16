import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';

void main() {
  test('encoded category IDs do not suppress unrelated product fields', () {
    final product = Product.fromJson({
      'id': 12,
      'unit_price': 23.75,
      'purchase_price': 19,
      'discount': 1,
      'category_ids': '[]',
      'images': ['test.png'],
      'attributes': [1, '2'],
      'variation': [],
      'choice_options': [],
      'colors_formatted': [],
    });
    final data = product.toJson();
    expect(product.images, ['test.png']);
    expect(product.attributes, [1, 2]);
    expect(product.variation, isEmpty);
    expect(product.choiceOptions, isEmpty);
    expect(product.colors, isEmpty);
    expect(data['unit_price'], 23.75);
    expect(data['purchase_price'], 19);
    expect(data['discount'], 1);
  });
}
