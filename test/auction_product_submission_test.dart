import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/add_auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/repository/add_auction_product_repository.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/repository/add_auction_product_repository_interface.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/services/add_auction_product_service.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  _FakeAuth(this.token);
  final String token;

  @override
  String getUserToken() => token;
}

late SharedPreferences _prefs;

Future<void> _pumpHarness(WidgetTester tester) async {
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthController>.value(value: _FakeAuth('vendor-token')),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      home: const Scaffold(body: SizedBox()),
    ),
  ));
  await tester.pump();
}

DioClient _capturingClient(
  void Function(RequestOptions options) onRequest, {
  bool fail = false,
}) {
  final dio = Dio();
  dio.interceptors.insert(0, InterceptorsWrapper(onRequest: (request, handler) {
    onRequest(request);
    if (fail) {
      handler.reject(DioException(
        requestOptions: request,
        type: DioExceptionType.connectionError,
        error: 'offline',
      ));
    } else {
      handler.resolve(Response(
        requestOptions: request,
        statusCode: 200,
        data: {'ok': true},
      ));
    }
  }));
  return DioClient('https://example.com', dio,
      loggingInterceptor: LoggingInterceptor(), sharedPreferences: _prefs);
}

Map<String, String> _fieldsOf(RequestOptions options) {
  final form = options.data as FormData;
  return {for (final entry in form.fields) entry.key: entry.value};
}

List<String> _fieldValues(RequestOptions options, String key) {
  final form = options.data as FormData;
  return [
    for (final entry in form.fields)
      if (entry.key == key) entry.value,
  ];
}

Map<String, List<MultipartFile>> _filesOf(RequestOptions options) {
  final form = options.data as FormData;
  final result = <String, List<MultipartFile>>{};
  for (final entry in form.files) {
    result.putIfAbsent(entry.key, () => []).add(entry.value);
  }
  return result;
}

AddAuctionProductModel _auctionModel() => AddAuctionProductModel(
      titleList: ['Watch EN', 'Watch AR'],
      descriptionList: ['Desc EN', 'Desc AR'],
      languageList: ['en', 'ar'],
    );

Future<ApiResponse> _addMinimal(
  AddAuctionProductRepository repository, {
  bool update = false,
  int? auctionId,
  List<String>? retainedImages,
  bool isRelaunch = false,
}) {
  return repository.addAuctionProduct(
    addAuctionProduct: _auctionModel(),
    categoryId: 7,
    productType: 'auction',
    itemCondition: 'new',
    entryFee: 1.5,
    startingPrice: 100.0,
    minimumIncrementAmount: 5.0,
    maximumDecrementAmount: 2.5,
    startTime: '2026-01-01 10:00:00',
    endTime: '2026-01-10 10:00:00',
    status: 1,
    shippingFee: 15.0,
    update: update,
    auctionId: auctionId,
    retainedImages: retainedImages,
    isRelaunch: isRelaunch,
  );
}

