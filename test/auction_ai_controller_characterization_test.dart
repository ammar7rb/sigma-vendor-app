import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/auction_ai_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/services/auction_ai_service_interface.dart';
import 'package:sixvalley_vendor_app/helper/product_helper.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

ApiResponse _ok(dynamic data) => ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/fixture'),
      statusCode: 200,
      data: data,
    ));

ApiResponse _status(int code, dynamic data, {dynamic error}) => ApiResponse(
      Response(
        requestOptions: RequestOptions(path: '/fixture'),
        statusCode: code,
        data: data,
      ),
      error,
    );

class _KeyLabels extends AppLocalization {
  _KeyLabels(super.locale);

  @override
  String? translate(String? key) => key;
}

class _KeyLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _KeyLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_KeyLabels(locale));
  @override
  bool shouldReload(_KeyLabelsDelegate oldDelegate) => false;
}

class _AiService extends Fake implements AuctionAiServiceInterface {
  ApiResponse? titleResponse;
  ApiResponse? descriptionResponse;
  ApiResponse? generalResponse;
  ApiResponse? shippingResponse;
  ApiResponse? metaSeoResponse;
  ApiResponse? infoResponse;
  ApiResponse? limitResponse;
  ApiResponse? imageResponse;
  Object? imageError;
  ApiResponse? autoFillResponse;
  ApiResponse? suggestionsResponse;

  final List<String> calls = [];
  final List<Map<String, dynamic>> callArgs = [];
  XFile? lastImage;

  @override
  Future<dynamic> generateAuctionTitle({
    required String title,
    required String langCode,
  }) async {
    calls.add('title');
    callArgs.add({'title': title, 'langCode': langCode});
    return titleResponse;
  }

  @override
  Future<dynamic> generateAuctionDescription({
    required String title,
    required String langCode,
  }) async {
    calls.add('description');
    callArgs.add({'title': title, 'langCode': langCode});
    return descriptionResponse;
  }

  @override
  Future<dynamic> generateGeneralData({
    required String title,
    required String description,
    required String langCode,
  }) async {
    calls.add('general');
    callArgs.add({
      'title': title,
      'description': description,
      'langCode': langCode,
    });
    return generalResponse;
  }

  @override
  Future<dynamic> generateShippingData({
    required String title,
    required String description,
    required String langCode,
  }) async {
    calls.add('shipping');
    callArgs.add({
      'title': title,
      'description': description,
      'langCode': langCode,
    });
    return shippingResponse;
  }

  @override
  Future<dynamic> generateMetaSeoData({
    required String title,
    required String description,
  }) async {
    calls.add('metaSeo');
    callArgs.add({'title': title, 'description': description});
    return metaSeoResponse;
  }

  @override
  Future<dynamic> generateAuctionInfoData({
    required String title,
    required String description,
    required String langCode,
  }) async {
    calls.add('info');
    callArgs.add({
      'title': title,
      'description': description,
      'langCode': langCode,
    });
    return infoResponse;
  }

  @override
  Future<dynamic> generateLimitCheck() async {
    calls.add('limit');
    return limitResponse ?? _ok({'message': 'Success', 'data': 5});
  }

  @override
  Future<dynamic> generateFromImage({required XFile image}) async {
    calls.add('image');
    lastImage = image;
    if (imageError != null) throw imageError!;
    return imageResponse;
  }

  @override
  Future<dynamic> generateSetupAutoFill({
    required String name,
    required String langCode,
  }) async {
    calls.add('autoFill');
    callArgs.add({'name': name, 'langCode': langCode});
    return autoFillResponse;
  }

  @override
  Future<dynamic> generateTitleSuggestions({required List<String> keywords}) async {
    calls.add('suggestions');
    callArgs.add({'keywords': List<String>.from(keywords)});
    return suggestionsResponse;
  }
}

class _CompressPlatform extends Fake implements FlutterImageCompressPlatform {
  XFile? result;
  Object? error;
  final List<Map<String, dynamic>> calls = [];

