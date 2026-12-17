import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/product_editor_image_loader.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';

class _ImageService extends Fake implements AddProductServiceInterface {
  final List<String> requested = [];
  final Map<String, List<Completer<ApiResponse>>> pending = {};

  @override
  Future<dynamic> getProductImage(String id) {
    requested.add(id);
    final completer = Completer<ApiResponse>();
    pending.putIfAbsent(id, () => []).add(completer);
    return completer.future;
  }

  Completer<ApiResponse> latest(String id) => pending[id]!.last;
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

class _EditorHost extends StatefulWidget {
  const _EditorHost({
    super.key,
    required this.productId,
    required this.loader,
  });
  final int? productId;
  final ProductEditorImageLoader loader;

  @override
  State<_EditorHost> createState() => _EditorHostState();
}

class _EditorHostState extends State<_EditorHost> {
  @override
  void initState() {
    super.initState();
    _attach();
    widget.loader.loadForProduct(widget.productId);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attach();
  }

  void _attach() {
    widget.loader.attach(
      controller: Provider.of<AddProductImageController>(context, listen: false),
      isMounted: () => mounted,
    );
  }

  @override
  void didUpdateWidget(covariant _EditorHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId) {
      widget.loader.loadForProduct(widget.productId, notify: false);
    }
  }

  @override
  void dispose() {
    widget.loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

Widget _root(AddProductImageController controller, Widget child) =>
    ChangeNotifierProvider<AddProductImageController>.value(
      value: controller,
      child: MaterialApp(home: child),
    );

void main() {
  test('stale product image response cannot replace the newer product',
      () async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);

    final firstLoad = controller.getProductImage('1');
    final secondLoad = controller.getProductImage('2');
    service.latest('2').complete(_imagesResponse('new'));
    await secondLoad;
    expect(controller.imagesWithoutColor, ['/images/new.png']);
    expect(controller.isLoading, isFalse);

    service.latest('1').complete(_imagesResponse('old'));
    await firstLoad;
    expect(controller.imagesWithoutColor, ['/images/new.png']);
    expect(controller.productImagesModel?.imagesStorage?.single.imageName,
        'new.png');
  });

