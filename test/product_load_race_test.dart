import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/category_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/product_service_interface.dart';

class _CategoryService extends Fake implements CategoryServiceInterface {
  final List<Completer<ApiResponse>> requests = [];
  @override
  Future<dynamic> getCategoryList(String languageCode) {
    final completer = Completer<ApiResponse>();
    requests.add(completer);
    return completer.future;
  }
}

class _ProductService extends Fake implements ProductServiceInterface {
  final List<Completer<ApiResponse>> requests = [];
  @override
  Future<dynamic> getBrandList(String languageCode) {
    final completer = Completer<ApiResponse>();
    requests.add(completer);
    return completer.future;
  }
}

ApiResponse _ok(List<Map<String, dynamic>> data) => ApiResponse.withSuccess(
      Response(
        requestOptions: RequestOptions(path: '/fixture'),
        statusCode: 200,
        data: data,
      ),
    );

void main() {
  testWidgets('stale category response cannot replace a newer load',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final context = tester.element(find.byType(SizedBox));
    final service = _CategoryService();
    final controller = CategoryController(categoryServiceInterface: service);
    addTearDown(controller.dispose);

    final first = controller.getCategoryList(context, null, 'ar');
    final second = controller.getCategoryList(context, null, 'ar');
    service.requests[1].complete(_ok([
      {'id': 2, 'name': 'Second'}
    ]));
    await second;
    service.requests[0].complete(_ok([
      {'id': 1, 'name': 'First'}
    ]));
    await first;
    expect(controller.categoryList!.single.name, 'Second');
    expect(controller.categoryList!.single.id, 2);
  });

  testWidgets('stale brand response cannot replace a newer load',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final context = tester.element(find.byType(SizedBox));
    final service = _ProductService();
    final controller =
        ProductController(productServiceInterface: service);
    addTearDown(controller.dispose);

    var notifications = 0;
    controller.addListener(() => notifications++);
    final first = controller.getBrandList(context, 'ar');
    final second = controller.getBrandList(context, 'ar');
    service.requests[1].complete(_ok([
      {'id': 2, 'name': 'Second'}
    ]));
    await second;
    final afterSecond = notifications;
    service.requests[0].complete(_ok([
      {'id': 1, 'name': 'First'}
    ]));
    await first;
    expect(controller.brandList!.single.name, 'Second');
    expect(controller.brandList!.single.id, 2);
    expect(notifications, afterSecond);
  });
}
