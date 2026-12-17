import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/add_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/repository/add_product_repository.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  _FakeSplash(this.brandSetting);
  final String brandSetting;

  @override
  ConfigModel get configModel => ConfigModel(brandSetting: brandSetting);
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  @override
  String getUserToken() => 'vendor-token';
}

Future<void> _pumpHarness(WidgetTester tester,
    {String brandSetting = '1'}) async {
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(
          value: _FakeSplash(brandSetting)),
      ChangeNotifierProvider<AuthController>.value(value: _FakeAuth()),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      home: const Scaffold(body: SizedBox()),
    ),
  ));
  await tester.pump();
}

DioClient _capturingClient(void Function(RequestOptions options) onRequest) {
  final dio = Dio();
  dio.interceptors.insert(0, InterceptorsWrapper(onRequest: (request, handler) {
    onRequest(request);
    handler.resolve(Response(
      requestOptions: request,
      statusCode: 200,
      data: {'ok': true},
    ));
  }));
  return DioClient('https://example.com', dio,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: _prefs);
}

late SharedPreferences _prefs;

Product _physicalProduct({
  int? id = 9,
  List<CategoryIds>? categoryIds,
  bool? noExpiry,
}) {
  return Product(
    id: id,
    name: 'Gloves',
    productType: 'physical',
    categoryIds: categoryIds ??
        [
          CategoryIds(id: '10', position: 0),
          CategoryIds(id: '20', position: 1),
        ],
    unit: 'box',
    brandId: 5,
    unitPrice: 120.0,
    discount: 10.0,
    discountType: 'percent',
    taxIds: [1, 2],
    taxModel: 'exclude',
    metaTitle: 'Meta title',
    metaDescription: 'Meta description',
    currentStock: 15,
    shippingCost: 20.0,
    multiplyWithQuantity: 1,
    code: 'SKU-1',
    minimumOrderQty: 2,
    digitalProductType: 'ready',
    digitalFileReady: 'ready-file',
    saleUnitType: 'piece',
    piecesPerUnit: 3,
    length: 10.0,
    width: null,
    height: 0.0,
    dimensionUnit: '',
    weight: 2.5,
    weightUnit: '   ',
    productionDate: '2026-01-01',
    expiryDate: '2028-01-01',
    metaSeoInfo: MetaSeoInfo(
      metaIndex: '1',
      metaNoFollow: '0',
      metaNoImageIndex: '0',
      metaNoArchive: '1',
      metaNoSnippet: '1',
      metaMaxSnippet: '2',
      metaMaxSnippetValue: '50',
      metaMaxVideoPreview: '3',
      metaMaxVideoPreviewValue: '10',
      metaMaxImagePreview: '4',
      metaMaxImagePreviewValue: '20',
    ),
  )..noProductionExpiryDates = noExpiry ?? false;
}

