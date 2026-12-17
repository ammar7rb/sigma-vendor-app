import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attribute_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/edt_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart' as cfg;
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

class _Service extends Fake implements AddProductServiceInterface {
  final Map<int, Completer<ApiResponse>> edits = {};
  final List<Completer<ApiResponse>> uploads = [];

  @override
  Future<dynamic> getEditProduct(int? id) {
    final completer = Completer<ApiResponse>();
    edits[id!] = completer;
    return completer.future;
  }

  @override
  Future<dynamic> addImage(BuildContext c, ImageModel m, bool b) {
    final completer = Completer<ApiResponse>();
    uploads.add(completer);
    return completer.future;
  }
}

class _Splash extends Fake with ChangeNotifier implements SplashController {
  @override
  cfg.ConfigModel get configModel =>
      cfg.ConfigModel(languageList: [cfg.Language(code: 'ar')]);
}

class _Digital extends Fake with ChangeNotifier implements DigitalProductController {
  @override
  void initDigitalProductVariation(EditProductModel product) {}
}

class _Attribute extends Fake implements AttributeModel {
  @override
  bool get active => false;
}

ApiResponse _ok(Map<String, dynamic> data) => ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/fixture'),
      statusCode: 200,
      data: data,
    ));

void main() {
  testWidgets('late edit success and failure cannot replace newer product form',
      (tester) async {
    final service = _Service();
    final controller = AddProductController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider<AddProductController>.value(value: controller),
      ChangeNotifierProvider<SplashController>.value(value: _Splash()),
      ChangeNotifierProvider<DigitalProductController>.value(value: _Digital()),
    ], child: MaterialApp(navigatorKey: navigatorKey, home: const Scaffold())));
    final context = navigatorKey.currentContext!;

    final oldLoad = controller.getEditProduct(context, 5, owner: 'editor-a');
    final newLoad = controller.getEditProduct(context, 6, owner: 'editor-b');
    service.edits[6]!.complete(_ok({
      'id': 6,
      'name': 'New product',
      'details': 'New description',
      'translations': [],
    }));
    await newLoad;
    expect(controller.titleControllerList.first.text, 'New product');
    expect(controller.descriptionControllerList.first.text, 'New description');
    service.edits[5]!.complete(_ok({
      'id': 5,
      'name': 'Old product',
      'details': 'Old description',
      'translations': [],
    }));
    await oldLoad;
    expect(controller.titleControllerList.first.text, 'New product');
    expect(controller.descriptionControllerList.first.text, 'New description');

    final failing = controller.getEditProduct(context, 7, owner: 'editor-c');
    final latest = controller.getEditProduct(context, 8, owner: 'editor-d');
    service.edits[8]!.complete(_ok({
      'id': 8,
      'name': 'Latest product',
      'details': 'Latest description',
      'translations': [],
    }));
    await latest;
    service.edits[7]!.complete(ApiResponse.withError('offline'));
    await failing;
    expect(controller.titleControllerList.first.text, 'Latest product');
    expect(controller.editProduct?.id, 8);

    controller.invalidatePendingEditProductRequest(owner: 'editor-a');
    expect(controller.titleControllerList.first.text, 'Latest product');
  });

  testWidgets('create mode and old editor invalidation preserve newer edit data',
      (tester) async {
    final service = _Service();
    final controller = AddProductController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider<AddProductController>.value(value: controller),
      ChangeNotifierProvider<SplashController>.value(value: _Splash()),
      ChangeNotifierProvider<DigitalProductController>.value(value: _Digital()),
    ], child: MaterialApp(navigatorKey: navigatorKey, home: const Scaffold())));
    final context = navigatorKey.currentContext!;

    final pending = controller.getEditProduct(context, 9, owner: 'editor-a');
    controller.invalidatePendingEditProductRequest(owner: 'editor-a');
    expect(controller.editProduct, isNull);
    service.edits[9]!.complete(_ok({
      'id': 9,
      'name': 'Create-mode leak',
      'details': 'Should not apply',
      'translations': [],
    }));
    await pending;
    expect(controller.editProduct, isNull);
    expect(controller.titleControllerList, isEmpty);

    final newer = controller.getEditProduct(context, 10, owner: 'editor-b');
    controller.invalidatePendingEditProductRequest(owner: 'editor-a');
    service.edits[10]!.complete(_ok({
      'id': 10,
      'name': 'Editor B product',
      'details': 'B details',
      'translations': [],
    }));
    await newer;
    expect(controller.editProduct?.id, 10);
    expect(controller.titleControllerList.first.text, 'Editor B product');
  });

  testWidgets('concurrent uploads keep busy until both settle independently',
      (tester) async {
    final service = _Service();
    final images = AddProductImageController(shopServiceInterface: service);
    final variation = VariationController(addProductServiceInterface: service);
    variation.attributeList!.add(_Attribute());
    addTearDown(images.dispose);
    addTearDown(variation.dispose);
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider<AddProductImageController>.value(value: images),
      ChangeNotifierProvider<VariationController>.value(value: variation),
    ], child: MaterialApp(navigatorKey: navigatorKey, home: const Scaffold())));
    final context = navigatorKey.currentContext!;

    final first = images.addProductImage(context, ImageModel(), (_, __, ___, ____) {});
    final second = images.addProductImage(context, ImageModel(), (_, __, ___, ____) {});
    expect(images.isLoading, isTrue);
    service.uploads[1].complete(_ok({'image_name': 'second.png', 'type': 'thumbnail'}));
    await second;
    expect(images.isLoading, isTrue);
    service.uploads[0].complete(_ok({'image_name': 'first.png', 'type': 'thumbnail'}));
    await first;
    expect(images.isLoading, isFalse);

    final failing = images.addProductImage(context, ImageModel(), (_, __, ___, ____) {});
    expect(images.isLoading, isTrue);
    service.uploads[2].complete(ApiResponse.withError('failed'));
    await failing;
    expect(images.isLoading, isFalse);
  });
}
