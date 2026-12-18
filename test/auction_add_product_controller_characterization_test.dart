import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/brand_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/category_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/tax_vat_model.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_contoller.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_media_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/add_auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/services/add_auction_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_product_video_widget.dart';
import 'package:sixvalley_vendor_app/features/chat/domain/models/media_file_model.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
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

class _Service extends Fake implements AddAuctionProductServiceInterface {
  ApiResponse? response;
  Object? error;
  final List<Map<String, dynamic>> calls = [];

  @override
  Future<dynamic> addAuctionProduct({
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
    calls.add({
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
    if (error != null) throw error!;
    return response;
  }
}

class _MediaController extends AddAuctionProductMediaController {
  XFile? thumbnail;
  List<XFile> images = [];
  MediaFileModel? media;
  XFile? metaFile;
  List<String>? retained;
  int resetCalls = 0;

  @override
  XFile? get thumbnailFile => thumbnail;

  @override
  List<XFile> get productImages => images;

  @override
  MediaFileModel? get pickedMediaFile => media;

  @override
  XFile? get metaImageFile => metaFile;

  @override
  List<String>? get retainedImageNames => retained;

  @override
  void reset() {
    resetCalls++;
    super.reset();
  }
}

class _CategoryCtrl extends Fake with ChangeNotifier implements CategoryController {
  @override
  List<CategoryModel>? categoryList;
}

class _ProductCtrl extends Fake with ChangeNotifier implements ProductController {
  @override
  List<BrandModel>? brandList;
}

class _Harness {
  _Harness(this.service, this.controller, this.media, this.category, this.product);
  final _Service service;
  final AddAuctionProductController controller;
  final _MediaController media;
  final _CategoryCtrl category;
  final _ProductCtrl product;
}

Widget _app(List<SingleChildWidget> providers) {
  return MultiProvider(
    providers: providers,
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [_KeyLabelsDelegate()],
      home: const Scaffold(body: SizedBox()),
    ),
  );
}

Future<_Harness> _mount(
  WidgetTester tester, {
  List<CategoryModel>? categories,
  List<BrandModel>? brands,
}) async {
  final service = _Service();
  final controller =
      AddAuctionProductController(addAuctionProductServiceInterface: service);
  final media = _MediaController();
  final category = _CategoryCtrl()..categoryList = categories;
  final product = _ProductCtrl()..brandList = brands;
  addTearDown(() {
    controller.dispose();
    media.dispose();
    category.dispose();
    product.dispose();
  });
  await tester.pumpWidget(_app([
    ChangeNotifierProvider<AddAuctionProductController>.value(value: controller),
    ChangeNotifierProvider<AddAuctionProductMediaController>.value(value: media),
    ChangeNotifierProvider<CategoryController>.value(value: category),
    ChangeNotifierProvider<ProductController>.value(value: product),
  ]));
  return _Harness(service, controller, media, category, product);
}

Future<void> _expectWarning(
  WidgetTester tester,
  BuildContext context,
  bool result,
  String message,
) async {
  expect(result, isFalse);
  await tester.pump();
  expect(find.text(message), findsOneWidget);
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  await tester.pump();
}

class _GeneralInputs {
  List<TextEditingController> nameController = [
    TextEditingController(text: 'Camera')
  ];
  List<TextEditingController> descriptionController = [
    TextEditingController(text: 'Description')
  ];
  String? selectedProductType = 'physical';
  String? selectedCategory = 'Cameras';
  String? selectedBrand = 'Sony';
  String? selectedItemCondition = 'new';
  TextEditingController shippingFeeController = TextEditingController(text: '10');
  TextEditingController returnPolicyController =
      TextEditingController(text: '7 days');
  XFile? thumbnailFile = XFile('thumb.png');
  List<dynamic> additionalImages = [XFile('image.png')];
  AuctionProduct? auctionProduct;
  TextEditingController videoLinkController = TextEditingController();
  VideoUploadType videoUploadType = VideoUploadType.link;

  bool validate(AddAuctionProductController controller, BuildContext context) {
    return controller.validateGeneralInfo(
      context,
      nameController: nameController,
      descriptionController: descriptionController,
      selectedProductType: selectedProductType,
      selectedCategory: selectedCategory,
      selectedBrand: selectedBrand,
      selectedItemCondition: selectedItemCondition,
      shippingFeeController: shippingFeeController,
      returnPolicyController: returnPolicyController,
      thumbnailFile: thumbnailFile,
      additionalImages: additionalImages,
      auctionProduct: auctionProduct,
      videoLinkController: videoLinkController,
      videoUploadType: videoUploadType,
    );
  }
}

class _AuctionInputs {
  TextEditingController startPriceController = TextEditingController(text: '100');
  TextEditingController minimumIncrementController =
      TextEditingController(text: '5');
  TextEditingController maximumDecrementController =
      TextEditingController(text: '2');
  List<TaxVatModel>? selectedVatTaxRate = [TaxVatModel(id: 1)];
  DateTime? startTime = DateTime.now().add(const Duration(days: 2));
  DateTime? endTime = DateTime.now().add(const Duration(days: 5));

  bool validate(AddAuctionProductController controller, BuildContext context) {
    return controller.validateAuctionInfo(
      context,
      startPriceController: startPriceController,
      minimumIncrementController: minimumIncrementController,
      maximumDecrementController: maximumDecrementController,
      selectedVatTaxRate: selectedVatTaxRate,
      startTime: startTime,
      endTime: endTime,
    );
  }
}

class _SubmitInputs {
  List<TextEditingController> nameController = [
    TextEditingController(text: 'Title')
  ];
  List<TextEditingController> descriptionController = [
    TextEditingController(text: 'Description')
  ];
  String? selectedCategory = 'Cameras';
  String? selectedBrand = 'Sony';
  String? selectedProductType = 'physical';
  TextEditingController shippingFeeController = TextEditingController(text: '10');
  TextEditingController returnPolicyController =
      TextEditingController(text: '7 days');
  TextEditingController videoLinkController = TextEditingController();
  VideoUploadType videoUploadType = VideoUploadType.link;
  TextEditingController startPriceController = TextEditingController(text: '100');
  TextEditingController minimumIncrementController =
      TextEditingController(text: '5');
  TextEditingController maximumDecrementController =
      TextEditingController(text: '2');
  String? selectedItemCondition = 'new';
  List<TaxVatModel>? selectedVatTax = [TaxVatModel(id: 1)];
  DateTime? startTime = DateTime(2027, 1, 10, 12, 30);
  DateTime? endTime = DateTime(2027, 1, 15, 12, 30);
  TextEditingController metaTitleController = TextEditingController(text: 'Meta');
  TextEditingController metaDescriptionController =
      TextEditingController(text: 'Meta description');
  List<String> languageList = ['en'];
  String? metaIndex;
  String? metaNoFollow;
  String? metaNoImageIndex;
  String? metaNoArchive;
  String? metaNoSnippet;
  String? metaMaxSnippet;
  String? metaMaxSnippetValue;
  String? metaMaxVideoPreview;
  String? metaMaxVideoPreviewValue;
  String? metaMaxImagePreview;
  String? metaMaxImagePreviewValue;
  String? metaImage;
  bool update = false;
  int? auctionId;
  String? currentCurrencyCode;
  String? tags;
  bool isRelaunch = false;

  Future<ApiResponse?> submit(
      AddAuctionProductController controller, BuildContext context) {
    return controller.addAuctionProduct(
      context,
      nameController: nameController,
      descriptionController: descriptionController,
      selectedCategory: selectedCategory,
      selectedBrand: selectedBrand,
      selectedProductType: selectedProductType,
      shippingFeeController: shippingFeeController,
      returnPolicyController: returnPolicyController,
      videoLinkController: videoLinkController,
      videoUploadType: videoUploadType,
      startPriceController: startPriceController,
      minimumIncrementController: minimumIncrementController,
      maximumDecrementController: maximumDecrementController,
      selectedItemCondition: selectedItemCondition,
      selectedVatTax: selectedVatTax,
      startTime: startTime,
      endTime: endTime,
      metaTitleController: metaTitleController,
      metaDescriptionController: metaDescriptionController,
      languageList: languageList,
      metaIndex: metaIndex,
      metaNoFollow: metaNoFollow,
      metaNoImageIndex: metaNoImageIndex,
      metaNoArchive: metaNoArchive,
      metaNoSnippet: metaNoSnippet,
      metaMaxSnippet: metaMaxSnippet,
      metaMaxSnippetValue: metaMaxSnippetValue,
      metaMaxVideoPreview: metaMaxVideoPreview,
      metaMaxVideoPreviewValue: metaMaxVideoPreviewValue,
      metaMaxImagePreview: metaMaxImagePreview,
      metaMaxImagePreviewValue: metaMaxImagePreviewValue,
      metaImage: metaImage,
      update: update,
      auctionId: auctionId,
      currentCurrencyCode: currentCurrencyCode,
      tags: tags,
      isRelaunch: isRelaunch,
    );
  }
}

void main() {
  test('updateSeoFields stores provided fields and keeps previous values', () {
    final controller =
        AddAuctionProductController(addAuctionProductServiceInterface: _Service());
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.updateSeoFields(
      metaTitle: 'Title',
      metaDescription: 'Description',
      metaIndex: 'index',
      metaNoFollow: 'nofollow',
      metaNoImageIndex: '1',
      metaNoArchive: '1',
      metaNoSnippet: '1',
      metaMaxSnippet: '1',
      metaMaxSnippetValue: '5',
      metaMaxVideoPreview: '1',
      metaMaxVideoPreviewValue: '4',
      metaMaxImagePreview: '1',
      metaMaxImagePreviewValue: 'large',
      metaImage: '/meta.png',
    );

    expect(controller.seoMetaTitle, 'Title');
    expect(controller.seoMetaDescription, 'Description');
    expect(controller.seoMetaIndex, 'index');
    expect(controller.seoMetaNoFollow, 'nofollow');
    expect(controller.seoMetaNoImageIndex, '1');
    expect(controller.seoMetaNoArchive, '1');
    expect(controller.seoMetaNoSnippet, '1');
    expect(controller.seoMetaMaxSnippet, '1');
    expect(controller.seoMetaMaxSnippetValue, '5');
    expect(controller.seoMetaMaxVideoPreview, '1');
    expect(controller.seoMetaMaxVideoPreviewValue, '4');
    expect(controller.seoMetaMaxImagePreview, '1');
    expect(controller.seoMetaMaxImagePreviewValue, 'large');
    expect(controller.seoMetaImage, '/meta.png');
    expect(notifications, 1);

    controller.updateSeoFields(metaTitle: 'Title 2', metaImage: null);
    expect(controller.seoMetaTitle, 'Title 2');
    expect(controller.seoMetaDescription, 'Description');
    expect(controller.seoMetaImage, '/meta.png');
    expect(notifications, 2);
  });

  testWidgets('validateGeneralInfo checks required fields in order',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));
    final input = _GeneralInputs();

    expect(input.validate(h.controller, context), isTrue);

    input.nameController.first.text = '';
    await _expectWarning(tester, context,
        input.validate(h.controller, context), 'please_enter_product_name');
    input.nameController = [];
    expect(input.validate(h.controller, context), isTrue);
    input.nameController = [TextEditingController(text: 'Camera')];

    input.descriptionController.first.text = '';
    await _expectWarning(tester, context,
        input.validate(h.controller, context), 'please_input_all_des');
    input.descriptionController = [];
    expect(input.validate(h.controller, context), isTrue);
    input.descriptionController = [TextEditingController(text: 'Description')];

    input.selectedProductType = null;
    await _expectWarning(tester, context,
        input.validate(h.controller, context), 'please_select_product_type');
    input.selectedProductType = '';
    await _expectWarning(tester, context,
        input.validate(h.controller, context), 'please_select_product_type');
    input.selectedProductType = 'physical';

    input.selectedCategory = null;
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'select_a_category');
    input.selectedCategory = '';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'select_a_category');
    input.selectedCategory = 'Cameras';

    input.selectedBrand = null;
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_select_brand');
    input.selectedBrand = '';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_select_brand');
    input.selectedBrand = 'Sony';

    input.selectedItemCondition = null;
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_select_item_condition');
    input.selectedItemCondition = '';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_select_item_condition');
    input.selectedItemCondition = 'new';

    input.shippingFeeController.text = '   ';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'enter_shipping_cost');
    input.shippingFeeController.text = '10';

    input.returnPolicyController.text = '  ';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_return_policy');
    input.returnPolicyController.text = '7 days';

    input.thumbnailFile = null;
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'upload_thumbnail_image');
    input.auctionProduct =
        AuctionProduct(thumbnailFullUrl: ImageFullUrl(path: 'existing.png'));
    expect(input.validate(h.controller, context), isTrue);
    input.auctionProduct =
        AuctionProduct(thumbnailFullUrl: ImageFullUrl(path: '   '));
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'upload_thumbnail_image');
    input.auctionProduct = null;
    input.thumbnailFile = XFile('thumb.png');

    input.additionalImages = [];
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'upload_product_image');
    input.auctionProduct = AuctionProduct(additionalImageFullUrls: [
      ImageFullUrl(path: 'existing.png'),
      ImageFullUrl(path: ''),
    ]);
    expect(input.validate(h.controller, context), isTrue);
    input.auctionProduct = AuctionProduct(additionalImageFullUrls: [
      ImageFullUrl(path: '   '),
    ]);
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'upload_product_image');
    input.auctionProduct = AuctionProduct(additionalImageFullUrls: null);
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'upload_product_image');
    input.auctionProduct = null;
    input.additionalImages = [XFile('image.png')];

    input.videoLinkController.text = '   ';
    expect(input.validate(h.controller, context), isTrue);
    input.videoLinkController.text = 'https://youtube.com/watch?v=1';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'provide_embedded_link');
    input.videoUploadType = VideoUploadType.file;
    expect(input.validate(h.controller, context), isTrue);
    input.videoUploadType = VideoUploadType.link;
    input.videoLinkController.text = 'https://youtube.com/embed/abc';
    expect(input.validate(h.controller, context), isTrue);
  });

  testWidgets('validateAuctionInfo validates money, taxes and schedule',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));
    final input = _AuctionInputs();

    expect(input.validate(h.controller, context), isTrue);

    input.startPriceController.text = '   ';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_start_price');
    input.startPriceController.text = 'abc';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_valid_start_price');
    input.startPriceController.text = '0';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_valid_start_price');
    input.startPriceController.text = '-5';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_valid_start_price');
    input.startPriceController.text = '100';

    input.minimumIncrementController.text = '';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_minimum_increment');
    input.minimumIncrementController.text = '0';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_valid_minimum_increment');
    input.minimumIncrementController.text = 'x';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_valid_minimum_increment');
    input.minimumIncrementController.text = '5';

    input.maximumDecrementController.text = ' ';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_maximum_decrement');
    input.maximumDecrementController.text = '0';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_valid_maximum_decrement');
    input.maximumDecrementController.text = '-1';
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_enter_valid_maximum_decrement');
    input.maximumDecrementController.text = '2';

    input.selectedVatTaxRate = null;
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_add_your_product_tax');
    input.selectedVatTaxRate = [];
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_add_your_product_tax');
    input.selectedVatTaxRate = [TaxVatModel(id: 1)];

    final start = input.startTime;
    input.startTime = null;
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_select_start_time');
    input.startTime = start;

    final end = input.endTime;
    input.endTime = null;
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'please_select_end_time');
    input.endTime = start;
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'end_time_must_be_after_start_time');
    input.endTime = start!.subtract(const Duration(days: 1));
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'end_time_must_be_after_start_time');
    input.endTime = end;

    input.startTime = DateTime.now().subtract(const Duration(hours: 1));
    await _expectWarning(tester, context, input.validate(h.controller, context),
        'start_time_must_be_in_future');
    input.startTime = DateTime.now().add(const Duration(days: 2));
    input.endTime = DateTime.now().add(const Duration(days: 3));
    expect(input.validate(h.controller, context), isTrue);
  });

  testWidgets('validateSeoInfo requires meta title and description',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));
    final title = TextEditingController(text: 'SEO Title');
    final description = TextEditingController(text: 'SEO Description');

    bool validate() => h.controller.validateSeoInfo(
          context,
          metaTitleController: title,
          metaDescriptionController: description,
        );

    expect(validate(), isTrue);

    title.text = '  ';
    await _expectWarning(
        tester, context, validate(), 'please_enter_meta_title');
    title.text = 'SEO Title';

    description.text = '';
    await _expectWarning(
        tester, context, validate(), 'please_enter_meta_description');
    description.text = 'SEO Description';
    expect(validate(), isTrue);
  });

  testWidgets('addAuctionProduct submits parsed payload and resets media',
      (tester) async {
    final h = await _mount(
      tester,
      categories: [
        CategoryModel(id: 7, name: 'Cameras'),
        CategoryModel(id: 8, name: 'Phones'),
      ],
      brands: [
        BrandModel(id: 3, name: 'Sony'),
        BrandModel(id: 4, name: 'LG'),
      ],
    );
    final context = tester.element(find.byType(Scaffold));
    final thumb = XFile('thumb.png');
    final images = [XFile('img1.png'), XFile('img2.png')];
    final metaFile = XFile('meta.png');
    h.media.thumbnail = thumb;
    h.media.images = images;
    h.media.metaFile = metaFile;
    h.media.retained = ['old.png'];

    final input = _SubmitInputs()
      ..nameController = [
        TextEditingController(text: '  Title One  '),
        TextEditingController(text: ' Title Two '),
      ]
      ..descriptionController = [
        TextEditingController(text: ' Desc 1 '),
        TextEditingController(text: ' Desc 2 '),
      ]
      ..languageList = ['en', 'ar']
      ..selectedCategory = 'Cameras'
      ..selectedBrand = 'Sony'
      ..selectedProductType = 'Physical'
      ..selectedItemCondition = ' Used '
      ..shippingFeeController.text = ' 15.5 '
      ..returnPolicyController.text = ' 7 days '
      ..videoLinkController.text = ' https://youtube.com/embed/abc '
      ..startPriceController.text = ' 100 '
      ..minimumIncrementController.text = ' 5 '
      ..maximumDecrementController.text = ' 2.5 '
      ..selectedVatTax = [
        TaxVatModel(id: 10),
        TaxVatModel(name: 'without id'),
        TaxVatModel(id: 11),
      ]
      ..startTime = DateTime(2027, 1, 10, 12, 30)
      ..endTime = DateTime(2027, 1, 15, 12, 30)
      ..metaTitleController.text = ' SEO Title '
      ..metaDescriptionController.text = '   '
      ..metaIndex = 'index'
      ..metaNoFollow = 'nofollow'
      ..metaNoImageIndex = '1'
      ..metaNoArchive = '1'
      ..metaNoSnippet = '1'
      ..metaMaxSnippet = '1'
      ..metaMaxSnippetValue = '3'
      ..metaMaxVideoPreview = '1'
      ..metaMaxVideoPreviewValue = '2'
      ..metaMaxImagePreview = '1'
      ..metaMaxImagePreviewValue = 'large'
      ..metaImage = 'fallback.png'
      ..currentCurrencyCode = 'EGP'
      ..tags = 'camera, lens';
    h.service.response = _ok({'message': 'ok'});
    var notifications = 0;
    h.controller.addListener(() => notifications++);

    final response = await input.submit(h.controller, context);
    await tester.pump();

    expect(response, same(h.service.response));
    expect(h.controller.isLoading, isFalse);
    expect(notifications, greaterThan(0));
    expect(h.media.resetCalls, 1);

    final call = h.service.calls.single;
    final model = call['addAuctionProduct'] as AddAuctionProductModel;
    expect(model.titleList, ['Title One', 'Title Two']);
    expect(model.descriptionList, ['Desc 1', 'Desc 2']);
    expect(model.languageList, same(input.languageList));
    expect(model.videoUrl, 'https://youtube.com/embed/abc');
    expect(model.videoType, 'youtube_link');
    expect(call['categoryId'], 7);
    expect(call['brandId'], 3);
    expect(call['productType'], 'physical');
    expect(call['itemCondition'], 'Used');
    expect(call['entryFee'], 0);
    expect(call['startingPrice'], 100.0);
    expect(call['minimumIncrementAmount'], 5.0);
    expect(call['maximumDecrementAmount'], 2.5);
    expect(call['startTime'], '2027-01-10 12:30:00');
    expect(call['endTime'], '2027-01-15 12:30:00');
    expect(call['duration'], 5);
    expect(call['status'], 1);
    expect(call['shippingFee'], 15.5);
    expect(call['returnPolicy'], '7 days');
    expect(call['thumbnail'], same(thumb));
    expect((call['images'] as List<XFile>).map((e) => e.path).toList(),
        ['img1.png', 'img2.png']);
    expect(call['videoType'], 'youtube_link');
    expect(call['youtubeVideo'], 'https://youtube.com/embed/abc');
    expect(call['customerVideo'], isNull);
    expect(call['taxIds'], [10, 11]);
    expect(call['metaTitle'], 'SEO Title');
    expect(call['metaDescription'], isNull);
    expect(call['metaIndex'], 'index');
    expect(call['metaNoFollow'], 'nofollow');
    expect(call['metaNoImageIndex'], '1');
    expect(call['metaNoArchive'], '1');
    expect(call['metaNoSnippet'], '1');
    expect(call['metaMaxSnippet'], '1');
    expect(call['metaMaxSnippetValue'], '3');
    expect(call['metaMaxVideoPreview'], '1');
    expect(call['metaMaxVideoPreviewValue'], '2');
    expect(call['metaMaxImagePreview'], '1');
    expect(call['metaMaxImagePreviewValue'], 'large');
    expect(call['metaImageFile'], same(metaFile));
    expect(call['metaImage'], 'meta.png');
    expect(call['update'], isFalse);
    expect(call['auctionId'], isNull);
    expect(call['retainedImages'], isNull);
    expect(call['currentCurrencyCode'], 'EGP');
    expect(call['tags'], 'camera, lens');
    expect(call['isRelaunch'], isFalse);
    expect(find.text('product_added_successfully'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();
  });

  testWidgets('addAuctionProduct falls back for missing lookups and duration',
      (tester) async {
    final h = await _mount(
      tester,
      categories: [CategoryModel(id: 7, name: 'Cameras')],
      brands: [BrandModel(id: 3, name: 'Sony')],
    );
    final context = tester.element(find.byType(Scaffold));
    h.media.thumbnail = XFile('thumb.png');
    h.media.images = [XFile('image.png')];
    final input = _SubmitInputs()
      ..selectedCategory = 'Missing category'
      ..selectedBrand = 'Missing brand'
      ..selectedProductType = null
      ..selectedItemCondition = null
      ..metaTitleController.text = '  '
      ..metaDescriptionController.text = ''
      ..selectedVatTax = null
      ..startTime = DateTime(2027, 1, 10, 10)
      ..endTime = DateTime(2027, 1, 10, 11)
      ..metaImage = 'fallback-meta.png';
    h.service.response = _ok({'message': 'ok'});

    await input.submit(h.controller, context);
    await tester.pump();

    final call = h.service.calls.single;
    expect(call['categoryId'], 0);
    expect(call['brandId'], isNull);
    expect(call['productType'], 'physical');
    expect(call['itemCondition'], '');
    expect(call['duration'], 1);
    expect(call['taxIds'], isNull);
    expect(call['metaTitle'], isNull);
    expect(call['metaDescription'], isNull);
    expect(call['metaImageFile'], isNull);
    expect(call['metaImage'], 'fallback-meta.png');
    expect(call['videoType'], 'youtube_link');
    expect(call['youtubeVideo'], isNull);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();

    // Null controller lists leave the fallback ids untouched.
    h.category.categoryList = null;
    h.product.brandList = null;
    await input.submit(h.controller, context);
    await tester.pump();
    expect(h.service.calls.last['categoryId'], 0);
    expect(h.service.calls.last['brandId'], isNull);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();
  });

  testWidgets('addAuctionProduct rejects create without thumbnail or images',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));
    final input = _SubmitInputs();
    var notifications = 0;
    h.controller.addListener(() => notifications++);

    h.media.thumbnail = null;
    h.media.images = [XFile('image.png')];
    final first = await input.submit(h.controller, context);
    await tester.pump();
    expect(first, isNull);
    expect(h.service.calls, isEmpty);
    expect(h.controller.isLoading, isFalse);
    expect(h.media.resetCalls, 0);
    expect(notifications, 2);
    expect(find.text('upload_thumbnail_image'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();

    h.media.thumbnail = XFile('thumb.png');
    h.media.images = [];
    notifications = 0;
    final second = await input.submit(h.controller, context);
    await tester.pump();
    expect(second, isNull);
    expect(h.service.calls, isEmpty);
    expect(h.controller.isLoading, isFalse);
    expect(notifications, 2);
    expect(find.text('upload_product_image'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();
  });

  testWidgets('addAuctionProduct permits update without media and forwards video',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));
    final video = XFile('clip.mp4');
    h.media.media =
        MediaFileModel(file: video, thumbnailPath: 'thumb.png', isVideo: true);
    h.media.retained = ['keep.png'];
    final input = _SubmitInputs()
      ..update = true
      ..videoUploadType = VideoUploadType.file
      ..videoLinkController.text = 'https://youtube.com/embed/update'
      ..metaImage = 'fallback.png';
    h.service.response = _ok({'message': 'ok'});

    await input.submit(h.controller, context);
    await tester.pump();

    final call = h.service.calls.single;
    expect(call['thumbnail'], isNull);
    expect(call['images'], isNull);
    expect(call['retainedImages'], ['keep.png']);
    expect(call['videoType'], 'custom_video');
    expect(call['youtubeVideo'], 'https://youtube.com/embed/update');
    expect(call['customerVideo'], same(video));
    expect(call['metaImageFile'], isNull);
    expect(call['metaImage'], 'fallback.png');
    expect(call['update'], isTrue);
    expect(call['auctionId'], isNull);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();

    // auctionId alone also switches to update mode.
    h.media.media = null;
    final auctionIdInput = _SubmitInputs()
      ..auctionId = 99
      ..videoUploadType = VideoUploadType.file
      ..videoLinkController.text = 'https://youtube.com/embed/custom';
    await auctionIdInput.submit(h.controller, context);
    await tester.pump();
    final second = h.service.calls.last;
    expect(second['retainedImages'], ['keep.png']);
    expect(second['videoType'], 'custom_video');
    expect(second['youtubeVideo'], 'https://youtube.com/embed/custom');
    expect(second['customerVideo'], isNull);
    expect(second['update'], isFalse);
    expect(second['auctionId'], 99);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();
  });

  testWidgets('addAuctionProduct reports relaunch success and error responses',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));
    h.media.thumbnail = XFile('thumb.png');
    h.media.images = [XFile('image.png')];

    final relaunch = _SubmitInputs()..isRelaunch = true;
    h.service.response = _ok({'message': 'ok'});
    final relaunchResponse = await relaunch.submit(h.controller, context);
    await tester.pump();
    expect(relaunchResponse, same(h.service.response));
    expect(find.text('auction_relaunched_successfully'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();

    // 200 with non-empty errors list: server message, no media reset.
    h.media.resetCalls = 0;
    final errorInput = _SubmitInputs();
    h.service.response = _ok({
      'errors': [
        {'message': 'Duplicate auction'}
      ]
    });
    final errorResponse = await errorInput.submit(h.controller, context);
    await tester.pump();
    expect(errorResponse, same(h.service.response));
    expect(h.controller.isLoading, isFalse);
    expect(h.media.resetCalls, 0);
    expect(find.text('Duplicate auction'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();

    // Missing message falls back to a generic error string.
    h.service.response = _ok({
      'errors': [{}]
    });
    await errorInput.submit(h.controller, context);
    await tester.pump();
    expect(find.text('Error occurred'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();

    // Empty errors list is treated as success.
    h.service.response = _ok({'errors': []});
    await errorInput.submit(h.controller, context);
    await tester.pump();
    expect(h.media.resetCalls, 1);
    expect(find.text('product_added_successfully'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();

    // Non-200 response goes through ApiChecker.
    h.service.response = _status(422, {'message': 'bad'}, error: 'invalid auction');
    final statusResponse = await errorInput.submit(h.controller, context);
    await tester.pump();
    expect(statusResponse, same(h.service.response));
    expect(h.controller.isLoading, isFalse);
    expect(h.media.resetCalls, 1);
    expect(find.text('invalid auction'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();

    // Thrown error keeps data and reports failure.
    h.service.error = StateError('network down');
    final thrownResponse = await errorInput.submit(h.controller, context);
    await tester.pump();
    expect(thrownResponse, isNull);
    expect(h.controller.isLoading, isFalse);
    expect(h.media.resetCalls, 1);
    expect(find.text('product_add_failed'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();
  });

  testWidgets('addAuctionProduct keeps the response when response parsing throws',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));
    h.media.thumbnail = XFile('thumb.png');
    h.media.images = [XFile('image.png')];
    final input = _SubmitInputs();
    h.service.response = _ok({'errors': 'malformed'});

    final response = await input.submit(h.controller, context);
    await tester.pump();

    expect(response, same(h.service.response));
    expect(h.controller.isLoading, isFalse);
    expect(h.media.resetCalls, 0);
    expect(find.text('product_add_failed'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();
  });
}
