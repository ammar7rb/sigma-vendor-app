import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_contoller.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/auction_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_tax_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/brand_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/category_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/tax_vat_model.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_media_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/auction_ai_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/add_auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/services/add_auction_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/services/auction_ai_service_interface.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/services/auction_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/shipping/controllers/shipping_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart' as cfg;
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

ApiResponse ok(dynamic data, [int statusCode = 200]) => ApiResponse.withSuccess(
      Response(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: statusCode,
        data: data,
      ),
    );

class AuctionKeyLabels extends AppLocalization {
  AuctionKeyLabels(super.locale);
  @override
  String? translate(String? key) => key;
}

class AuctionKeyLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const AuctionKeyLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(AuctionKeyLabels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

cfg.ConfigModel testConfig({
  List<cfg.Language>? languages,
  bool aiEnabled = false,
  double? auctionEntryFeeAmount,
  String? currencyCode = 'EGP',
  bool digitalPayment = false,
  bool cashOnDelivery = false,
  bool walletStatus = false,
  cfg.OfflinePayment? offlinePayment,
}) {
  final config = cfg.ConfigModel(
    languageList: languages ?? [cfg.Language(code: 'en', name: 'English')],
    currencyList: [
      cfg.CurrencyList(
        id: 1,
        code: currencyCode,
        symbol: 'EGP',
        exchangeRate: 1.0,
      ),
    ],
    systemDefaultCurrency: 1,
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
    digitalPayment: digitalPayment,
    cashOnDelivery: cashOnDelivery,
  );
  config.isAiFeatureActive = aiEnabled ? 1 : 0;
  config.currencySymbolPosition = 'right';
  config.walletStatus = walletStatus;
  config.offlinePayment = offlinePayment;
  config.auctionEntryFeeAmount = auctionEntryFeeAmount;
  config.systemGeneralFileUploadMaxSize = 10;
  return config;
}

class FakeSplashController extends Fake
    with ChangeNotifier
    implements SplashController {
  FakeSplashController(this._config);
  final cfg.ConfigModel? _config;
  @override
  cfg.ConfigModel? get configModel => _config;
  @override
  cfg.CurrencyList get myCurrency =>
      _config?.currencyList?.first ??
      cfg.CurrencyList(id: 1, symbol: 'EGP', code: 'EGP', exchangeRate: 1.0);
  @override
  cfg.CurrencyList get usdCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', code: 'EGP', exchangeRate: 1.0);
  @override
  cfg.CurrencyList get defaultCurrency => myCurrency;
  @override
  List<cfg.ColorList>? get colorList => const [];
}

class FakeThemeController extends Fake
    with ChangeNotifier
    implements ThemeController {
  FakeThemeController({this.dark = false});
  bool dark;
  @override
  bool get darkTheme => dark;
}

class FakeLocalizationController extends Fake
    with ChangeNotifier
    implements LocalizationController {
  FakeLocalizationController([this.locale = const Locale('en', 'US')]);
  @override
  final Locale locale;
  @override
  int? get languageIndex => 0;
  @override
  bool get isLtr => locale.languageCode != 'ar';
}

class FakeCategoryController extends Fake
    with ChangeNotifier
    implements CategoryController {
  FakeCategoryController({this.list});
  List<CategoryModel>? list;
  final List<String> calls = [];
  @override
  List<CategoryModel>? get categoryList => list;
  @override
  int? get categoryIndex => 1;
  @override
  int? get subCategoryIndex => 0;
  @override
  Future<void> getCategoryList(
      BuildContext context, Product? product, String language) async {
    calls.add(language);
  }
}

class FakeProductController extends Fake
    with ChangeNotifier
    implements ProductController {
  FakeProductController({this.brands});
  List<BrandModel>? brands;
  final List<String> calls = [];
  @override
  List<BrandModel>? get brandList => brands;
  @override
  Future<void> getBrandList(BuildContext context, String language) async {
    calls.add(language);
  }
}

class FakeTaxController extends Fake
    with ChangeNotifier
    implements AddProductTaxController {
  int getCalls = 0;
  List<TaxVatModel> taxes = const [];
  final List<TaxVatModel> _selected = [];
  @override
  List<TaxVatModel> get taxVatList => taxes;
  @override
  List<TaxVatModel> get selectedTaxList => _selected;
  @override
  bool isSelected(TaxVatModel taxVatModel) =>
      _selected.any((t) => t.id == taxVatModel.id);
  @override
  void addToSelectedTaxList(TaxVatModel taxVatModel) {
    _selected.add(taxVatModel);
    notifyListeners();
  }
  @override
  void removeToSelectedTaxList(TaxVatModel taxVatModel, int index) {
    _selected.removeAt(index);
    notifyListeners();
  }
  @override
  Future<void> getTaxVatList() async {
    getCalls++;
  }
}

class FakeShippingController extends Fake
    with ChangeNotifier
    implements ShippingController {
  @override
  bool get isLoading => false;
}

class FakeAuthController extends Fake
    with ChangeNotifier
    implements AuthController {
  FakeAuthController({this.loggedIn = false});
  bool loggedIn;
  final List<String> languages = [];
  @override
  bool isLoggedIn() => loggedIn;
  @override
  String getUserToken() => 'vendor-token';
  @override
  Future<void> setCurrentLanguage(String currentLanguage) async {
    languages.add(currentLanguage);
  }
}

class FakeAuctionProductService implements AuctionProductServiceInterface {
  final List<Map<String, dynamic>> detailsCalls = [];
  final List<Map<String, dynamic>> bidCalls = [];
  final List<Map<String, dynamic>> addressCalls = [];
  final List<Map<String, dynamic>> payCommissionCalls = [];
  final List<Map<String, dynamic>> trackingCalls = [];
  final List<Map<String, dynamic>> paymentStatusCalls = [];
  final List<Map<String, dynamic>> deliveryStatusCalls = [];
  final List<Map<String, dynamic>> listCalls = [];
  final List<Map<String, dynamic>> requestListCalls = [];
  final List<int> deleteCalls = [];
  final List<int> toggleCalls = [];
  final List<int> invoiceCalls = [];

  ApiResponse? detailsResponse = ok({'product': null});
  Completer<ApiResponse>? detailsCompleter;
  ApiResponse? bidResponse =
      ok({'total_size': 0, 'limit': 10, 'offset': 1, 'bids': []});
  Completer<ApiResponse>? bidCompleter;
  ApiResponse? deleteResponse = ok({'status': 200});
  Completer<ApiResponse>? deleteCompleter;
  ApiResponse? toggleResponse = ok({'status': 200});
  ApiResponse? addressResponse = ok({'status': 200});
  Completer<ApiResponse>? addressCompleter;
  ApiResponse? payCommissionResponse = ok({'redirect_link': ''});
  Completer<ApiResponse>? payCommissionCompleter;
  ApiResponse? trackingResponse = ok({'status': 200});
  ApiResponse? paymentStatusResponse = ok({'status': 200});
  ApiResponse? deliveryStatusResponse = ok({'status': 200});
  ApiResponse? listResponse = ok({'total_size': 0, 'offset': 1, 'products': []});
  ApiResponse? requestListResponse =
      ok({'total_size': 0, 'offset': 1, 'products': []});
  ApiResponse? invoiceResponse = ApiResponse.withError('invoice-failed');

  Future<dynamic> _reply(ApiResponse? response,
      Completer<ApiResponse>? completer) {
    if (completer != null) return completer.future;
    return Future.value(response ?? ApiResponse.withError('not-configured'));
  }

  @override
  Future<dynamic> getAuctionProductDetails(int id,
      {String auctionStatus = ''}) {
    detailsCalls.add({'id': id, 'auctionStatus': auctionStatus});
    return _reply(detailsResponse, detailsCompleter);
  }

  @override
  Future<dynamic> getBidList(int auctionProductId,
      {int limit = 10, int offset = 1}) {
    bidCalls.add({'id': auctionProductId, 'limit': limit, 'offset': offset});
    return _reply(bidResponse, bidCompleter);
  }

  @override
  Future<dynamic> deleteAuctionProduct(int id) {
    deleteCalls.add(id);
    return _reply(deleteResponse, deleteCompleter);
  }

  @override
  Future<dynamic> toggleAuctionStatus(int id) {
    toggleCalls.add(id);
    return Future.value(toggleResponse);
  }

  @override
  Future<dynamic> updateAuctionAddress({
    required int auctionProductId,
    required String addressType,
    String? contactPersonName,
    String? phone,
    String? city,
    String? zip,
    String? email,
    String? address,
    String? country,
  }) {
    addressCalls.add({
      'auctionProductId': auctionProductId,
      'addressType': addressType,
      'contactPersonName': contactPersonName,
      'phone': phone,
      'city': city,
      'zip': zip,
      'email': email,
      'address': address,
      'country': country,
    });
    return _reply(addressResponse, addressCompleter);
  }

  @override
  Future<dynamic> payCommission(int id, Map<String, dynamic> data) {
    payCommissionCalls.add({'id': id, 'data': Map<String, dynamic>.from(data)});
    return _reply(payCommissionResponse, payCommissionCompleter);
  }

  @override
  Future<dynamic> uploadTrackingUrl(int auctionProductId, String trackingUrl) {
    trackingCalls
        .add({'id': auctionProductId, 'trackingUrl': trackingUrl});
    return Future.value(trackingResponse);
  }

  @override
  Future<dynamic> updatePaymentStatus(int id,
      {required String paymentStatus}) {
    paymentStatusCalls.add({'id': id, 'paymentStatus': paymentStatus});
    return Future.value(paymentStatusResponse);
  }

  @override
  Future<dynamic> updateDeliveryStatus(int id,
      {required String deliveryStatus}) {
    deliveryStatusCalls.add({'id': id, 'deliveryStatus': deliveryStatus});
    return Future.value(deliveryStatusResponse);
  }

  @override
  Future<dynamic> getAuctionList({
    required int offset,
    String auctionStatus = '',
    String search = '',
    int limit = 10,
    Map<String, dynamic> extraParams = const {},
  }) {
    listCalls.add({
      'offset': offset,
      'auctionStatus': auctionStatus,
      'search': search,
      'limit': limit,
      'extraParams': extraParams,
    });
    return Future.value(listResponse);
  }

  @override
  Future<dynamic> getAuctionProductList({
    required int offset,
    required String approvalStatus,
    int limit = 10,
  }) {
    requestListCalls
        .add({'offset': offset, 'approvalStatus': approvalStatus});
    return Future.value(requestListResponse);
  }

  @override
  Future<dynamic> submitWithdrawRequest(Map<String, dynamic> data) =>
      Future.value(ok({'status': 200}));

  @override
  Future<dynamic> getAuctionInvoice(int auctionId) {
    invoiceCalls.add(auctionId);
    return Future.value(invoiceResponse);
  }

  @override
  Future<dynamic> getSalesReport({
    required int offset,
    String dateType = '',
    String? from,
    String? to,
    String search = '',
    int limit = 10,
  }) =>
      Future.value(ok({'total_size': 0, 'offset': 1, 'auctions': []}));

  @override
  Future<dynamic> getAuctionVatReport({
    required int limit,
    required int offset,
    String? startDate,
    String? endDate,
  }) =>
      Future.value(ok({'total_size': 0, 'offset': 1, 'order_transactions': []}));

  @override
  Future<dynamic> cancelAuctionProduct(int id) =>
      Future.value(ok({'status': 200}));
}

class FakeAddAuctionProductService
    implements AddAuctionProductServiceInterface {
  final List<Map<String, dynamic>> calls = [];
  ApiResponse? response = ok({'status': 200});
  Completer<ApiResponse>? completer;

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
  }) {
    calls.add({
      'titleList': addAuctionProduct.titleList,
      'descriptionList': addAuctionProduct.descriptionList,
      'languageList': addAuctionProduct.languageList,
      'videoUrl': addAuctionProduct.videoUrl,
      'videoType': addAuctionProduct.videoType,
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
      'thumbnail': thumbnail?.path,
      'images': images?.map((e) => e.path).toList(),
      'videoTypeArg': videoType,
      'youtubeVideo': youtubeVideo,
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
      'metaImage': metaImage,
      'update': update,
      'auctionId': auctionId,
      'retainedImages': retainedImages,
      'currentCurrencyCode': currentCurrencyCode,
      'tags': tags,
      'isRelaunch': isRelaunch,
    });
    if (completer != null) return completer!.future;
    return Future.value(response ?? ok({'status': 200}));
  }
}