AddProductModel _addProductModel() {
  return AddProductModel(
    titleList: ['Title EN', 'Title AR'],
    descriptionList: ['Desc EN', 'Desc AR'],
    languageList: ['en', 'ar'],
    colorCodeList: ['#FF0000', '#0000FF'],
    videoUrl: 'https://video',
    brandName: 'Sigma Brand',
  )
    ..slotId = 7
    ..slotReservationToken = 'slot-token';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
  });

  testWidgets('addImage uploads multipart fields with bearer token and returns body',
      (tester) async {
    await _pumpHarness(tester);
    late http.Request captured;
    ApiResponse? result;
    await tester.runAsync(() async {
      final repository = AddProductRepository(dioClient: null);
      result = await http.runWithClient(
        () => repository.addImage(
          navigatorKey.currentContext!,
          ImageModel(type: 'product', color: '#FF0000'),
          true,
        ),
        () => MockClient((request) async {
          captured = request;
          return http.Response('{"key":"products/img.png"}', 200,
              reasonPhrase: 'OK');
        }),
      );
    });
    expect(captured.method, 'POST');
    expect(
        captured.url.toString(),
        '${AppConstants.baseUrl}${AppConstants.uploadProductImageUri}');
    expect(captured.headers['Authorization'], 'Bearer vendor-token');
    expect(captured.body, contains('name="type"\r\n\r\nproduct'));
    expect(captured.body, contains('name="color"\r\n\r\n#FF0000'));
    expect(captured.body, contains('name="colors_active"\r\n\r\ntrue'));
    expect(result!.error, isNull);
    expect(result!.response!.statusCode, 200);
    expect(result!.response!.statusMessage, 'OK');
    expect(result!.response!.data, '{"key":"products/img.png"}');
  });

  testWidgets('addProduct builds physical add payload and uses token header',
      (tester) async {
    await _pumpHarness(tester);
    late RequestOptions captured;
    final client = _capturingClient((options) => captured = options);
    addTearDown(() => client.dio!.close(force: true));
    final repository = AddProductRepository(dioClient: client);
    final product = _physicalProduct();
    final addProduct = _addProductModel();

    ApiResponse? result;
    await tester.runAsync(() async {
      result = await repository.addProduct(
        product,
        addProduct,
        {'attribute_ids': [1, 2]},
        [
          {'image_name': 'a.jpg', 'color': null},
          {'image_name': ''},
          {'image_name': null},
          {'image_name': 'b.png', 'color': 'Red'},
        ],
        'thumb.jpg',
        'meta.jpg',
        true,
        true,
        [
          ColorImage(
              color: 'Red',
              imageName: ImageFullUrl(key: 'img-red', path: 'p'),
              storage: null),
          ColorImage(color: 'Blue', imageName: ImageFullUrl(key: 'null')),
          ColorImage(color: 'Green', imageName: ImageFullUrl(key: '')),
          ColorImage(color: 'Dark', imageName: null),
        ],
        ['tag1', null],
        'ready-override',
        null,
        false,
        'direct-token',
      );
    });

    expect(result!.error, isNull);
    expect(result!.response!.statusCode, 200);
    expect(captured.path, AppConstants.addProductUri);
    expect(captured.headers['Authorization'], 'Bearer direct-token');
    expect(captured.headers['Accept'], 'application/json');
    expect(captured.headers['Content-Type'],
        'application/json; charset=UTF-8');
    final data = captured.data as Map<String, dynamic>;
    expect(data['name'], jsonEncode(['Title EN', 'Title AR']));
    expect(data['description'], jsonEncode(['Desc EN', 'Desc AR']));
    expect(data['unit_price'], 120.0);
    expect(data['discount'], 10.0);
    expect(data['discount_type'], 'percent');
    expect(data['tax_ids'], jsonEncode([1, 2]));
    expect(data['tax_model'], 'exclude');
    expect(data['category_id'], '10');
    expect(data['sub_category_id'], '20');
    expect(data['unit'], 'box');
    expect(data['brand_id'], 5);
    expect(data['brand_name'], 'Sigma Brand');
    expect(data['meta_title'], 'Meta title');
    expect(data['meta_description'], 'Meta description');
    expect(data['lang'], jsonEncode(['en', 'ar']));
    expect(data['colors'], jsonEncode(['#FF0000', '#0000FF']));
    expect(
        data['images'],
        jsonEncode([
          {'image_name': 'a.jpg', 'color': null},
          {'image_name': 'b.png', 'color': 'Red'},
        ]));
    expect(data['thumbnail'], 'thumb.jpg');
    expect(data['colors_active'], true);
    expect(data['video_url'], 'https://video');
    expect(data['meta_image'], 'meta.jpg');
    expect(data['current_stock'], 15);
    expect(data['shipping_cost'], 20.0);
    expect(data['multiply_qty'], 1);
    expect(data['code'], 'SKU-1');
    expect(data['minimum_order_qty'], 2);
    expect(data['product_type'], 'physical');
    expect(data['digital_product_type'], 'ready');
    expect(data['digital_file_ready'], 'ready-override');
    expect(data['tags'], jsonEncode(['tag1', null]));
    expect(data['publishing_house'], jsonEncode([]));
    expect(data['authors'], jsonEncode([]));
    expect(data['sale_unit_type'], 'piece');
    expect(data['pieces_per_unit'], 3);
    expect(data['length'], 10.0);
    expect(data.containsKey('width'), isFalse);
    expect(data['height'], 0.0);
    expect(data.containsKey('dimension_unit'), isFalse);
    expect(data['weight'], 2.5);
    expect(data.containsKey('weight_unit'), isFalse);
    expect(data['no_production_expiry_dates'], '0');
    expect(data['production_date'], '2026-01-01');
    expect(data['expiry_date'], '2028-01-01');
    expect(data['meta_index'], '1');
    expect(data['meta_no_follow'], '0');
    expect(data['meta_no_image_index'], '0');
    expect(data['meta_no_archive'], '1');
    expect(data['meta_no_snippet'], '1');
    expect(data['meta_max_snippet'], '2');
    expect(data['meta_max_snippet_value'], '50');
    expect(data['meta_max_video_preview'], '3');
    expect(data['meta_max_video_preview_value'], '10');
    expect(data['meta_max_image_preview'], '4');
    expect(data['meta_max_image_preview_value'], '20');
    expect(data['color_image'],
        jsonEncode([
          {'color': 'Red', 'image_name': 'img-red', 'storage': 'public'}
        ]));
    expect(data['attribute_ids'], [1, 2]);
    expect(data['slot_id'], 7);
    expect(data['slot_reservation_token'], 'slot-token');
    expect(data.containsKey('_method'), isFalse);
    expect(data.containsKey('id'), isFalse);
  });

  testWidgets('addProduct omits brand without brand setting, hides optional empty measurements and clears color image',
      (tester) async {
    await _pumpHarness(tester, brandSetting: '0');
    late RequestOptions captured;
    final client = _capturingClient((options) => captured = options);
    addTearDown(() => client.dio!.close(force: true));
    final repository = AddProductRepository(dioClient: client);
    final product = _physicalProduct(noExpiry: true);
    final addProduct = _addProductModel()..colorCodeList = [];

    await tester.runAsync(() async {
      await repository.addProduct(
        product,
        addProduct,
        {},
        null,
        null,
        null,
        true,
        false,
        [
          ColorImage(color: 'Red', imageName: ImageFullUrl(key: 'img-red')),
        ],
        [],
        null,
        null,
        false,
        null,
      );
    });

    final data = captured.data as Map<String, dynamic>;
    expect(data['brand_id'], isNull);
    expect(data['images'], jsonEncode([]));
    expect(data['color_image'], jsonEncode([]));
    expect(data['no_production_expiry_dates'], '1');
    expect(data['production_date'], '');
    expect(data['expiry_date'], '');
    expect(data['digital_file_ready'], 'ready-file');
    expect(data['publishing_house'], jsonEncode([]));
    expect(data['authors'], jsonEncode([]));
    expect(data['slot_id'], 7);
    expect(data['slot_reservation_token'], 'slot-token');
  });

  testWidgets('addProduct update uses put method, id and controller token fallback',
      (tester) async {
    await _pumpHarness(tester);
    late RequestOptions captured;
    final client = _capturingClient((options) => captured = options);
    addTearDown(() => client.dio!.close(force: true));
    final repository = AddProductRepository(dioClient: client);

    await tester.runAsync(() async {
      await repository.addProduct(
        _physicalProduct(id: 44),
        _addProductModel(),
        {},
        null,
        null,
        null,
        false,
        false,
        [],
        [],
        null,
        null,
        false,
        null,
      );
    });

    expect(captured.path, '${AppConstants.updateProductUri}/44');
    expect(captured.headers['Authorization'], 'Bearer vendor-token');
    final data = captured.data as Map<String, dynamic>;
    expect(data['_method'], 'put');
    expect(data['id'], 44);
    expect(data.containsKey('slot_id'), isFalse);
  });

  testWidgets('addProduct wires media uploads through multipart post',
      (tester) async {
    await _pumpHarness(tester);
    late RequestOptions captured;
    final client = _capturingClient((options) => captured = options);
    addTearDown(() => client.dio!.close(force: true));
    final repository = AddProductRepository(dioClient: client);
    final dir = Directory.systemTemp.createTempSync('add_product_media_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final thumb = File('${dir.path}${Platform.pathSeparator}thumb.png')
      ..writeAsBytesSync([1, 2, 3]);
    final pic = File('${dir.path}${Platform.pathSeparator}pic.jpg')
      ..writeAsBytesSync([4, 5]);
    final addProduct = _addProductModel()
      ..mediaUploads = {
        'thumbnail_file': XFile(thumb.path),
        'product_images[0]': XFile(pic.path),
      };

    await tester.runAsync(() async {
      await repository.addProduct(
        _physicalProduct(),
        addProduct,
        {},
        null,
        null,
        null,
        true,
        false,
        [],
        [],
        null,
        null,
        false,
        'token',
      );
    });

    final form = captured.data as FormData;
    expect(form.fields.any((e) => e.key == 'name'), isTrue);
    expect(form.files.map((e) => e.key),
        containsAll(['thumbnail_file', 'product_images[0]']));
    final thumbnail =
        form.files.firstWhere((e) => e.key == 'thumbnail_file').value;
    expect(thumbnail.filename, 'thumb.png');
  });

  testWidgets('addProduct sends digital variation fields and digital files',
      (tester) async {
    await _pumpHarness(tester);
    late RequestOptions captured;
    final client = _capturingClient((options) => captured = options);
    addTearDown(() => client.dio!.close(force: true));
    final repository = AddProductRepository(dioClient: client);
    final dir = Directory.systemTemp.createTempSync('add_product_repo_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final bookFile = File('${dir.path}${Platform.pathSeparator}book.pdf')
      ..writeAsBytesSync([9, 8, 7]);
    final previewFile = File('${dir.path}${Platform.pathSeparator}preview.pdf')
      ..writeAsBytesSync([6, 5]);
    final digital = DigitalVariationModel(
      variationType: ['document'],
      digitalProductPreview: XFile(previewFile.path),
      authors: ['Author A'],
      publishingHouse: ['House A'],
    )
      ..variationKeys = [
        ['pdf', 'epub']
      ]
      ..digitalVariantSku = {'document-pdf': 'SKU-PDF'}
      ..digitalVariantPrice = {'document-pdf': 15}
      ..digitalVariantKeyMap = {'document-pdf': 'document-pdf'}
      ..digitalVariantFiles = {'document-pdf': XFile(bookFile.path)};
    final product = Product(
      id: 77,
      productType: 'digital',
      categoryIds: [CategoryIds(id: '10')],
      unitPrice: 50.0,
      discount: 0.0,
      discountType: 'flat',
      metaTitle: 'Digital meta',
      metaDescription: 'Digital desc',
      currentStock: 0,
      shippingCost: 0,
      multiplyWithQuantity: 0,
      code: 'D-1',
      minimumOrderQty: 1,
      authors: ['Author A'],
      publishingHouse: ['House A'],
      metaSeoInfo: MetaSeoInfo(),
    )..noProductionExpiryDates = true;

    ApiResponse? result;
    await tester.runAsync(() async {
      result = await repository.addProduct(
        product,
        _addProductModel(),
        {'attribute_ids': [5]},
        null,
        null,
        null,
        true,
        false,
        [],
        [],
        null,
        digital,
        true,
        'token',
      );
    });

    expect(result!.error, isNull);
    final form = captured.data as FormData;
    final fields = Map<String, String>.fromEntries(form.fields);
    expect(fields['color_image'], jsonEncode([]));
    expect(fields['extensions_type'], jsonEncode(['document']));
    expect(fields['digital_product_variant_key'],
        jsonEncode({'document-pdf': 'document-pdf'}));
    expect(fields['digital_product_sku'],
        jsonEncode({'document-pdf': 'SKU-PDF'}));
    expect(fields['digital_product_price'],
        jsonEncode({'document-pdf': 15}));
    expect(fields['extensions_options_document'],
        jsonEncode(['pdf', 'epub']));
    expect(fields['publishing_house'], jsonEncode(['House A']));
    expect(fields['authors'], jsonEncode(['Author A']));
    expect(fields.containsKey('attribute_ids'), isFalse);
    expect(form.files.map((e) => e.key),
        containsAll(['digital_files_document-pdf', 'preview_file']));
    expect(
        form.files
            .firstWhere((e) => e.key == 'digital_files_document-pdf')
            .value
            .filename,
        'book.pdf');
    expect(
        form.files.firstWhere((e) => e.key == 'preview_file').value.filename,
        'preview.pdf');
  });

  testWidgets('addProduct converts transport errors through ApiErrorHandler',
      (tester) async {
    await _pumpHarness(tester);
    final dio = Dio();
    dio.interceptors.insert(0, InterceptorsWrapper(onRequest: (request, handler) {
      handler.reject(DioException(
        requestOptions: request,
        type: DioExceptionType.connectionTimeout,
      ));
    }));
    final client = DioClient('https://example.com', dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: _prefs);
    addTearDown(() => client.dio!.close(force: true));
    final repository = AddProductRepository(dioClient: client);

    ApiResponse? result;
    await tester.runAsync(() async {
      result = await repository.addProduct(
        _physicalProduct(),
        _addProductModel(),
        {},
        null,
        null,
        null,
        true,
        false,
        [],
        [],
        null,
        null,
        false,
        'token',
      );
    });

    expect(result!.response, isNull);
    expect(result!.error, 'Connection timeout with API server');
  });
}
