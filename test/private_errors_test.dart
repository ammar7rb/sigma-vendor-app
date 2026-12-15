import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/error_response.dart';

void main() {
  test('Laravel field errors preserve order and Arabic text', () {
    final result = ErrorResponse.fromJson({
      'errors': {'phone': ['رقم غير صحيح'], 'name': ['Required']}
    });
    expect(result.errors!.map((item) => item.code), ['phone', 'name']);
    expect(result.errors!.first.message, 'رقم غير صحيح');
  });

  test('malformed items do not mask a valid server message', () {
    final result = ErrorResponse.fromJson({
      'errors': [null, {}, {'code': 42, 'message': 'Rejected'}]
    });
    expect(result.errors!.single.code, '42');
    expect(result.errors!.single.message, 'Rejected');
  });

  test('error and transaction paths never print sensitive values', () {
    for (final path in ['lib/helper/api_checker.dart', 'lib/features/wallet/domain/repositories/wallet_repository.dart']) {
      final source = File(path).readAsStringSync();
      expect(RegExp(r'\b(?:print|log|debugPrint)\(').hasMatch(source), isFalse);
    }
  });
}