class FakeAuctionAiService implements AuctionAiServiceInterface {
  ApiResponse? metaSeoResponse;
  Completer<ApiResponse>? metaSeoCompleter;
  ApiResponse? generalResponse;
  Completer<ApiResponse>? generalCompleter;
  ApiResponse? shippingResponse;
  Completer<ApiResponse>? shippingCompleter;
  ApiResponse? infoResponse = ok({
    'success': true,
    'data': {'data': null},
  });
  Completer<ApiResponse>? infoCompleter;
  ApiResponse? limitCheckResponse = ok({'message': 'Success', 'data': 7});
  final List<Map<String, String>> metaSeoCalls = [];
  final List<Map<String, String>> generalCalls = [];
  final List<Map<String, String>> shippingCalls = [];
  final List<Map<String, String>> infoCalls = [];
  int limitCheckCalls = 0;

  Future<dynamic> _reply(ApiResponse? response,
      Completer<ApiResponse>? completer) {
    if (completer != null) return completer.future;
    return Future.value(response ?? ApiResponse.withError('not-configured'));
  }

  @override
  Future<dynamic> generateMetaSeoData({
    required String title,
    required String description,
  }) {
    metaSeoCalls.add({'title': title, 'description': description});
    return _reply(metaSeoResponse, metaSeoCompleter);
  }

