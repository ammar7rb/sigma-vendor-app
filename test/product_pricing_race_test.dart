import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/ai/controllers/ai_controller.dart';
import 'package:sixvalley_vendor_app/features/ai/domain/services/ai_service_interface.dart';

class _Pricing implements AiServiceInterface {
  final pending = <Completer<ApiResponse>>[];

  @override
  Future<ApiResponse> generatePricing({required String title, required String langCode}) {
    final result = Completer<ApiResponse>();
    pending.add(result);
    return result.future;
  }

  @override
  Future<ApiResponse> generateMetaSeoData({required String title, required String description}) =>
      generatePricing(title: title, langCode: description);

  @override
  Future<ApiResponse> generateVariationData({required String title, required String description}) =>
      generatePricing(title: title, langCode: description);

  void respond(int index, double price) => pending[index].complete(
      ApiResponse.withSuccess(Response(requestOptions: RequestOptions(path: '/pricing'),
          statusCode: 200, data: {'data': {'unit_price': price}})));

  @override
  Future<ApiResponse> generateLimitCheck() async => ApiResponse.withError('unavailable');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AiController controller;
  late _Pricing service;
  late List<TextEditingController> fields;
  setUp(() {
    service = _Pricing();
    controller = AiController(aiServiceInterface: service);
    fields = List.generate(5, (_) => TextEditingController());
    addTearDown(() {
      for (final field in fields) {
        field.dispose();
      }
    });
  });

  Future<void> request({bool Function()? isActive}) => controller.generatePricing(
      isActive: isActive,
      title: 'Sample', langCode: 'Description', uniPriceController: fields[0],
      discountController: fields[1], stockQuantityController: fields[2],
      minQuantityController: fields[3], shippingCostController: fields[4]);

  test('closed forms ignore late metadata and variation completions', () async {
    var active = true;
    final meta = controller.generateMetaSeoSetup(
        title: 'Sample', description: 'Description', formInit: true,
        seoTitleController: fields[0], seoDescriptionController: fields[1],
        isActive: () => active);
    final variations = controller.generateVariationSetup(
        title: 'Sample', description: 'Description', isActive: () => active);
    active = false;
    service.respond(0, 20);
    service.respond(1, 20);
    await Future.wait([meta, variations]);
    expect(controller.metaSeoLoading, isFalse);
    expect(controller.variationLoading, isFalse);
    expect(controller.addProductMetaScreenLoading, isFalse);
    controller.dispose();
  });

  test('a closed form never receives pricing data', () async {
    var active = true;
    final result = request(isActive: () => active);
    active = false;
    service.respond(0, 100);
    await result;
    expect(fields.first.text, isEmpty);
    expect(controller.pricingLoading, isFalse);
    controller.dispose();
  });

  test('a stale quote cannot replace the latest suggestion', () async {
    final first = request();
    final second = request();
    service.respond(1, 22);
    await second;
    service.respond(0, 11);
    await first;
    expect(fields.first.text, '22.0');
    controller.dispose();
  });

  test('discard a result after controller disposal', () async {
    final result = request();
    controller.dispose();
    service.respond(0, 10);
    await result;
    expect(fields.first.text, isEmpty);
  });

  test('an interrupted pricing request releases loading state', () async {
    final result = request();
    service.pending.single.completeError(StateError('interrupted'));
    await expectLater(result, throwsStateError);
    expect(controller.pricingLoading, isFalse);
    controller.dispose();
  });
}
