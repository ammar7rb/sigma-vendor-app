import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/product_image_load_scheduler.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';

class _EditorHost extends StatefulWidget {
  const _EditorHost({required this.productId, required this.onLoad});
  final int productId;
  final void Function(int id) onLoad;
  @override
  State<_EditorHost> createState() => _EditorHostState();
}

class _EditorHostState extends State<_EditorHost> {
  final ProductImageLoadScheduler scheduler = ProductImageLoadScheduler();

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant _EditorHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId) _schedule();
  }

  void _schedule() {
    final id = widget.productId;
    scheduler.schedule(
        productId: id,
        delay: const Duration(milliseconds: 800),
        isActive: () => mounted && widget.productId == id,
        load: (productId) async => widget.onLoad(productId));
  }

  @override
  void dispose() {
    scheduler.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class _ImageService extends Fake implements AddProductServiceInterface {
  final Map<String, Completer<ApiResponse>> pending = {};

  @override
  Future<dynamic> getProductImage(String id) {
    final completer = Completer<ApiResponse>();
    pending[id] = completer;
    return completer.future;
  }
}

ApiResponse _imagesResponse(String key) {
  return ApiResponse.withSuccess(Response(
    requestOptions: RequestOptions(path: '/product-images'),
    statusCode: 200,
    data: {
      'images': [
        {'image_name': '$key.png', 'storage': 'public'}
      ],
      'images_full_url': [
        {'key': '$key.png', 'path': '/images/$key.png', 'status': 200}
      ],
      'color_images_full_url': [],
    },
  ));
}

void main() {
  test('stale product image response cannot replace the newer product',
      () async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);

    final firstLoad = controller.getProductImage('1');
    final secondLoad = controller.getProductImage('2');
    service.pending['2']!.complete(_imagesResponse('new'));
    await secondLoad;
    expect(controller.imagesWithoutColor, ['/images/new.png']);
    expect(controller.isLoading, isFalse);

    service.pending['1']!.complete(_imagesResponse('old'));
    await firstLoad;
    expect(controller.imagesWithoutColor, ['/images/new.png']);
    expect(controller.productImagesModel?.imagesStorage?.single.imageName,
        'new.png');
  });

  testWidgets('disposing the editor cancels the pending image timer',
      (tester) async {
    final loads = <int>[];
    await tester.pumpWidget(MaterialApp(
        home: _EditorHost(productId: 4, onLoad: loads.add)));
    expect(find.byType(_EditorHost), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump(const Duration(milliseconds: 850));
    expect(loads, isEmpty);
  });

  testWidgets('rapid product switching only loads the latest product',
      (tester) async {
    final loads = <int>[];
    await tester.pumpWidget(MaterialApp(
        home: _EditorHost(productId: 4, onLoad: loads.add)));
    await tester.pumpWidget(MaterialApp(
        home: _EditorHost(productId: 9, onLoad: loads.add)));
    await tester.pump(const Duration(milliseconds: 850));
    expect(loads, [9]);
  });

  test('invalidating pending image work drops the in-flight response',
      () async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);
    final load = controller.getProductImage('5');
    controller.invalidatePendingProductImageRequests();
    service.pending['5']!.complete(_imagesResponse('stale'));
    await load;
    expect(controller.imagesWithoutColor, isEmpty);
    expect(controller.productImagesModel, isNull);
    expect(notifications, 1);
  });
}