  @override
  Future<dynamic> generateGeneralData({
    required String title,
    required String description,
    required String langCode,
  }) {
    generalCalls
        .add({'title': title, 'description': description, 'langCode': langCode});
    return _reply(generalResponse, generalCompleter);
  }

  @override
  Future<dynamic> generateShippingData({
    required String title,
    required String description,
    required String langCode,
  }) {
    shippingCalls
        .add({'title': title, 'description': description, 'langCode': langCode});
    return _reply(shippingResponse, shippingCompleter);
  }

  @override
  Future<dynamic> generateLimitCheck() async {
    limitCheckCalls++;
    return limitCheckResponse!;
  }

  @override
  Future<dynamic> generateAuctionTitle({
    required String title,
    required String langCode,
  }) =>
      Future.value(ok({'success': true, 'data': {'data': []}}));

  @override
  Future<dynamic> generateAuctionDescription({
    required String title,
    required String langCode,
  }) =>
      Future.value(ok({'success': true, 'data': {'data': ''}}));

  @override
  Future<dynamic> generateAuctionInfoData({
    required String title,
    required String description,
    required String langCode,
  }) {
    infoCalls
        .add({'title': title, 'description': description, 'langCode': langCode});
    return _reply(infoResponse, infoCompleter);
  }

  @override
  Future<dynamic> generateFromImage({required XFile image}) =>
      Future.value(ok({'success': true, 'data': {'data': ''}}));