  test('invalidating pending image work releases loading state', () async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);
    final load = controller.getProductImage('5');
    expect(controller.isLoading, isTrue);
    controller.invalidatePendingProductImageRequests();
    expect(controller.isLoading, isFalse);
    expect(notifications, 2);
    service.latest('5').complete(_imagesResponse('stale'));
    await load;
    expect(controller.imagesWithoutColor, isEmpty);
    expect(controller.productImagesModel, isNull);
    expect(notifications, 2);
  });

  testWidgets('A to B to A switches visible images and drops stale responses',
      (tester) async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    final loader = ProductEditorImageLoader();
    await tester.pumpWidget(_root(
        controller, _EditorHost(productId: 1, loader: loader)));
    await tester.pump(const Duration(milliseconds: 850));
    expect(service.requested, ['1']);

    await tester.pumpWidget(_root(
        controller, _EditorHost(productId: 2, loader: loader)));
    await tester.pump(const Duration(milliseconds: 850));
    expect(service.requested, ['1', '2']);
    service.latest('1').complete(_imagesResponse('a-old'));
    await tester.pump();
    expect(controller.imagesWithoutColor, isEmpty);
    expect(controller.isLoading, isTrue);
    service.latest('2').complete(_imagesResponse('b'));
    await tester.pump();
    expect(controller.imagesWithoutColor, ['/images/b.png']);
    expect(controller.isLoading, isFalse);

    await tester.pumpWidget(_root(
        controller, _EditorHost(productId: 1, loader: loader)));
    await tester.pump(const Duration(milliseconds: 850));
    service.latest('1').complete(_imagesResponse('a-new'));
    await tester.pump();
    expect(controller.imagesWithoutColor, ['/images/a-new.png']);
    expect(service.requested, ['1', '2', '1']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('disposal before timer fires sends no late request',
      (tester) async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    final loader = ProductEditorImageLoader();
    await tester.pumpWidget(_root(
        controller, _EditorHost(productId: 5, loader: loader)));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1000));
    expect(service.requested, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disposal during request drops response and releases loading',
      (tester) async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);
    final loader = ProductEditorImageLoader();
    await tester.pumpWidget(_root(
        controller, _EditorHost(productId: 5, loader: loader)));
    await tester.pump(const Duration(milliseconds: 850));
    expect(controller.isLoading, isTrue);
    expect(notifications, 1);
    await tester.pumpWidget(const SizedBox());
    expect(controller.isLoading, isFalse);
    expect(notifications, 1);
    service.latest('5').complete(_imagesResponse('old'));
    await tester.pump();
    expect(controller.imagesWithoutColor, isEmpty);
    expect(notifications, 1);
    await tester.pump(const Duration(milliseconds: 900));
    expect(service.requested, ['5']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed request clears loading and notifies listeners',
      (tester) async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);
    final loader = ProductEditorImageLoader();
    await tester.pumpWidget(_root(
        controller, _EditorHost(productId: 7, loader: loader)));
    await tester.pump(const Duration(milliseconds: 850));
    service.latest('7').complete(ApiResponse.withError('network failed'));
    await tester.pump();
    expect(controller.isLoading, isFalse);
    expect(controller.imagesWithoutColor, isEmpty);
    expect(notifications, 2);
    await tester.pump(const Duration(milliseconds: 900));
    expect(service.requested, ['7']);
  });

  testWidgets('closing one editor does not cancel another editor request',
      (tester) async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    final loaderA = ProductEditorImageLoader();
    final loaderB = ProductEditorImageLoader();
    Widget tree({required bool showA}) => _root(
          controller,
          Column(children: [
            if (showA)
              _EditorHost(key: const ValueKey('A'), productId: 5, loader: loaderA),
            _EditorHost(key: const ValueKey('B'), productId: 6, loader: loaderB),
          ]),
        );
    await tester.pumpWidget(tree(showA: true));
    await tester.pump(const Duration(milliseconds: 850));
    expect(service.requested, ['5', '6']);
    expect(controller.isLoading, isTrue);

    // Editor A closes after editor B started. B's work must remain active.
    await tester.pumpWidget(tree(showA: false));
    expect(controller.isLoading, isTrue);
    service.latest('5').complete(_imagesResponse('a-late'));
    await tester.pump();
    expect(controller.imagesWithoutColor, isEmpty);
    expect(controller.isLoading, isTrue);
    service.latest('6').complete(_imagesResponse('b'));
    await tester.pump();
    expect(controller.imagesWithoutColor, ['/images/b.png']);
    expect(controller.isLoading, isFalse);
    await tester.pump(const Duration(milliseconds: 900));
    expect(service.requested, ['5', '6']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no-product creation schedules no image request',
      (tester) async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    final loader = ProductEditorImageLoader();
    await tester.pumpWidget(
        _root(controller, _EditorHost(productId: null, loader: loader)));
    await tester.pump(const Duration(milliseconds: 950));
    expect(service.requested, isEmpty);
    expect(controller.isLoading, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('switching from a product to no-product cancels pending work',
      (tester) async {
    final service = _ImageService();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    final loader = ProductEditorImageLoader();
    await tester.pumpWidget(_root(
        controller, _EditorHost(productId: 8, loader: loader)));
    await tester.pump(const Duration(milliseconds: 850));
    expect(service.requested, ['8']);
    await tester.pumpWidget(
        _root(controller, _EditorHost(productId: null, loader: loader)));
    await tester.pump(const Duration(milliseconds: 900));
    expect(service.requested, ['8']);
    expect(controller.isLoading, isFalse);
    service.latest('8').complete(_imagesResponse('late'));
    await tester.pump();
    expect(controller.imagesWithoutColor, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
