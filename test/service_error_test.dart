import 'package:sixvalley_vendor_app/features/shipping/controllers/shipping_controller.dart';
import 'package:sixvalley_vendor_app/features/shipping/domain/services/shipping_service_interface.dart';
import 'package:sixvalley_vendor_app/features/shipping/domain/models/shipping_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/error_response.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/services/auth_service.dart';

class _Repository implements AuthRepositoryInterface {
  final dynamic error;
  _Repository(this.error);

  @override
  Future<ApiResponse> forgotPassword(String identity) async => ApiResponse.withError(error);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Shipping implements ShippingServiceInterface {
  @override
  Future<dynamic> addShipping(ShippingModel? shipping) async =>
      ApiResponse.withError(ErrorResponse(errors: []));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('empty shipping errors reach the callback and release the loader', () async {
    final controller = ShippingController(shippingServiceInterface: _Shipping());
    addTearDown(controller.dispose);
    final messages = <String>[];
    await controller.addShippingMethod(null, (bool ok, String message) {
      expect(ok, isFalse);
      messages.add(message);
    });
    expect(messages, ['Unexpected server response']);
    expect(controller.isLoading, isFalse);
  });

  test('callback exceptions do not leave shipping busy', () async {
    final controller = ShippingController(shippingServiceInterface: _Shipping());
    addTearDown(controller.dispose);
    await expectLater(controller.addShippingMethod(null,
        (bool ok, String message) => throw StateError('closed')), throwsStateError);
    expect(controller.isLoading, isFalse);
  });

  test('recovery handles absent validation entries without a cast or range error', () async {
    for (final error in [ErrorResponse(errors: []), ErrorResponse(), null, <String, dynamic>{}]) {
      final result = await AuthService(authRepoInterface: _Repository(error)).forgotPassword('');
      expect(result.isSuccess, isFalse);
      expect(result.message, 'Unexpected server response');
    }
  });

  test('recovery preserves a Laravel field error in Arabic', () async {
    final service = AuthService(authRepoInterface: _Repository({
      'errors': {'identity': ['البيانات غير صحيحة']}
    }));
    final result = await service.forgotPassword('');
    expect(result.isSuccess, isFalse);
    expect(result.message, 'البيانات غير صحيحة');
  });
}