  @override
  Future<dynamic> generateSetupAutoFill({
    required String name,
    required String langCode,
  }) =>
      Future.value(ok({'success': true, 'data': {'data': {}}}));

  @override
  Future<dynamic> generateTitleSuggestions(
          {required List<String> keywords}) =>
      Future.value(ok({'success': true, 'data': {'data': {'titles': []}}}));
}

class AuctionTestAiController extends AuctionAiController {
  AuctionTestAiController({required super.auctionAiServiceInterface});
  bool metaLoading = false;
  bool addMetaScreenLoading = false;
  bool generalLoading = false;
  bool shippingLoading = false;
  bool descLoadingFlag = false;
  bool basicLoading = false;
  bool autoFillPending = false;
  int consumeAutoFillCalls = 0;

  void emit() => notifyListeners();

  @override
  bool get autoFillAuctionInfoPending => autoFillPending;
  @override
  void consumeAutoFillAuctionInfoPending() {
    consumeAutoFillCalls++;
    autoFillPending = false;
  }

  @override
  bool get metaSeoLoading => metaLoading;
  @override
  bool get addProductMetaScreenLoading => addMetaScreenLoading;
  @override
  bool get generalSetupLoading => generalLoading;
  @override
  bool get shippingSetupLoading => shippingLoading;
  @override
  bool get descLoading => descLoadingFlag;
  @override
  bool get auctionBasicSetupLoading => basicLoading;
}