  @override
  Future<XFile?> compressAndGetFile(
    String path,
    String targetPath, {
    int minWidth = 1920,
    int minHeight = 1080,
    int inSampleSize = 1,
    int quality = 95,
    int rotate = 0,
    bool autoCorrectionAngle = true,
    CompressFormat format = CompressFormat.jpeg,
    bool keepExif = false,
    int numberOfRetries = 5,
  }) async {
    calls.add({
      'path': path,
      'targetPath': targetPath,
      'minWidth': minWidth,
      'minHeight': minHeight,
      'quality': quality,
    });
    if (error != null) throw error!;
    return result;
  }
}

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(
    navigatorKey: navigatorKey,
    locale: const Locale('en'),
    supportedLocales: const [Locale('en')],
    localizationsDelegates: const [_KeyLabelsDelegate()],
    home: const Scaffold(body: SizedBox()),
  ));
}

Future<void> _clearSnackBar(WidgetTester tester) async {
  final context = navigatorKey.currentContext;
  if (context != null) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
  }
  await tester.pump();
}

void main() {
  testWidgets('generateAuctionTitle writes generated title and updates limit',
      (tester) async {
    await _pumpApp(tester);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);
    final name = TextEditingController(text: 'old');
    service.titleResponse = _ok({
      'success': true,
      'message': 'ok',
      'data': {'data': 'Generated title', 'remaining_count': 2},
    });
    service.limitResponse = _ok({'message': 'Success', 'data': 9});
    final loadingStates = <bool>[];
    controller.addListener(() => loadingStates.add(controller.titleLoading));

    await controller.generateAuctionTitle(
        title: 'phone', nameController: name, langCode: 'en');

    expect(service.callArgs.single, {'title': 'phone', 'langCode': 'en'});
    expect(controller.titleModel?.data?.data, 'Generated title');
    expect(controller.titleModel?.data?.remainingCount, 2);
    expect(name.text, 'Generated title');
    expect(loadingStates.first, isTrue);
    expect(loadingStates.last, isFalse);
    expect(controller.titleLoading, isFalse);
    expect(service.calls, ['title', 'limit']);
    await tester.pump();
    expect(controller.genLimit, 9);

    // Blank input returns without calling the service or notifying.
    service.calls.clear();
    var notifications = 0;
    controller.addListener(() => notifications++);
    await controller.generateAuctionTitle(
        title: '   ', nameController: name, langCode: 'en');
    expect(service.calls, isEmpty);
    expect(notifications, 0);
    expect(name.text, 'Generated title');
  });

  testWidgets('generateAuctionTitle handles missing data and server errors',
      (tester) async {
    await _pumpApp(tester);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);
    final name = TextEditingController(text: 'keep');

    service.titleResponse = _ok({'success': true, 'message': 'ok'});
    await controller.generateAuctionTitle(
        title: 'phone', nameController: name, langCode: 'ar');
    expect(service.calls, ['title', 'limit']);
    expect(controller.titleModel?.data, isNull);
    expect(name.text, 'keep');
    expect(controller.titleLoading, isFalse);

    service.titleResponse =
        _ok({'data': {'data': '', 'remaining_count': 0}});
    await controller.generateAuctionTitle(
        title: 'phone', nameController: name, langCode: 'ar');
    expect(name.text, 'keep');

    service.titleResponse = _status(500, {'message': 'oops'}, error: 'title failed');
    await controller.generateAuctionTitle(
        title: 'phone', nameController: name, langCode: 'ar');
    await tester.pump();
    expect(controller.titleModel, isNull);
    expect(controller.titleLoading, isFalse);
    expect(find.text('title failed'), findsOneWidget);
    await _clearSnackBar(tester);
    await tester.pump();
    expect(controller.genLimit, 5);
  });

  testWidgets('generateAuctionDescription converts html to plain text',
      (tester) async {
    await _pumpApp(tester);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);
    final description = TextEditingController(text: 'old');
    const html = '<p>Hello <b>World</b></p>';
    final expected = ProductHelper.htmlToPlainText(html);
    service.descriptionResponse = _ok({
      'success': true,
      'message': 'ok',
      'data': {'data': html, 'remaining_count': 3},
    });

    await controller.generateAuctionDescription(
        title: 'phone', descriptionController: description, langCode: 'en');

    expect(service.callArgs.single, {'title': 'phone', 'langCode': 'en'});
    expect(expected, isNotEmpty);
    expect(controller.descriptionModel?.data?.data, expected);
    expect(description.text, expected);
    expect(controller.descLoading, isFalse);
    expect(service.calls, ['description', 'limit']);

    // Blank title returns without calling the service.
    service.calls.clear();
    await controller.generateAuctionDescription(
        title: '  ', descriptionController: description, langCode: 'en');
    expect(service.calls, isEmpty);

    // Empty html leaves the existing controller text untouched.
    description.text = 'keep';
    service.descriptionResponse =
        _ok({'data': {'data': '', 'remaining_count': 0}});
    await controller.generateAuctionDescription(
        title: 'phone', descriptionController: description, langCode: 'en');
    expect(description.text, 'keep');
    expect(controller.descriptionModel?.data?.data, '');

    // Error clears model and reports through ApiChecker.
    service.descriptionResponse =
        _status(422, {'message': 'bad'}, error: 'description failed');
    await controller.generateAuctionDescription(
        title: 'phone', descriptionController: description, langCode: 'en');
    await tester.pump();
    expect(controller.descriptionModel, isNull);
    expect(controller.descLoading, isFalse);
    expect(find.text('description failed'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  testWidgets('generateGeneralSetup, shipping and info parse and clear models',
      (tester) async {
    await _pumpApp(tester);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);

    service.generalResponse = _ok({
      'success': true,
      'message': 'ok',
      'data': {
        'data': {
          'product_type': 'physical',
          'category_name': 'Cameras',
          'brand_name': 'Sony',
          'item_condition': 'new',
          'category_id': 2,
          'brand_id': 3,
        },
        'remaining_count': 1,
      },
    });
    await controller.generateGeneralSetup(
        title: 'T', description: 'D', langCode: 'en');
    expect(controller.generalSetupModel?.auctionGeneralSetupModel?.data?.categoryId, 2);
    expect(controller.generalSetupModel?.auctionGeneralSetupModel?.data?.brandId, 3);
    expect(controller.generalSetupLoading, isFalse);
    expect(service.callArgs.last,
        {'title': 'T', 'description': 'D', 'langCode': 'en'});

    service.generalResponse = _status(500, {}, error: 'general failed');
    await controller.generateGeneralSetup(
        title: 'T', description: 'D', langCode: 'en');
    await tester.pump();
    expect(controller.generalSetupModel, isNull);
    expect(controller.generalSetupLoading, isFalse);
    expect(find.text('general failed'), findsOneWidget);
    await _clearSnackBar(tester);

    service.shippingResponse = _ok({
      'success': true,
      'message': 'ok',
      'data': {
        'data': {'shipping_fee': 15, 'return_policy': '7 days'},
        'remaining_count': 1,
      },
    });
    await controller.generateShippingPolicySetup(
        title: 'T', description: 'D', langCode: 'ar');
    final shipping = controller.shippingSetupModel?.data?.auctionAiShippingData;
    expect(shipping?.shippingFee, 15.0);
    expect(shipping?.returnPolicy, '7 days');
    expect(controller.shippingSetupLoading, isFalse);

    service.shippingResponse = _status(500, {}, error: 'shipping failed');
    await controller.generateShippingPolicySetup(
        title: 'T', description: 'D', langCode: 'ar');
    await tester.pump();
    expect(controller.shippingSetupModel, isNull);
    expect(controller.shippingSetupLoading, isFalse);
    expect(find.text('shipping failed'), findsOneWidget);
    await _clearSnackBar(tester);

    service.infoResponse = _ok({
      'success': true,
      'message': 'ok',
      'data': {
        'data': {
          'entry_fee': 0,
          'starting_price': 100,
          'minimum_increment_amount': 5,
          'maximum_decrement_amount': 2,
          'tax_names': ['VAT'],
          'start_time': '2027-01-01 10:00:00',
          'end_time': '2027-01-05 10:00:00',
          'tax_ids': [1, 2],
          'tags': ['camera', 'lens'],
          'tags_csv': 'camera, lens',
        },
        'remaining_count': 1,
      },
    });
    await controller.generateAuctionInfoSetup(
        title: 'T', description: 'D', langCode: 'en');
    final info = controller.auctionInfoModel?.data?.auctionInfoData;
    expect(info?.startingPrice, 100);
    expect(info?.taxNames, ['VAT']);
    expect(info?.taxIds, [1, 2]);
    expect(info?.tags, ['camera', 'lens']);
    expect(info?.tagsCsv, 'camera, lens');
    expect(controller.auctionInfoLoading, isFalse);

    service.infoResponse = _status(500, {}, error: 'info failed');
    await controller.generateAuctionInfoSetup(
        title: 'T', description: 'D', langCode: 'en');
    await tester.pump();
    expect(controller.auctionInfoModel, isNull);
    expect(controller.auctionInfoLoading, isFalse);
    expect(find.text('info failed'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  testWidgets('generateMetaSeoSetup fills controllers and tracks form loading',
      (tester) async {
    await _pumpApp(tester);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);
    final title = TextEditingController(text: 'old title');
    final description = TextEditingController(text: 'old description');
    service.metaSeoResponse = _ok({
      'success': true,
      'message': 'ok',
      'data': {
        'data': {
          'meta_title': 'SEO title',
          'meta_description': 'SEO description',
        },
        'remaining_count': 1,
      },
    });
    final formLoadingStates = <bool>[];
    controller.addListener(
        () => formLoadingStates.add(controller.addProductMetaScreenLoading));

    await controller.generateMetaSeoSetup(
      title: 'T',
      description: 'D',
      seoTitleController: title,
      seoDescriptionController: description,
      formInit: false,
    );
    expect(controller.metaSeoInfo?.data?.data?.metaTitle, 'SEO title');
    expect(title.text, 'SEO title');
    expect(description.text, 'SEO description');
    expect(controller.metaSeoLoading, isFalse);
    expect(formLoadingStates.every((value) => value == false), isTrue);

    title.text = 'keep';
    description.text = 'keep';
    service.metaSeoResponse = _ok({
      'data': {
        'data': {'meta_title': '', 'meta_description': null}
      }
    });
    formLoadingStates.clear();
    await controller.generateMetaSeoSetup(
      title: 'T',
      description: 'D',
      seoTitleController: title,
      seoDescriptionController: description,
      formInit: true,
    );
    expect(title.text, 'keep');
    expect(description.text, 'keep');
    expect(formLoadingStates.first, isTrue);
    expect(formLoadingStates.last, isFalse);
    expect(controller.addProductMetaScreenLoading, isFalse);
    expect(controller.metaSeoLoading, isFalse);

    service.metaSeoResponse = _status(500, {}, error: 'seo failed');
    await controller.generateMetaSeoSetup(
      title: 'T',
      description: 'D',
      seoTitleController: title,
      seoDescriptionController: description,
    );
    await tester.pump();
    expect(controller.metaSeoInfo, isNull);
    expect(controller.metaSeoLoading, isFalse);
    expect(find.text('seo failed'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  testWidgets('generateSetupAutoFill fills the active language controllers',
      (tester) async {
    await _pumpApp(tester);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);
    final tabs = TabController(length: 2, vsync: const TestVSync());
    addTearDown(tabs.dispose);
    tabs.index = 1;
    final names = [
      TextEditingController(text: 'first'),
      TextEditingController(text: 'second'),
    ];
    final descriptions = [
      TextEditingController(text: 'first desc'),
      TextEditingController(text: 'second desc'),
    ];
    const html = '<p>Auto <b>description</b></p>';
    service.autoFillResponse = _ok({
      'success': true,
      'message': 'ok',
      'data': {
        'name': 'Auto name',
        'description': html,
        'remaining_count': 3,
      },
    });

    final model = await controller.generateSetupAutoFill(
      name: 'Phone',
      langCode: 'en',
      nameControllerList: names,
      descriptionControllerList: descriptions,
      tabController: tabs,
    );

    expect(model?.data?.name, 'Auto name');
    expect(names[0].text, 'first');
    expect(descriptions[0].text, 'first desc');
    expect(names[1].text, 'Auto name');
    expect(descriptions[1].text, ProductHelper.htmlToPlainText(html));
    expect(controller.setupAutoFillModel?.data?.name, 'Auto name');
    expect(controller.setupAutoFillLoading, isFalse);
    expect(service.callArgs.single, {'name': 'Phone', 'langCode': 'en'});

    // Blank name returns null without calling the service.
    service.calls.clear();
    final blank = await controller.generateSetupAutoFill(
      name: '  ',
      langCode: 'en',
      nameControllerList: names,
      descriptionControllerList: descriptions,
      tabController: null,
    );
    expect(blank, isNull);
    expect(service.calls, isEmpty);

    // Non-empty raw description that converts to empty plain text is kept raw.
    names[0].text = 'keep';
    descriptions[0].text = 'keep';
    service.autoFillResponse = _ok({
      'data': {'name': '', 'description': '   ', 'remaining_count': 0}
    });
    await controller.generateSetupAutoFill(
      name: 'Phone',
      langCode: 'en',
      nameControllerList: names,
      descriptionControllerList: descriptions,
      tabController: null,
    );
    expect(names[0].text, 'keep');
    expect(descriptions[0].text, '   ');

    // Missing data leaves controllers untouched.
    service.autoFillResponse = _ok({'success': true, 'message': 'ok'});
    final empty = await controller.generateSetupAutoFill(
      name: 'Phone',
      langCode: 'en',
      nameControllerList: names,
      descriptionControllerList: descriptions,
      tabController: null,
    );
    expect(empty?.data, isNull);
    expect(names[0].text, 'keep');

    // Error clears model and shows message.
    service.autoFillResponse = _status(500, {}, error: 'autofill failed');
    final failed = await controller.generateSetupAutoFill(
      name: 'Phone',
      langCode: 'en',
      nameControllerList: names,
      descriptionControllerList: descriptions,
      tabController: null,
    );
    await tester.pump();
    expect(failed, isNull);
    expect(controller.setupAutoFillModel, isNull);
    expect(controller.setupAutoFillLoading, isFalse);
    expect(find.text('autofill failed'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  testWidgets('generateTitleSuggestions stores suggestions and handles errors',
      (tester) async {
    await _pumpApp(tester);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);

    final empty = await controller.generateTitleSuggestions(keywords: []);
    expect(empty, isEmpty);
    expect(service.calls, isEmpty);

    service.suggestionsResponse = _ok({
      'success': true,
      'message': 'ok',
      'data': {
        'data': {
          'titles': ['Title A', 'Title B']
        },
        'remaining_count': 11,
      },
    });
    service.limitResponse = _ok({'message': 'Success', 'data': 11});
    final titles = await controller.generateTitleSuggestions(keywords: ['phone', 'case']);
    expect(titles, ['Title A', 'Title B']);
    expect(controller.titleSuggestions, ['Title A', 'Title B']);
    expect(controller.titleSuggestionsLoading, isFalse);
    expect(service.callArgs.last,
        {'keywords': ['phone', 'case']});
    await tester.pump();
    expect(controller.genLimit, 11);

    var notifications = 0;
    controller.addListener(() => notifications++);
    controller.clearTitleSuggestions();
    expect(controller.titleSuggestions, isEmpty);
    expect(notifications, 1);

    service.suggestionsResponse = _ok({
      'data': {
        'data': <String, dynamic>{},
        'remaining_count': 0,
      }
    });
    final none = await controller.generateTitleSuggestions(keywords: ['x']);
    expect(none, isEmpty);
    expect(controller.titleSuggestions, isEmpty);

    service.suggestionsResponse = _status(500, {}, error: 'suggestions failed');
    final failed = await controller.generateTitleSuggestions(keywords: ['x']);
    await tester.pump();
    expect(failed, isEmpty);
    expect(controller.titleSuggestions, isEmpty);
    expect(controller.titleSuggestionsLoading, isFalse);
    expect(find.text('suggestions failed'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  testWidgets('generateAuctionPageSetupFromImage runs description then setups',
      (tester) async {
    await _pumpApp(tester);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);
    final descriptions = [
      TextEditingController(text: 'Old description'),
      TextEditingController(text: 'Old description 2'),
    ];
    service.descriptionResponse = _ok({
      'data': {'data': '<p>Generated description</p>', 'remaining_count': 2}
    });
    service.generalResponse = _ok({
      'data': {'data': {'product_type': 'physical'}, 'remaining_count': 1}
    });
    service.shippingResponse = _ok({
      'data': {'data': {'shipping_fee': 5, 'return_policy': '7 days'}, 'remaining_count': 1}
    });
    var resultsReadyCalls = 0;

    await controller.generateAuctionPageSetupFromImage(
      title: 'Phone',
      langCode: 'en',
      nameControllerList: [TextEditingController(text: 'Name')],
      descriptionControllerList: descriptions,
      tabController: null,
      onResultsReady: () => resultsReadyCalls++,
    );
    await tester.pump();

    final generatedDescription =
        ProductHelper.htmlToPlainText('<p>Generated description</p>');
    expect(service.calls, ['description', 'limit', 'general', 'limit', 'shipping', 'limit']);
    expect(service.callArgs[0], {'title': 'Phone', 'langCode': 'en'});
    expect(service.callArgs[1], {
      'title': 'Phone',
      'description': generatedDescription,
      'langCode': 'en',
    });
    expect(service.callArgs[2], {
      'title': 'Phone',
      'description': generatedDescription,
      'langCode': 'en',
    });
    expect(resultsReadyCalls, 1);
    expect(controller.autoFillAuctionInfoPending, isTrue);
    expect(find.text('tap_next_to_automatically_generate'), findsOneWidget);
    controller.consumeAutoFillAuctionInfoPending();
    expect(controller.autoFillAuctionInfoPending, isFalse);
    await _clearSnackBar(tester);

    // A failed description keeps the existing text and still advances.
    service.calls.clear();
    service.callArgs.clear();
    service.descriptionResponse = _status(500, {}, error: 'desc failed');
    await controller.generateAuctionPageSetupFromImage(
      title: 'Phone',
      langCode: 'ar',
      nameControllerList: [
        TextEditingController(text: 'Name 0'),
        TextEditingController(text: 'Name 1'),
      ],
      descriptionControllerList: descriptions,
      tabController: null,
    );
    await tester.pump();
    expect(service.callArgs[1]['description'], generatedDescription);
    expect(find.text('desc failed'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  testWidgets('setRequestType and removeImage respect willUpdate', (tester) async {
    final controller =
        AuctionAiController(auctionAiServiceInterface: _AiService());
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.setRequestType(true);
    expect(controller.requestTypeImage, isTrue);
    expect(notifications, 1);
    controller.setRequestType(false, willUpdate: false);
    expect(controller.requestTypeImage, isFalse);
    expect(notifications, 1);

    controller.removeImage(willUpdate: false);
    expect(notifications, 1);
    controller.removeImage();
    expect(notifications, 2);
  });

  testWidgets('pickImage stores the picked logo and swallows picker errors',
      (tester) async {
    final controller =
        AuctionAiController(auctionAiServiceInterface: _AiService());
    addTearDown(controller.dispose);
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    final dir = Directory.systemTemp.createTempSync('vau3_ai_');
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final file = File('${dir.path}${Platform.pathSeparator}logo.png');
    file.writeAsBytesSync([1, 2, 3]);
    Object? failure;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'pickImage') {
        if (failure != null) throw failure;
        return file.path;
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    await tester.runAsync(() async {
      controller.pickImage();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    expect(controller.pickedLogo?.path, file.path);

    failure = PlatformException(code: 'denied');
    await tester.runAsync(() async {
      controller.pickImage();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    expect(controller.pickedLogo?.path, file.path);

    controller.removeImage();
    expect(controller.pickedLogo, isNull);
  });

  test('compressImageFile returns compressed file and throws on null result',
      () async {
    final previous = FlutterImageCompressPlatform.instance;
    final compress = _CompressPlatform();
    FlutterImageCompressPlatform.instance = compress;
    addTearDown(() => FlutterImageCompressPlatform.instance = previous);
    final controller =
        AuctionAiController(auctionAiServiceInterface: _AiService());
    addTearDown(controller.dispose);

    compress.result = XFile('/tmp/compressed.jpg');
    final result = await controller.compressImageFile(
        imageFile: File('/tmp/source.png'), quality: 42);
    expect(result.path, '/tmp/compressed.jpg');
    final call = compress.calls.single;
    expect(call['path'], '/tmp/source.png');
    expect(call['quality'], 42);
    expect(call['minHeight'], 800);
    expect(call['minWidth'], 800);
    expect(call['targetPath'], contains('auction_img_'));
    expect(call['targetPath'], endsWith('.jpg'));

    compress.result = null;
    await expectLater(
      controller.compressImageFile(imageFile: File('/tmp/source.png')),
      throwsA(equals('Image compression failed. Please try again.')),
    );
  });

  testWidgets('generateAndSetDataFromImage stores AI title and marks image type',
      (tester) async {
    await _pumpApp(tester);
    final previous = FlutterImageCompressPlatform.instance;
    final compress = _CompressPlatform()..result = XFile('/tmp/compressed.jpg');
    FlutterImageCompressPlatform.instance = compress;
    addTearDown(() => FlutterImageCompressPlatform.instance = previous);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);
    service.imageResponse = _ok({
      'success': true,
      'message': 'ok',
      'data': {'data': 'AI Title', 'remaining_count': 7},
    });
    service.limitResponse = _ok({'message': 'Success', 'data': 7});
    final tabs = TabController(length: 2, vsync: const TestVSync());
    addTearDown(tabs.dispose);
    tabs.index = 1;
    final names = [
      TextEditingController(text: 'first'),
      TextEditingController(text: 'second'),
    ];
    final loadingStates = <bool>[];
    controller.addListener(() => loadingStates.add(controller.imageLoading));

    final model = await controller.generateAndSetDataFromImage(
      image: XFile('/tmp/source.png'),
      tabController: tabs,
      nameControllerList: names,
    );

    expect(model?.data?.data, 'AI Title');
    expect(names[0].text, 'first');
    expect(names[1].text, 'AI Title');
    expect(controller.requestTypeImage, isTrue);
    expect(controller.imageLoading, isFalse);
    expect(loadingStates.first, isTrue);
    expect(loadingStates.last, isFalse);
    expect(compress.calls.single['path'], '/tmp/source.png');
    expect(compress.calls.single['quality'], 10);
    expect(compress.calls.single['minWidth'], 800);
    expect(compress.calls.single['minHeight'], 800);
    expect(service.lastImage?.path, '/tmp/compressed.jpg');
    expect(service.calls, ['image', 'limit']);
    await tester.pump();
    expect(controller.genLimit, 7);
    expect(controller.autoFillAuctionInfoPending, isFalse);

    // 200 with empty data returns the model without touching controllers.
    service.imageResponse = _ok({'success': true, 'data': null});
    final emptyModel = await controller.generateAndSetDataFromImage(
      image: XFile('/tmp/source.png'),
      tabController: tabs,
      nameControllerList: names,
    );
    expect(emptyModel, isNotNull);
    expect(emptyModel?.data, isNull);
    expect(names[1].text, 'AI Title');
  });

  testWidgets('generateAndSetDataFromImage reports compression failure',
      (tester) async {
    await _pumpApp(tester);
    final previous = FlutterImageCompressPlatform.instance;
    final compress = _CompressPlatform()..error = StateError('compress failed');
    FlutterImageCompressPlatform.instance = compress;
    addTearDown(() => FlutterImageCompressPlatform.instance = previous);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);

    final result = await controller.generateAndSetDataFromImage(
        image: XFile('/tmp/source.png'));
    await tester.pump();

    expect(result, isNull);
    expect(controller.imageLoading, isFalse);
    expect(controller.requestTypeImage, isFalse);
    expect(service.calls, isEmpty);
    expect(find.text('image_compression_failed'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  testWidgets('generateAndSetDataFromImage pops twice and reports non-200 errors',
      (tester) async {
    await _pumpApp(tester);
    final previous = FlutterImageCompressPlatform.instance;
    final compress = _CompressPlatform()..result = XFile('/tmp/compressed.jpg');
    FlutterImageCompressPlatform.instance = compress;
    addTearDown(() => FlutterImageCompressPlatform.instance = previous);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);
    service.imageResponse = _status(422, {'message': 'Invalid'},
        error: 'server rejected image');

    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('first route'))));
    await tester.pumpAndSettle();
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('second route'))));
    await tester.pumpAndSettle();
    expect(find.text('second route'), findsOneWidget);

    final future = controller.generateAndSetDataFromImage(
        image: XFile('/tmp/source.png'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final result = await future;
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(find.text('second route'), findsNothing);
    expect(find.text('first route'), findsNothing);
    expect(find.text('server rejected image'), findsOneWidget);
    expect(controller.imageLoading, isFalse);
    expect(service.calls, ['image', 'limit']);
    await _clearSnackBar(tester);
  });

  testWidgets('generateAndSetDataFromImage shows 403 server message in addition',
      (tester) async {
    await _pumpApp(tester);
    final previous = FlutterImageCompressPlatform.instance;
    final compress = _CompressPlatform()..result = XFile('/tmp/compressed.jpg');
    FlutterImageCompressPlatform.instance = compress;
    addTearDown(() => FlutterImageCompressPlatform.instance = previous);
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);
    service.imageResponse = ApiResponse(
      Response(
        requestOptions: RequestOptions(path: '/fixture'),
        statusCode: 403,
        data: {'message': 'Forbidden image'},
      ),
      null,
    );

    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('first route'))));
    await tester.pumpAndSettle();
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('second route'))));
    await tester.pumpAndSettle();

    final future = controller.generateAndSetDataFromImage(
        image: XFile('/tmp/source.png'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final result = await future;
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(find.text('first route'), findsNothing);
    expect(find.text('Forbidden image'), findsOneWidget);
    expect(controller.imageLoading, isFalse);
    await _clearSnackBar(tester);
  });

  testWidgets('generateLimitCheck ignores unsuccessful limit responses',
      (tester) async {
    final service = _AiService();
    final controller = AuctionAiController(auctionAiServiceInterface: service);
    addTearDown(controller.dispose);
    controller.genLimit = 3;
    service.limitResponse = _ok({'message': 'Failed', 'data': 99});
    await controller.generateLimitCheck();
    expect(controller.genLimit, 3);

    service.limitResponse = _ok({'message': 'Success', 'data': 12});
    await controller.generateLimitCheck();
    expect(controller.genLimit, 12);
  });
}