class _RecordingAuctionRepository extends Fake
    implements AddAuctionProductRepositoryInterface {
  final Map<String, dynamic> received = {};
  ApiResponse? result;
  int calls = 0;

  @override
  Future<ApiResponse> addAuctionProduct({
    required AddAuctionProductModel addAuctionProduct,
    required int categoryId,
    int? brandId,
    required String productType,
    required String itemCondition,
    required double entryFee,
    required double startingPrice,
    required double minimumIncrementAmount,
    required double maximumDecrementAmount,
    required String startTime,
    required String endTime,
    int? duration,
    required int status,
    required double shippingFee,
    String? returnPolicy,
    XFile? thumbnail,
    List<XFile>? images,
    String? videoType,
    String? youtubeVideo,
    XFile? customerVideo,
    List<int>? taxIds,
    String? metaTitle,
    String? metaDescription,
    String? metaIndex,
    String? metaNoFollow,
    String? metaNoImageIndex,
    String? metaNoArchive,
    String? metaNoSnippet,
    String? metaMaxSnippet,
    String? metaMaxSnippetValue,
    String? metaMaxVideoPreview,
    String? metaMaxVideoPreviewValue,
    String? metaMaxImagePreview,
    String? metaMaxImagePreviewValue,
    XFile? metaImageFile,
    String? metaImage,
    bool update = false,
    int? auctionId,
    List<String>? retainedImages,
    String? currentCurrencyCode,
    String? tags,
    bool isRelaunch = false,
  }) async {
    calls++;
    received.addAll({
      'addAuctionProduct': addAuctionProduct,
      'categoryId': categoryId,
      'brandId': brandId,
      'productType': productType,
      'itemCondition': itemCondition,
      'entryFee': entryFee,
      'startingPrice': startingPrice,
      'minimumIncrementAmount': minimumIncrementAmount,
      'maximumDecrementAmount': maximumDecrementAmount,
      'startTime': startTime,
      'endTime': endTime,
      'duration': duration,
      'status': status,
      'shippingFee': shippingFee,
      'returnPolicy': returnPolicy,
      'thumbnail': thumbnail,
      'images': images,
      'videoType': videoType,
      'youtubeVideo': youtubeVideo,
      'customerVideo': customerVideo,
      'taxIds': taxIds,
      'metaTitle': metaTitle,
      'metaDescription': metaDescription,
      'metaIndex': metaIndex,
      'metaNoFollow': metaNoFollow,
      'metaNoImageIndex': metaNoImageIndex,
      'metaNoArchive': metaNoArchive,
      'metaNoSnippet': metaNoSnippet,
      'metaMaxSnippet': metaMaxSnippet,
      'metaMaxSnippetValue': metaMaxSnippetValue,
      'metaMaxVideoPreview': metaMaxVideoPreview,
      'metaMaxVideoPreviewValue': metaMaxVideoPreviewValue,
      'metaMaxImagePreview': metaMaxImagePreview,
      'metaMaxImagePreviewValue': metaMaxImagePreviewValue,
      'metaImageFile': metaImageFile,
      'metaImage': metaImage,
      'update': update,
      'auctionId': auctionId,
      'retainedImages': retainedImages,
      'currentCurrencyCode': currentCurrencyCode,
      'tags': tags,
      'isRelaunch': isRelaunch,
    });
    return result ??
        ApiResponse.withSuccess(Response(
          requestOptions: RequestOptions(path: '/sentinel'),
          statusCode: 200,
          data: {'sentinel': true},
        ));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
  });

  group('AddAuctionProductRepository.addAuctionProduct', () {
    testWidgets('add request sends basic fields, url and bearer header',
        (tester) async {
      await _pumpHarness(tester);
      late RequestOptions captured;
      final client = _capturingClient((options) => captured = options);
      addTearDown(() => client.dio!.close(force: true));
      final repository = AddAuctionProductRepository(dioClient: client);

      ApiResponse? result;
      await tester.runAsync(() async {
        result = await _addMinimal(repository);
      });

      expect(result!.error, isNull);
      expect(result!.response!.statusCode, 200);
      expect(result!.response!.data, {'ok': true});
      expect(captured.method, 'POST');
      expect(captured.uri.toString(),
          '${AppConstants.baseUrl}${AppConstants.addAuctionProductUri}');
      expect(captured.headers['Content-Type'],
          'application/json; charset=UTF-8');
      expect(captured.headers['Authorization'], 'Bearer vendor-token');
      expect(client.dio!.options.headers['Authorization'],
          'Bearer vendor-token');

      final fields = _fieldsOf(captured);
      expect(fields, {
        'name': jsonEncode(['Watch EN', 'Watch AR']),
        'lang': jsonEncode(['en', 'ar']),
        'description': jsonEncode(['Desc EN', 'Desc AR']),
        'category_id': '7',
        'product_type': 'auction',
        'item_condition': 'new',
        'entry_fee': '1.5',
        'starting_price': '100.0',
        'minimum_increment_amount': '5.0',
        'maximum_decrement_amount': '2.5',
        'start_time': '2026-01-01 10:00:00',
        'end_time': '2026-01-10 10:00:00',
        'status': '1',
        'shipping_fee': '15.0',
      });
      expect(_filesOf(captured), isEmpty);
    });

    testWidgets('add request sends all optional fields and media files',
        (tester) async {
      await _pumpHarness(tester);
      late RequestOptions captured;
      final client = _capturingClient((options) => captured = options);
      addTearDown(() => client.dio!.close(force: true));
      final repository = AddAuctionProductRepository(dioClient: client);
      final dir = Directory.systemTemp.createTempSync('auction_add_media_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      File file(String name, List<int> bytes) =>
          File('${dir.path}${Platform.pathSeparator}$name')..writeAsBytesSync(bytes);
      final thumb = file('thumb.png', [1, 2, 3]);
      final pic1 = file('pic1.jpg', [4]);
      final pic2 = file('pic2.jpg', [5, 6]);
      final video = file('video.mp4', [7]);
      final metaPic = file('meta.jpg', [8, 9, 10, 11]);

      ApiResponse? result;
      await tester.runAsync(() async {
        result = await repository.addAuctionProduct(
          addAuctionProduct: _auctionModel(),
          categoryId: 8,
          brandId: 3,
          productType: 'auction',
          itemCondition: 'used',
          entryFee: 2,
          startingPrice: 50.5,
          minimumIncrementAmount: 1.25,
          maximumDecrementAmount: 3.75,
          startTime: 'start',
          endTime: 'end',
          duration: 5,
          status: 1,
          shippingFee: 12,
          returnPolicy: '7 days',
          thumbnail: XFile(thumb.path),
          images: [XFile(pic1.path), XFile(pic2.path)],
          videoType: 'custom_video',
          youtubeVideo: 'https://youtu.be/abc',
          customerVideo: XFile(video.path),
          taxIds: [1, 2],
          metaTitle: 'Meta title',
          metaDescription: 'Meta description',
          metaIndex: '1',
          metaNoFollow: '0',
          metaNoImageIndex: '1',
          metaNoArchive: '0',
          metaNoSnippet: '1',
          metaMaxSnippet: '2',
          metaMaxSnippetValue: '50',
          metaMaxVideoPreview: '3',
          metaMaxVideoPreviewValue: '10',
          metaMaxImagePreview: '4',
          metaMaxImagePreviewValue: '20',
          metaImageFile: XFile(metaPic.path),
          metaImage: 'existing.png',
          currentCurrencyCode: 'EGP',
          tags: 'vintage, watch',
        );
      });

      expect(result!.error, isNull);
      final fields = _fieldsOf(captured);
      expect(fields['category_id'], '8');
      expect(fields['brand_id'], '3');
      expect(fields['duration'], '5');
      expect(fields['return_policy'], '7 days');
      expect(fields['video_provider'], 'custom_video');
      expect(fields['youtube_video_url'], 'https://youtu.be/abc');
      expect(fields['tax_ids'], jsonEncode([1, 2]));
      expect(fields['meta_title'], 'Meta title');
      expect(fields['meta_description'], 'Meta description');
      expect(fields['meta_index'], '1');
      expect(fields['meta_no_follow'], '0');
      expect(fields['meta_no_image_index'], '1');
      expect(fields['meta_no_archive'], '0');
      expect(fields['meta_no_snippet'], '1');
      expect(fields['meta_max_snippet'], '2');
      expect(fields['meta_max_snippet_value'], '50');
      expect(fields['meta_max_video_preview'], '3');
      expect(fields['meta_max_video_preview_value'], '10');
      expect(fields['meta_max_image_preview'], '4');
      expect(fields['meta_max_image_preview_value'], '20');
      expect(fields['current_currency_code'], 'EGP');
      expect(fields['tags'], 'vintage, watch');
      expect(fields.containsKey('_method'), isFalse);
      expect(fields.containsKey('id'), isFalse);
      expect(fields.containsKey('images[]'), isFalse);

      final files = _filesOf(captured);
      expect(files.keys.toSet(),
          {'thumbnail', 'images[]', 'custom_video_url', 'meta_image'});
      expect(files['thumbnail']!.single.filename, 'thumb.png');
      expect(files['thumbnail']!.single.length, 3);
      expect(files['images[]']!.map((f) => f.filename).toList(),
          ['pic1.jpg', 'pic2.jpg']);
      expect(files['images[]']!.map((f) => f.length).toList(), [1, 2]);
      expect(files['custom_video_url']!.single.filename, 'video.mp4');
      expect(files['custom_video_url']!.single.length, 1);
      expect(files['meta_image']!.single.filename, 'meta.jpg');
      expect(files['meta_image']!.single.length, 4);
    });

    testWidgets('omits empty optional strings and collections', (tester) async {
      await _pumpHarness(tester);
      late RequestOptions captured;
      final client = _capturingClient((options) => captured = options);
      addTearDown(() => client.dio!.close(force: true));
      final repository = AddAuctionProductRepository(dioClient: client);

      await tester.runAsync(() async {
        await repository.addAuctionProduct(
          addAuctionProduct: _auctionModel(),
          categoryId: 1,
          productType: 'auction',
          itemCondition: 'new',
          entryFee: 0,
          startingPrice: 0,
          minimumIncrementAmount: 0,
          maximumDecrementAmount: 0,
          startTime: 's',
          endTime: 'e',
          status: 1,
          shippingFee: 0,
          returnPolicy: '',
          images: const [],
          videoType: '',
          youtubeVideo: '',
          taxIds: const [],
          tags: '',
          currentCurrencyCode: '',
        );
      });

      final fields = _fieldsOf(captured);
      for (final key in [
        'brand_id',
        'duration',
        'return_policy',
        'video_provider',
        'youtube_video_url',
        'tax_ids',
        'tags',
        'images[]',
        'retained_images[]',
      ]) {
        expect(fields.containsKey(key), isFalse, reason: key);
      }
      // Empty strings for current_currency_code are still forwarded.
      expect(fields['current_currency_code'], '');
    });

    testWidgets('update request uses update url, put method and retained images',
        (tester) async {
      await _pumpHarness(tester);
      late RequestOptions captured;
      final client = _capturingClient((options) => captured = options);
      addTearDown(() => client.dio!.close(force: true));
      final repository = AddAuctionProductRepository(dioClient: client);

      await tester.runAsync(() async {
        await _addMinimal(
          repository,
          update: true,
          auctionId: 44,
          retainedImages: ['keep-1.png', 'keep-2.png'],
        );
      });

      expect(captured.uri.toString(),
          '${AppConstants.baseUrl}${AppConstants.updateAuctionProductUri}/44');
      final fields = _fieldsOf(captured);
      expect(fields['_method'], 'put');
      expect(fields['id'], '44');
      expect(_fieldValues(captured, 'retained_images[]'),
          ['keep-1.png', 'keep-2.png']);
    });

    testWidgets('auctionId alone triggers update and empty retained list clears images',
        (tester) async {
      await _pumpHarness(tester);
      late RequestOptions captured;
      final client = _capturingClient((options) => captured = options);
      addTearDown(() => client.dio!.close(force: true));
      final repository = AddAuctionProductRepository(dioClient: client);

      await tester.runAsync(() async {
        await _addMinimal(repository, auctionId: 91, retainedImages: []);
      });

      expect(captured.uri.toString(),
          '${AppConstants.baseUrl}${AppConstants.updateAuctionProductUri}/91');
      final fields = _fieldsOf(captured);
      expect(fields['_method'], 'put');
      expect(fields['id'], '91');
      expect(_fieldValues(captured, 'retained_images[]'), ['']);
    });

    testWidgets('retained images are ignored when no update is requested',
        (tester) async {
      await _pumpHarness(tester);
      late RequestOptions captured;
      final client = _capturingClient((options) => captured = options);
      addTearDown(() => client.dio!.close(force: true));
      final repository = AddAuctionProductRepository(dioClient: client);

      await tester.runAsync(() async {
        await _addMinimal(repository, retainedImages: ['x.png']);
      });

      final fields = _fieldsOf(captured);
      expect(fields.containsKey('retained_images[]'), isFalse);
      expect(fields.containsKey('_method'), isFalse);
    });

    testWidgets('relaunch request uses relaunch url with put method and id',
        (tester) async {
      await _pumpHarness(tester);
      late RequestOptions captured;
      final client = _capturingClient((options) => captured = options);
      addTearDown(() => client.dio!.close(force: true));
      final repository = AddAuctionProductRepository(dioClient: client);

      await tester.runAsync(() async {
        await _addMinimal(repository, isRelaunch: true, auctionId: 55);
      });

      expect(captured.uri.toString(),
          '${AppConstants.baseUrl}${AppConstants.relaunchAuctionProductUri}55');
      final fields = _fieldsOf(captured);
      expect(fields['_method'], 'put');
      expect(fields['id'], '55');
    });

    testWidgets('custom video is only uploaded for custom_video provider',
        (tester) async {
      await _pumpHarness(tester);
      late RequestOptions captured;
      final client = _capturingClient((options) => captured = options);
      addTearDown(() => client.dio!.close(force: true));
      final repository = AddAuctionProductRepository(dioClient: client);
      final dir = Directory.systemTemp.createTempSync('auction_video_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final video = File('${dir.path}${Platform.pathSeparator}video.mp4')
        ..writeAsBytesSync([1]);

      await tester.runAsync(() async {
        await repository.addAuctionProduct(
          addAuctionProduct: _auctionModel(),
          categoryId: 1,
          productType: 'auction',
          itemCondition: 'new',
          entryFee: 0,
          startingPrice: 0,
          minimumIncrementAmount: 0,
          maximumDecrementAmount: 0,
          startTime: 's',
          endTime: 'e',
          status: 1,
          shippingFee: 0,
          videoType: 'youtube_link',
          customerVideo: XFile(video.path),
        );
      });

      final fields = _fieldsOf(captured);
      expect(fields['video_provider'], 'youtube_link');
      expect(_filesOf(captured).containsKey('custom_video_url'), isFalse);
    });

    testWidgets('http failures are returned as ApiResponse errors', (tester) async {
      await _pumpHarness(tester);
      final client = _capturingClient((_) {}, fail: true);
      addTearDown(() => client.dio!.close(force: true));
      final repository = AddAuctionProductRepository(dioClient: client);

      ApiResponse? result;
      await tester.runAsync(() async {
        result = await _addMinimal(repository);
      });

      expect(result!.response, isNull);
      expect(result!.error, 'Connection to API server failed');
    });
  });

  group('AddAuctionProductService.addAuctionProduct', () {
    test('forwards every named argument to the repository', () async {
      final repository = _RecordingAuctionRepository();
      final service = AddAuctionProductService(auctionRepoInterface: repository);
      final model = _auctionModel();
      final thumbnail = XFile('thumb.png');
      final images = [XFile('a.jpg'), XFile('b.jpg')];
      final customerVideo = XFile('video.mp4');
      final metaImageFile = XFile('meta.png');
      final retained = ['keep.png'];

      final result = await service.addAuctionProduct(
        addAuctionProduct: model,
        categoryId: 7,
        brandId: 3,
        productType: 'auction',
        itemCondition: 'used',
        entryFee: 1.5,
        startingPrice: 100.0,
        minimumIncrementAmount: 5.0,
        maximumDecrementAmount: 2.5,
        startTime: 'start',
        endTime: 'end',
        duration: 5,
        status: 1,
        shippingFee: 12.5,
        returnPolicy: '7 days',
        thumbnail: thumbnail,
        images: images,
        videoType: 'custom_video',
        youtubeVideo: 'https://youtu.be/x',
        customerVideo: customerVideo,
        taxIds: [1, 2],
        metaTitle: 't',
        metaDescription: 'd',
        metaIndex: '1',
        metaNoFollow: '0',
        metaNoImageIndex: '1',
        metaNoArchive: '0',
        metaNoSnippet: '1',
        metaMaxSnippet: '2',
        metaMaxSnippetValue: '50',
        metaMaxVideoPreview: '3',
        metaMaxVideoPreviewValue: '10',
        metaMaxImagePreview: '4',
        metaMaxImagePreviewValue: '20',
        metaImageFile: metaImageFile,
        metaImage: 'existing.png',
        update: true,
        auctionId: 44,
        retainedImages: retained,
        currentCurrencyCode: 'EGP',
        tags: 'tag-a, tag-b',
        isRelaunch: true,
      );

      expect(repository.calls, 1);
      final received = repository.received;
      expect(received['addAuctionProduct'], same(model));
      expect(received['categoryId'], 7);
      expect(received['brandId'], 3);
      expect(received['productType'], 'auction');
      expect(received['itemCondition'], 'used');
      expect(received['entryFee'], 1.5);
      expect(received['startingPrice'], 100.0);
      expect(received['minimumIncrementAmount'], 5.0);
      expect(received['maximumDecrementAmount'], 2.5);
      expect(received['startTime'], 'start');
      expect(received['endTime'], 'end');
      expect(received['duration'], 5);
      expect(received['status'], 1);
      expect(received['shippingFee'], 12.5);
      expect(received['returnPolicy'], '7 days');
      expect(received['thumbnail'], same(thumbnail));
      expect(received['images'], same(images));
      expect(received['videoType'], 'custom_video');
      expect(received['youtubeVideo'], 'https://youtu.be/x');
      expect(received['customerVideo'], same(customerVideo));
      expect(received['taxIds'], [1, 2]);
      expect(received['metaTitle'], 't');
      expect(received['metaDescription'], 'd');
      expect(received['metaIndex'], '1');
      expect(received['metaNoFollow'], '0');
      expect(received['metaNoImageIndex'], '1');
      expect(received['metaNoArchive'], '0');
      expect(received['metaNoSnippet'], '1');
      expect(received['metaMaxSnippet'], '2');
      expect(received['metaMaxSnippetValue'], '50');
      expect(received['metaMaxVideoPreview'], '3');
      expect(received['metaMaxVideoPreviewValue'], '10');
      expect(received['metaMaxImagePreview'], '4');
      expect(received['metaMaxImagePreviewValue'], '20');
      expect(received['metaImageFile'], same(metaImageFile));
      expect(received['metaImage'], 'existing.png');
      expect(received['update'], isTrue);
      expect(received['auctionId'], 44);
      expect(received['retainedImages'], same(retained));
      expect(received['currentCurrencyCode'], 'EGP');
      expect(received['tags'], 'tag-a, tag-b');
      expect(received['isRelaunch'], isTrue);
      expect(result, isA<ApiResponse>());
      expect(result.response!.data, {'sentinel': true});
    });

    test('forwards defaults and returns the repository response unchanged',
        () async {
      final repository = _RecordingAuctionRepository();
      final service = AddAuctionProductService(auctionRepoInterface: repository);

      final result = await service.addAuctionProduct(
        addAuctionProduct: _auctionModel(),
        categoryId: 1,
        productType: 'auction',
        itemCondition: 'new',
        entryFee: 0,
        startingPrice: 0,
        minimumIncrementAmount: 0,
        maximumDecrementAmount: 0,
        startTime: 's',
        endTime: 'e',
        status: 1,
        shippingFee: 0,
      );

      expect(repository.calls, 1);
      final received = repository.received;
      expect(received['brandId'], isNull);
      expect(received['duration'], isNull);
      expect(received['returnPolicy'], isNull);
      expect(received['thumbnail'], isNull);
      expect(received['images'], isNull);
      expect(received['videoType'], isNull);
      expect(received['youtubeVideo'], isNull);
      expect(received['customerVideo'], isNull);
      expect(received['taxIds'], isNull);
      expect(received['metaTitle'], isNull);
      expect(received['metaDescription'], isNull);
      expect(received['metaIndex'], isNull);
      expect(received['metaNoFollow'], isNull);
      expect(received['metaNoImageIndex'], isNull);
      expect(received['metaNoArchive'], isNull);
      expect(received['metaNoSnippet'], isNull);
      expect(received['metaMaxSnippet'], isNull);
      expect(received['metaMaxSnippetValue'], isNull);
      expect(received['metaMaxVideoPreview'], isNull);
      expect(received['metaMaxVideoPreviewValue'], isNull);
      expect(received['metaMaxImagePreview'], isNull);
      expect(received['metaMaxImagePreviewValue'], isNull);
      expect(received['metaImageFile'], isNull);
      expect(received['metaImage'], isNull);
      expect(received['update'], isFalse);
      expect(received['auctionId'], isNull);
      expect(received['retainedImages'], isNull);
      expect(received['currentCurrencyCode'], isNull);
      expect(received['tags'], isNull);
      expect(received['isRelaunch'], isFalse);
      expect(result.response!.statusCode, 200);
    });
  });
}
