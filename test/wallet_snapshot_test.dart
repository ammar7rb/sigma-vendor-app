import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/domain/services/wallet_service_interface.dart';

class _Balances implements WalletServiceInterface {
  final calls = <Completer<ApiResponse>>[];

  @override
  Future<ApiResponse> getSellerBalance({int limit = 10}) {
    final result = Completer<ApiResponse>();
    calls.add(result);
    return result.future;
  }

  void reply(int index, dynamic amount) {
    calls[index].complete(ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/balance'),
      statusCode: 200,
      data: {'financial_summary': {'available': amount}},
    )));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late WalletController wallet;
  late _Balances service;
  setUp(() {
    service = _Balances();
    wallet = WalletController(walletServiceInterface: service);
  });

  test('a previous account cannot repopulate a cleared wallet', () async {
    final old = wallet.getSellerBalance();
    wallet.clearAccountOverview();
    service.reply(0, 77);
    expect(await old, isFalse);
    expect(wallet.sellerBalance, isNull);
    wallet.dispose();
  });

  test('late balance cannot overwrite the latest response', () async {
    final old = wallet.getSellerBalance();
    final latest = wallet.getSellerBalance();
    service.reply(1, '12.75');
    expect(await latest, isTrue);
    service.reply(0, 80);
    expect(await old, isFalse);
    expect(wallet.availableBalance, 12.75);
    wallet.dispose();
  });

  test('discard balance after disposal', () async {
    final old = wallet.getSellerBalance();
    wallet.dispose();
    service.reply(0, 70);
    expect(await old, isFalse);
    expect(wallet.sellerBalance, isNull);
  });

  test('invalid financial data cannot replace a successful snapshot', () async {
    final initial = wallet.getSellerBalance();
    service.reply(0, '23.25');
    expect(await initial, isTrue);
    for (final invalid in ['NaN', 'Infinity', [], null, 'bad']) {
      final pending = wallet.getSellerBalance();
      service.reply(service.calls.length - 1, invalid);
      expect(await pending, isFalse);
      expect(wallet.availableBalance, 23.25);
    }
    wallet.dispose();
  });
}
