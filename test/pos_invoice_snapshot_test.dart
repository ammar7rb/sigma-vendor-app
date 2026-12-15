import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/invoice_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';

class _Invoices implements CartServiceInterface {
  final pending = <int, Completer<ApiResponse>>{};

  @override
  Future<ApiResponse> getInvoiceData(int? orderId) =>
      (pending[orderId!] = Completer<ApiResponse>()).future;

  void respond(int id, Object? data) {
    pending[id]!.complete(ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/invoice'),
      statusCode: 200,
      data: data,
    )));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _invoice(double amount) => {
  'order_amount': amount,
  'paid_amount': 50,
  'total_tax_amount': '1.75',
  'details': [
    {
      'qty': 2, 'price': '25.20', 'discount': '2.40',
      'product_details': {
        'name': 'Sample', 'unit_price': 45, 'discount': 25,
        'discount_type': 'percent', 'product_type': 'physical',
      },
    }
  ],
};

void main() {
  late _Invoices service;
  late CartController controller;
  setUp(() {
    service = _Invoices();
    controller = CartController(cartServiceInterface: service);
    addTearDown(controller.dispose);
  });

  test('sub-unit change is retained and malformed amounts cannot be printed', () {
    final invoice = InvoiceModel.fromJson(_invoice(49.75));
    expect(invoice.change, 0.25);
    expect(invoice.hasAmounts, isTrue);
    expect(InvoiceModel.fromJson(_invoice(double.nan)).hasAmounts, isFalse);
    expect(InvoiceModel.fromJson({'order_amount': 5}).hasAmounts, isFalse);
  });

  test('invoice uses the recorded sale price and full line discount', () {
    final line = InvoiceModel.fromJson(_invoice(49.75)).details!.single;
    expect(controller.calculateInvoiceProductPrice(line), closeTo(50.40, 1e-9));
    expect(controller.calculateInvoiceProductDiscount(line), 2.40);
    line.productDetails = null;
    expect(controller.calculateInvoiceProductPrice(line), closeTo(50.40, 1e-9));
    expect(controller.calculateInvoiceProductDiscount(line), 2.40);
  });

  test('a delayed earlier invoice cannot overwrite the selected order', () async {
    final first = controller.getInvoiceData(1);
    final second = controller.getInvoiceData(2);
    service.respond(2, _invoice(49.75));
    await second;
    service.respond(1, _invoice(10));
    await first;
    expect(controller.invoice!.orderAmount, 49.75);
    expect(controller.totalTaxAmount, 1.75);
  });

  test('missing seller invoice clears old data and stops loading', () async {
    final first = controller.getInvoiceData(1);
    service.respond(1, _invoice(49.75));
    await first;
    final second = controller.getInvoiceData(2);
    expect(controller.invoice, isNull);
    service.respond(2, null);
    await second;
    expect(controller.invoice, isNull);
    expect(controller.isLoading, isFalse);
  });

  test('a stored invoice preserves product and tax metadata', () {
    final model = InvoiceModel.fromJson(_invoice(49.75));
    model.extraDiscountType = 'percent';
    model.details!.single.taxModel = 'include';
    final restored = InvoiceModel.fromJson(model.toJson());
    expect(restored.extraDiscountType, 'percent');
    expect(restored.details!.single.taxModel, 'include');
    expect(restored.details!.single.productDetails!.discount, 25);
  });
}
