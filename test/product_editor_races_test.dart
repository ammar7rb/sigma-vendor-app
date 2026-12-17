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
  Future<ApiResponse> Function(String id)? imageResponder;
  Future<ApiResponse> Function(String language)? attributeResponder;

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

  @override
  Future<dynamic> getProductImage(String id) {
    return imageResponder!(id);
  }

  @override
  Future<dynamic> getAttributeList(String language) {
    return attributeResponder!(language);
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

ApiResponse _ok(dynamic data) => ApiResponse.withSuccess(Response(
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

  testWidgets('edit states distinguish loading, failure and retry success',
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

    final load = controller.getEditProduct(context, 6, owner: 'a');
    expect(controller.editProductState, EditProductLoadState.loading);
    service.edits[6]!.complete(ApiResponse.withError('offline'));
    await load;
    expect(controller.editProductState, EditProductLoadState.failure);
    expect(controller.editProductError, isNotEmpty);

    final retry = controller.getEditProduct(context, 6, owner: 'a');
    service.edits[6]!.complete(ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: 404,
        data: {'message': 'not found'})));
    await retry;
    expect(controller.editProductState, EditProductLoadState.failure);

    final invalid = controller.getEditProduct(context, 6, owner: 'a');
    service.edits[6]!.complete(_ok({'id': 6, 'name': 123, 'translations': 'bad'}));
    await invalid;
    expect(controller.editProductState, EditProductLoadState.failure);
    expect(controller.editProduct, isNull);
    expect(controller.titleControllerList, isEmpty);

    final success = controller.getEditProduct(context, 6, owner: 'a');
    service.edits[6]!.complete(_ok({
      'id': 6,
      'name': 'Recovered',
      'details': 'Recovered details',
      'translations': [],
    }));
    await success;
    expect(controller.editProductState, EditProductLoadState.success);
    expect(controller.editProductError, isNull);
    expect(controller.titleControllerList.first.text, 'Recovered');
    expect(controller.descriptionControllerList.first.text, 'Recovered details');
  });

  testWidgets('image malformed payload preserves same product and clears on switch',
      (tester) async {
    final service = _Service();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    service.imageResponder = (id) async => _ok({
          'images': [
            {'image_name': '$id.png', 'storage': 'public'}
          ],
          'images_full_url': [
            {'key': '$id.png', 'path': '/images/$id.png', 'status': 200}
          ],
          'color_images_full_url': [],
        });
    await controller.getProductImage('5');
    expect(controller.imagesWithoutColor, ['/images/5.png']);
    expect(controller.isLoading, isFalse);

    // Same-product malformed or empty-object refresh preserves confirmed data.
    service.imageResponder = (id) async => ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: 200,
        data: 'malformed'));
    await controller.getProductImage('5');
    expect(controller.isLoading, isFalse);
    expect(controller.imagesWithoutColor, ['/images/5.png']);

    service.imageResponder = (id) async => _ok(<String, dynamic>{});
    await controller.getProductImage('5');
    expect(controller.isLoading, isFalse);
    expect(controller.imagesWithoutColor, ['/images/5.png']);

    // Switching to another product with malformed data never retains product 5.
    service.imageResponder = (id) async => ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: 200,
        data: 'malformed'));
    await controller.getProductImage('6');
    expect(controller.isLoading, isFalse);
    expect(controller.imagesWithoutColor, isEmpty);

    // Valid explicit empty gallery for product 6 succeeds cleanly.
    service.imageResponder = (id) async => _ok({
          'images': [],
          'images_full_url': [],
          'color_images_full_url': [],
        });
    await controller.getProductImage('6');
    expect(controller.isLoading, isFalse);
    expect(controller.imagesWithoutColor, isEmpty);
    expect(controller.loadedProductImageId, '6');

    service.imageResponder = (id) async => _ok({
          'images': [
            {'image_name': '$id.png', 'storage': 'public'}
          ],
          'images_full_url': [
            {'key': '$id.png', 'path': '/images/$id.png', 'status': 200}
          ],
          'color_images_full_url': [],
        });
    await controller.getProductImage('6');
    expect(controller.imagesWithoutColor, ['/images/6.png']);
  });

  testWidgets('late upload for old product cannot mutate newer product state',
      (tester) async {
    final service = _Service();
    final images = AddProductImageController(shopServiceInterface: service);
    final variation = VariationController(addProductServiceInterface: service);
    variation.attributeList!.add(_Attribute());
    addTearDown(images.dispose);
    addTearDown(variation.dispose);
    service.imageResponder = (id) async => _ok({
          'images': [],
          'images_full_url': [],
          'color_images_full_url': [],
        });
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider<AddProductImageController>.value(value: images),
      ChangeNotifierProvider<VariationController>.value(value: variation),
    ], child: MaterialApp(navigatorKey: navigatorKey, home: const Scaffold())));
    final context = navigatorKey.currentContext!;
    await images.getProductImage('5');
    final upload = images.addProductImage(context, ImageModel(), (_, __, ___, ____) {},
        productId: 5);
    await images.getProductImage('6');
    service.uploads.single.complete(_ok({
      'image_name': 'old-5.png',
      'type': 'product',
      'storage': 'public',
    }));
    expect(await upload, isFalse);
    expect(images.productReturnImageList, isEmpty);
    expect(images.isLoading, isFalse);

    service.uploads.clear();
    final malformed = images.addProductImage(context, ImageModel(), (_, __, ___, ____) {});
    service.uploads.single.complete(ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: 200,
        data: 'bad-image-response')));
    expect(await malformed, isFalse);
    expect(images.isLoading, isFalse);
  });

  testWidgets('malformed attribute entries fail safely and retry succeeds',
      (tester) async {
    final service = _Service();
    final images = AddProductImageController(shopServiceInterface: service);
    final edit = AddProductController(shopServiceInterface: service);
    final variation = VariationController(addProductServiceInterface: service);
    addTearDown(images.dispose);
    addTearDown(edit.dispose);
    addTearDown(variation.dispose);
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider<AddProductImageController>.value(value: images),
      ChangeNotifierProvider<AddProductController>.value(value: edit),
      ChangeNotifierProvider<VariationController>.value(value: variation),
    ], child: MaterialApp(navigatorKey: navigatorKey, home: const Scaffold())));
    final context = navigatorKey.currentContext!;
    service.attributeResponder = (_) async => _ok([{}]);
    await variation.getAttributeList(context, null, 'ar');
    expect(variation.isLoading, isFalse);
    expect(variation.hasAttributeLoadError, isTrue);
    expect(variation.attributeList ?? [], isEmpty);

    service.attributeResponder = (_) async => _ok([
          {'id': 7, 'name': 'Size'}
        ]);
    await variation.getAttributeList(context, null, 'ar');
    expect(variation.isLoading, isFalse);
    expect(variation.hasAttributeLoadError, isFalse);
    expect(variation.attributeList!.last.attribute.id, 7);
    expect(variation.attributeList!.last.attribute.name, 'Size');
  });
}
