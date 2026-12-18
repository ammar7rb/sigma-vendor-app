import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/product_details/controllers/product_details_controller.dart';
import 'package:sixvalley_vendor_app/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale);
  @override
  String? translate(String? key) => key;
}

class _TestLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _TestLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_TestLabels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final int _statusCode;
  _FakeHttpClientResponse(this._statusCode);

  @override
  int get statusCode => _statusCode;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return const Stream<List<int>>.empty().listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ApiResponse _productResponse(int id, String name) => ApiResponse.withSuccess(
      Response(
        requestOptions: RequestOptions(path: '/product-details/$id'),
        statusCode: 200,
        data: {
          'id': id,
          'name': name,
          'product_type': 'physical',
          'unit_price': 120.0,
          'purchase_price': 80.0,
          'discount': 0.0,
          'current_stock': 9,
          'status': 1,
          'request_status': 1,
          'details': '<p>Description</p>',
          'average_review': '0',
        },
      ),
    );

class _ProductDetailsServiceFake implements ProductDetailsServiceInterface {
  final List<int?> requestedIds = [];
  Completer<ApiResponse>? pending;
  ApiResponse? detailsResponse;
  HttpClientResponse? downloadResponse;
  final List<String> downloadUrls = [];

  @override
  Future<dynamic> getProductDetails(int? productId) {
    requestedIds.add(productId);
    if (pending != null) return pending!.future;
    return Future.value(detailsResponse ?? _productResponse(5, 'Paracetamol'));
  }

  @override
  Future<HttpClientResponse> previewDownload(String url) async {
    downloadUrls.add(url);
    return downloadResponse!;
  }
}

Future<void> _pumpHost(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _TestLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const Scaffold(body: Text('PreviewPage')),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  test('getProductDetails sets loading, loads the product and notifies',
      () async {
    final service = _ProductDetailsServiceFake()
      ..pending = Completer<ApiResponse>();
    final controller =
        ProductDetailsController(productDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    final pending = controller.getProductDetails(5);
    expect(controller.isLoading, isTrue);
    expect(service.requestedIds, [5]);
    service.pending!.complete(_productResponse(5, 'Paracetamol'));
    await pending;

    expect(controller.isLoading, isFalse);
    expect(controller.productDetails?.id, 5);
    expect(controller.productDetails?.name, 'Paracetamol');
    expect(notifications, 1);
  });

  test('getProductDetails reports API failure and clears loading', () async {
    final service = _ProductDetailsServiceFake()
      ..detailsResponse = ApiResponse.withError('failed');
    final controller =
        ProductDetailsController(productDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getProductDetails(9);

    expect(controller.isLoading, isFalse);
    expect(controller.productDetails, isNull);
    expect(notifications, 1);
  });

  test('updateVisibleProductDescription keeps short text and notifies', () {
    final controller = ProductDetailsController(
        productDetailsServiceInterface: _ProductDetailsServiceFake());
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.updateVisibleProductDescription(
        'short description',
        isUpdate: false);
    expect(controller.visibleProductDescription, 'short description');
    expect(notifications, 0);

    controller.updateVisibleProductDescription('short description');
    expect(controller.visibleProductDescription, 'short description');
    expect(notifications, 1);
  });

  test('updateVisibleProductDescription toggles long text show more/less', () {
    final controller = ProductDetailsController(
        productDetailsServiceInterface: _ProductDetailsServiceFake());
    addTearDown(controller.dispose);
    final description = 'A' * 305;
    const showMore =
        ' <span style="color: cornflowerblue;  font-size: 12px;"> ... Show more</span>';
    const showLess =
        ' <span style="color: cornflowerblue; font-size: 12px;"> Show less</span>';

    controller.updateVisibleProductDescription(description,
        isInitialize: true, isUpdate: false);
    expect(controller.visibleProductDescription,
        '${description.substring(0, 300)}$showMore');

    controller.updateVisibleProductDescription(description);
    expect(controller.visibleProductDescription,
        '${description.trim()}$showLess');

    controller.updateVisibleProductDescription(description);
    expect(controller.visibleProductDescription,
        '${description.substring(0, 300)}$showMore');

    controller.updateVisibleProductDescription(description,
        isInitialize: true, isUpdate: false);
    expect(controller.visibleProductDescription,
        '${description.substring(0, 300)}$showMore');
  });

  testWidgets(
      'previewDownload iOS failure stops loading, shows error and pops route',
      (tester) async {
    const permissionChannel =
        MethodChannel('flutter.baseflow.com/permissions/methods');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, (call) async {
      if (call.method == 'checkPermissionStatus') return 1;
      if (call.method == 'requestPermissions') return {15: 1};
      return 1;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, null));

    await _pumpHost(tester);
    var popped = false;
    Navigator.of(navigatorKey.currentContext!).push(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Second'))),
    ).then((_) => popped = true);
    await tester.pumpAndSettle();

    final service = _ProductDetailsServiceFake()
      ..downloadResponse = _FakeHttpClientResponse(404);
    final controller =
        ProductDetailsController(productDetailsServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.previewDownload(
      url: 'https://example.test/file.pdf',
      fileName: 'file.pdf',
      isIos: true,
    );
    await tester.pumpAndSettle();

    expect(service.downloadUrls, ['https://example.test/file.pdf']);
    expect(controller.isDownloadLoading, isFalse);
    expect(popped, isTrue);
    expect(find.text('product_download_failed'), findsOneWidget);
    expect(notifications, greaterThanOrEqualTo(2));
  });
}
