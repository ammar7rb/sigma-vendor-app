import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product_details/enums/preview_type.dart';
import 'package:sixvalley_vendor_app/helper/product_helper.dart';

void main() {
  group('string helpers', () {
    test('removeSpacesAndLowercase strips spaces and lowercases', () {
      expect(ProductHelper.removeSpacesAndLowercase('Hello World'), 'helloworld');
      expect(ProductHelper.removeSpacesAndLowercase('A b  C'), 'abc');
      expect(ProductHelper.removeSpacesAndLowercase(''), '');
    });

    test('capitalizeFirstLetter only touches the first character', () {
      expect(ProductHelper.capitalizeFirstLetter(''), '');
      expect(ProductHelper.capitalizeFirstLetter('a'), 'A');
      expect(ProductHelper.capitalizeFirstLetter('hello'), 'Hello');
      expect(ProductHelper.capitalizeFirstLetter('HELLO'), 'HELLO');
    });

    test('replaceUnderscoreWithHyphen replaces every underscore', () {
      expect(ProductHelper.replaceUnderscoreWithHyphen('a_b_c'), 'a-b-c');
      expect(ProductHelper.replaceUnderscoreWithHyphen('abc'), 'abc');
    });

    test('processList lowercases and trims each entry', () {
      expect(ProductHelper.processList([' A ', 'B c', 'D']),
          ['a', 'b c', 'd']);
      expect(ProductHelper.processList([]), isEmpty);
    });

    test('generateSKU returns six upper-case alphanumeric characters', () {
      for (var i = 0; i < 20; i++) {
        final sku = ProductHelper.generateSKU();
        expect(sku, matches(RegExp(r'^[A-Z0-9]{6}$')));
      }
    });
  });

  group('file helpers', () {
    test('getFileType detects each supported extension', () {
      expect(ProductHelper.getFileType('https://x/a.pdf'), PreviewType.pdf);
      expect(ProductHelper.getFileType('https://x/a.jpg'), PreviewType.image);
      expect(ProductHelper.getFileType('https://x/a.jpeg'), PreviewType.image);
      expect(ProductHelper.getFileType('https://x/a.png'), PreviewType.image);
      for (final ext in ['mp4', 'mkv', 'avi', 'flv', 'mov', 'wmv', 'webm']) {
        expect(ProductHelper.getFileType('https://x/a.$ext'), PreviewType.video,
            reason: ext);
      }
      for (final ext in ['mp3', 'wav', 'aac', 'wma', 'amr']) {
        expect(ProductHelper.getFileType('https://x/a.$ext'), PreviewType.audio,
            reason: ext);
      }
      expect(ProductHelper.getFileType('https://x/a.txt'), PreviewType.others);
      expect(ProductHelper.getFileType(''), PreviewType.others);
    });

    test('getFileExtension returns the last dotted suffix', () {
      expect(ProductHelper.getFileExtension('photo.png'), '.png');
      expect(ProductHelper.getFileExtension('archive.tar.gz'), '.gz');
      expect(ProductHelper.getFileExtension('noext'), '');
      expect(ProductHelper.getFileExtension('file.'), '.');
    });
  });

  group('getProductPriceRange', () {
    test('returns null bounds for a missing product', () {
      final range = ProductHelper.getProductPriceRange(null);
      expect(range.start, isNull);
      expect(range.end, isNull);
    });

    test('uses unit price when there are no variations', () {
      final range = ProductHelper.getProductPriceRange(
          Product(unitPrice: 25.5));
      expect(range.start, 25.5);
      expect(range.end, isNull);

      final emptyVariations = ProductHelper.getProductPriceRange(
          Product(unitPrice: 12.0, variation: []));
      expect(emptyVariations.start, 12.0);
      expect(emptyVariations.end, isNull);
    });

    test('returns the min and max variation prices when they differ', () {
      final range = ProductHelper.getProductPriceRange(Product(
        unitPrice: 99,
        variation: [
          Variation(type: 'a', price: 30, sku: 'a', qty: 1),
          Variation(type: 'b', price: 10, sku: 'b', qty: 1),
          Variation(type: 'c', price: 20, sku: 'c', qty: 1),
        ],
      ));
      expect(range.start, 10);
      expect(range.end, 30);
    });

    test('omits end when variation prices are equal or single', () {
      final equal = ProductHelper.getProductPriceRange(Product(
        unitPrice: 99,
        variation: [
          Variation(type: 'a', price: 10, sku: 'a', qty: 1),
          Variation(type: 'b', price: 10, sku: 'b', qty: 1),
        ],
      ));
      expect(equal.start, 10);
      expect(equal.end, isNull);

      final single = ProductHelper.getProductPriceRange(Product(
        unitPrice: 99,
        variation: [Variation(type: 'a', price: 15, sku: 'a', qty: 1)],
      ));
      expect(single.start, 15);
      expect(single.end, isNull);
    });
  });

  group('htmlToPlainText', () {
    test('keeps text of paragraphs and inline elements', () {
      expect(ProductHelper.htmlToPlainText('<p>Base <b>details</b></p>'),
          'Base details');
      expect(
          ProductHelper.htmlToPlainText(
              '<p>Hello <b>world</b></p><p>Second</p>'),
          'Hello world\n\nSecond');
      expect(ProductHelper.htmlToPlainText(''), '');
    });

    test('writes headings as separate blocks', () {
      expect(ProductHelper.htmlToPlainText('<h1> Title </h1><p>Body</p>'),
          'Title\n\nBody');
      for (final tag in ['h1', 'h2', 'h3', 'h4', 'h5', 'h6']) {
        expect(ProductHelper.htmlToPlainText('<$tag>Head</$tag>'), 'Head',
            reason: tag);
      }
    });

    test('numbers ordered list items and bullets unordered items', () {
      expect(
          ProductHelper.htmlToPlainText(
              '<ul><li>One</li><li>Two</li></ul>'),
          '• One\n• Two');
      expect(
          ProductHelper.htmlToPlainText(
              '<ol><li>A</li><li>B</li><li>C</li></ol>'),
          '1. A\n2. B\n3. C');
    });

    test('resets ordered list counter for every ordered list', () {
      expect(
          ProductHelper.htmlToPlainText(
              '<ol><li>A</li><li>B</li></ol><p>Mid</p><ol><li>C</li></ol>'),
          '1. A\n2. B\n\nMid\n\n1. C');
    });

    test('handles br, nested elements and skips blank text nodes', () {
      expect(
          ProductHelper.htmlToPlainText(
              '<div>Hello <span>World</span><br>Next</div>'),
          'Hello World \nNext');
      expect(
          ProductHelper.htmlToPlainText('<div>  <span>  </span></div>'), '');
    });

    test('collapses runs of blank lines', () {
      expect(ProductHelper.htmlToPlainText('<div>A<br><br><br>B</div>'),
          'A \n\nB');
    });
  });
}