class AuctionHost {
  AuctionHost({
    cfg.ConfigModel? config,
    bool aiEnabled = false,
    List<cfg.Language>? languages,
    bool loggedIn = true,
    bool walletStatus = false,
    cfg.OfflinePayment? offlinePayment,
    List<CategoryModel>? categories,
    List<BrandModel>? brands,
  }) {
    final cfgModel = config ??
        testConfig(
          aiEnabled: aiEnabled,
          languages: languages,
          walletStatus: walletStatus,
          offlinePayment: offlinePayment,
        );
    splash = FakeSplashController(cfgModel);
    theme = FakeThemeController();
    localization = FakeLocalizationController();
    category = FakeCategoryController(list: categories);
    product = FakeProductController(brands: brands);
    tax = FakeTaxController();
    shipping = FakeShippingController();
    auth = FakeAuthController(loggedIn: loggedIn);
    auctionService = FakeAuctionProductService();
    auctionController =
        AuctionProductController(auctionProductServiceInterface: auctionService);
    addService = FakeAddAuctionProductService();
    addController = AddAuctionProductController(
        addAuctionProductServiceInterface: addService);
    mediaController = AddAuctionProductMediaController();
    aiService = FakeAuctionAiService();
    aiController = AuctionTestAiController(auctionAiServiceInterface: aiService);
  }

  late final FakeSplashController splash;
  late final FakeThemeController theme;
  late final FakeLocalizationController localization;
  late final FakeCategoryController category;
  late final FakeProductController product;
  late final FakeTaxController tax;
  late final FakeShippingController shipping;
  late final FakeAuthController auth;
  late final FakeAuctionProductService auctionService;
  late final AuctionProductController auctionController;
  late final FakeAddAuctionProductService addService;
  late final AddAuctionProductController addController;
  late final AddAuctionProductMediaController mediaController;
  late final FakeAuctionAiService aiService;
  late final AuctionTestAiController aiController;

  void dispose() {
    splash.dispose();
    theme.dispose();
    localization.dispose();
    category.dispose();
    product.dispose();
    tax.dispose();
    shipping.dispose();
    auth.dispose();
    auctionController.dispose();
    addController.dispose();
    mediaController.dispose();
    aiController.dispose();
  }

  List<ChangeNotifierProvider> get providers => [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
        ChangeNotifierProvider<LocalizationController>.value(
            value: localization),
        ChangeNotifierProvider<CategoryController>.value(value: category),
        ChangeNotifierProvider<ProductController>.value(value: product),
        ChangeNotifierProvider<AddProductTaxController>.value(value: tax),
        ChangeNotifierProvider<ShippingController>.value(value: shipping),
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<AuctionProductController>.value(
            value: auctionController),
        ChangeNotifierProvider<AddAuctionProductController>.value(
            value: addController),
        ChangeNotifierProvider<AddAuctionProductMediaController>.value(
            value: mediaController),
        ChangeNotifierProvider<AuctionAiController>.value(value: aiController),
      ];

  Future<void> pump(WidgetTester tester, Widget home, {bool wrapHome = true}) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MultiProvider(
      providers: providers,
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AuctionKeyLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: wrapHome ? home : null,
      ),
    ));
  }
}
