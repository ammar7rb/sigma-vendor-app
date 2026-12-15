import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/repositories/shop_repository.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('HTTP 200 validation errors do not confirm a shop update', () {
    expect(ShopController.shopUpdateSucceeded(200, 'Updated'), isTrue);
    expect(ShopController.shopUpdateSucceeded(200, {'errors': [
      {'code': 'contact', 'message': 'Invalid'}
    ]}), isFalse);
    expect(ShopController.shopUpdateSucceeded(422, 'Invalid'), isFalse);
    expect(ShopController.shopUpdateSucceeded(200, null), isFalse);
  });

  for (final value in [null, '', 'Shop']) {
    test('partial profile edit preserves unrelated settings for name $value', () async {
      SharedPreferences.setMockInitialValues({AppConstants.token: 'mock'});
      final repository = ShopRepository(
          dioClient: null, sharedPreferences: await SharedPreferences.getInstance());
      final shop = ShopModel(name: value, address: value, contact: '01000000000');
      final response = await http.runWithClient(
        () => repository.updateShop(shop, null, null, null, null),
        () => MockClient((request) async {
          expect(request.url.path, '/api/v3/seller/shop-update');
          expect(request.headers.containsKey('Authorization'), isTrue);
          expect(request.body, contains('name="_method"\r\n\r\nput'));
          for (final key in ['name', 'address']) {
            if (value == null) {
              expect(request.body, isNot(contains('name="$key"')));
            } else {
              final part = request.body.split('name="$key"').last;
              final payload = part.split('\r\n\r\n')[1].split('\r\n').first;
              expect(payload, value);
            }
          }
          for (final key in ['stock_limit', 'minimum_order_amount',
            'tax_identification_number', 'tin_expire_date',
            'free_delivery_over_amount', 'free_delivery_status']) {
            expect(request.body, isNot(contains('name="$key"')));
          }
          return http.Response('{}', 200);
        }),
      );
      expect(response.statusCode, 200);
    });
  }

  test('explicit zero stock limit is preserved', () async {
    SharedPreferences.setMockInitialValues({AppConstants.token: 'mock'});
    final repository = ShopRepository(
        dioClient: null, sharedPreferences: await SharedPreferences.getInstance());
    await http.runWithClient(
      () => repository.updateShop(ShopModel(contact: '01000000000'),
          null, null, null, null, stockLimit: '0'),
      () => MockClient((request) async {
        expect(request.body, contains('name="stock_limit"\r\n\r\n0'));
        return http.Response('{}', 200);
      }),
    );
  });
}
