import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart' hide Tags;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_tax_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/add_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attr.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attribute_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_seo_screen.dart';
import 'package:sixvalley_vendor_app/features/ai/controllers/ai_controller.dart';
import 'package:sixvalley_vendor_app/features/ai/domain/models/genara_setup_model.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/category_model.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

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
  bool shouldReload(covariant _KeyLabelsDelegate oldDelegate) => false;
}

class _FakeProductService extends Fake
    implements AddProductServiceInterface {
  int addProductCalls = 0;
  Product? lastProduct;
  AddProductModel? lastAddProduct;
  List<String?>? lastTags;
  bool? lastIsAdd;
  String? lastThumbnail;
  String? lastMetaImage;

  @override
  Future<dynamic> addProduct(
    Product product,
    AddProductModel addProduct,
    Map<String, dynamic> attributes,
    List<Map<String, dynamic>>? productImages,
    String? thumbnail,
    String? metaImage,
    bool isAdd,
    bool isActiveColor,
    List<ColorImage> colorImageObject,
    List<String?> tags,
    String? digitalFileReady,
    DigitalVariationModel? digitalVariationModel,
    bool? isDigitalVariationActive,
    String? token,
  ) async {
    addProductCalls++;
    lastProduct = product;
    lastAddProduct = addProduct;
    lastTags = tags;
    lastIsAdd = isAdd;
    lastThumbnail = thumbnail;
    lastMetaImage = metaImage;
    return ApiResponse.withError('stop-on-screen');
  }
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  cfg.ConfigModel get configModel => cfg.ConfigModel(
        languageList: [cfg.Language(code: 'ar')],
        currencyList: [
          cfg.CurrencyList(id: 1, symbol: 'ج.م', exchangeRate: 1.0)
        ],
        systemDefaultCurrency: 1,
        currencyModel: 'single_currency',
        decimalPointSettings: 2,
      );

  @override
  cfg.CurrencyList get myCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'ج.م', exchangeRate: 1.0);

  @override
  cfg.CurrencyList get usdCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'ج.م', exchangeRate: 1.0);

  @override
  cfg.CurrencyList get defaultCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'ج.م', exchangeRate: 1.0);

  @override
  List<cfg.ColorList>? get colorList => const [];
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeAi extends Fake with ChangeNotifier implements AiController {
  _FakeAi({this.generalSetupModel, this.requestTypeImage = false});

  @override
  GeneralSetupModel? generalSetupModel;

  @override
  bool requestTypeImage;

  @override
  bool get addProductMetaScreenLoading => false;

  @override
  bool get titleLoading => false;

  @override
  bool get descLoading => false;

  int generateCalls = 0;
  String? lastTitle;
  String? lastDescription;
  bool? lastFormInit;
  bool? lastIsActive;
  int setRequestCalls = 0;
  bool? lastSetRequestType;
  bool? lastWillUpdate;

  @override
  Future<void> generateMetaSeoSetup({
    required String title,
    required String description,
    required TextEditingController seoTitleController,
    required TextEditingController seoDescriptionController,
    bool formInit = false,
    bool Function()? isActive,
  }) async {
    generateCalls++;
    lastTitle = title;
    lastDescription = description;
    lastFormInit = formInit;
    lastIsActive = isActive?.call();
    seoTitleController.text = 'ai title';
    seoDescriptionController.text = 'ai description';
  }

  @override
  void setRequestType(bool type, {bool willUpdate = true}) {
    setRequestCalls++;
    requestTypeImage = type;
    lastSetRequestType = type;
    lastWillUpdate = willUpdate;
  }
}

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  @override
  String getUserToken() => 'vendor-token';
}

class _FakeDigital extends Fake
    with ChangeNotifier
    implements DigitalProductController {
  int typeIndex = 0;

  @override
  int get digitalProductTypeIndex => typeIndex;

  @override
  List<String> get selectedDigitalVariation => const [];

  @override
  File? get selectedFileForImport => null;

  @override
  void emptyDigitalProductData() {}
}

class _FakeTax extends Fake
    with ChangeNotifier
    implements AddProductTaxController {}

class _FakeShop extends Fake with ChangeNotifier implements ShopController {
  _FakeShop({Map<String, dynamic>? setupGuideApp})
      : _shopModel = ShopModel(setupGuideApp: setupGuideApp);

  final ShopModel? _shopModel;
  int tutorialCalls = 0;
  int setupGuideCalls = 0;

  @override
  ShopModel? get shopModel => _shopModel;

  @override
  void updateTutorialFlow(String key) {
    tutorialCalls++;
    _shopModel?.setupGuideApp?[key] = 1;
    notifyListeners();
  }

  @override
  Future<void> updateSetupGuideApp(String key, int value) async {
    setupGuideCalls++;
  }
}

class _FakeCategory extends Fake
    with ChangeNotifier
    implements CategoryController {
  int subIndex = 0;

  @override
  int? get categoryIndex => 1;

  @override
  int? get subCategoryIndex => subIndex;

  @override
  List<CategoryModel>? get categoryList => [CategoryModel(id: 10, name: 'Medical')];
}

class _SeoFixture {
  _SeoFixture({
    this.product,
    this.addProduct,
    this.slotId,
    this.slotReservationToken,
    this.widgetUnitPrice,
    this.tax,
    this.currentStock,
    this.minimumOrderQuantity,
    this.categoryId = '10',
    this.subCategoryId = '22',
    this.brandyId,
    this.brandName,
    this.unit,
    this.widgetTitle,
    this.widgetDescription,
    GeneralSetupModel? generalSetup,
    bool requestTypeImage = false,
    Map<String, dynamic>? guide,
  }) : service = _FakeProductService() {
    addCtrl = AddProductController(shopServiceInterface: service);
    imgCtrl = AddProductImageController(shopServiceInterface: service);
    varCtrl = VariationController(addProductServiceInterface: service);
    ai = _FakeAi(
        generalSetupModel: generalSetup, requestTypeImage: requestTypeImage);
    shop = _FakeShop(setupGuideApp: guide);
    category = _FakeCategory();
    digital = _FakeDigital();
    splash = _FakeSplash();
    theme = _FakeTheme();
    auth = _FakeAuth();
    taxCtrl = _FakeTax();

    addCtrl.titleControllerList.add(TextEditingController(text: 'منتج'));
    addCtrl.descriptionControllerList.add(TextEditingController(text: 'وصف'));
    addCtrl.productCode.text = '123456';
    addCtrl.noProductionExpiryDates = true;
    addCtrl.unitPriceController.text = '250';
    addCtrl.minimumOrderQuantityController.text = '1';
    addCtrl.shippingCostController.text = '0';
    varCtrl.attributeList!.add(AttributeModel(
      attribute: Attr(id: 0, name: 'Color'),
      active: false,
      controller: TextEditingController(),
      variants: [],
    ));
    varCtrl.totalQuantityController.text = '';
    imgCtrl.withoutColor.add(ImageModel(image: XFile('a.png'), type: 'product'));
  }

  final _FakeProductService service;
  late final AddProductController addCtrl;
  late final AddProductImageController imgCtrl;
  late final VariationController varCtrl;
  late final _FakeAi ai;
  late final _FakeShop shop;
  late final _FakeCategory category;
  late final _FakeDigital digital;
  late final _FakeSplash splash;
  late final _FakeTheme theme;
  late final _FakeAuth auth;
  late final _FakeTax taxCtrl;
  final List<int> tabs = [];

  final Product? product;
  final AddProductModel? addProduct;
  final int? slotId;
  final String? slotReservationToken;
  final String? widgetUnitPrice;
  final List<int?>? tax;
  final String? currentStock;
  final String? minimumOrderQuantity;
  final String? categoryId;
  final String? subCategoryId;
  final String? brandyId;
  final String? brandName;
  final String? unit;
  final String? widgetTitle;
  final String? widgetDescription;

  Future<void> mount(WidgetTester tester) async {
    addTearDown(() {
      addCtrl.dispose();
      imgCtrl.dispose();
      varCtrl.dispose();
      ai.dispose();
      shop.dispose();
      category.dispose();
      digital.dispose();
      splash.dispose();
      theme.dispose();
      auth.dispose();
      taxCtrl.dispose();
    });
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeController>.value(value: theme),
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<AiController>.value(value: ai),
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<DigitalProductController>.value(value: digital),
        ChangeNotifierProvider<AddProductTaxController>.value(value: taxCtrl),
        ChangeNotifierProvider<ShopController>.value(value: shop),
        ChangeNotifierProvider<CategoryController>.value(value: category),
        ChangeNotifierProvider<AddProductController>.value(value: addCtrl),
        ChangeNotifierProvider<AddProductImageController>.value(value: imgCtrl),
        ChangeNotifierProvider<VariationController>.value(value: varCtrl),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          _KeyLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: AddProductSeoScreen(
          product: product,
          addProduct: addProduct,
          slotId: slotId,
          slotReservationToken: slotReservationToken,
          unitPrice: widgetUnitPrice,
          discount: null,
          currentStock: currentStock,
          minimumOrderQuantity: minimumOrderQuantity,
          tax: tax,
          shippingCost: null,
          categoryId: categoryId,
          subCategoryId: subCategoryId,
          subSubCategoryId: null,
          brandyId: brandyId,
          brandName: brandName,
          unit: unit,
          title: widgetTitle,
          description: widgetDescription,
          onTabChanged: tabs.add,
        ),
      ),
    ));
    await tester.pump();
  }
}

Future<void> _tapSubmit(WidgetTester tester) async {
  await tester.tap(find.byType(CustomButtonWidget).last);
  await tester.pump();
}

void main() {
  const toastChannel = MethodChannel('PonnamKarthik/fluttertoast');
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, (call) async => true);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, null);
  });

  testWidgets(
      'new product renders review rows, merges tags and submits populated fields',
      (tester) async {
    final generalSetup = GeneralSetupModel(
        data: Data(searchTags: const ['tag1', 'tag2', '', 'tag1']));
    final fixture = _SeoFixture(
      generalSetup: generalSetup,
      guide: {'add_new_product': 0},
      slotId: 77,
      slotReservationToken: 'tok-1',
      widgetUnitPrice: '250',
      currentStock: '12',
      minimumOrderQuantity: '3',
      categoryId: '10',
      subCategoryId: '22',
      brandyId: '5',
      brandName: 'Sigma',
      unit: 'pc',
      tax: const [1, 2],
      widgetTitle: 'جهاز',
      widgetDescription: 'وصف',
    )..category.subIndex = 1;
    fixture.addCtrl.productCode.text = '654321';
    fixture.addCtrl.saleUnitType = 'package';
    fixture.addCtrl.piecesPerUnitController.text = '6';
    fixture.addCtrl.lengthController.text = '10';
    fixture.addCtrl.widthController.text = '20';
    fixture.addCtrl.heightController.text = '5';
    fixture.addCtrl.weightController.text = '2.5';
    fixture.addCtrl.dimensionUnit = 'cm';
    fixture.addCtrl.weightUnit = 'kg';
    fixture.addCtrl.productionDateController.text = '2026-01-01';
    fixture.addCtrl.expiryDateController.text = '2026-12-01';
    fixture.addCtrl.setTaxTypeIndex(0, false);
    fixture.digital.typeIndex = 1;

    await fixture.mount(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('seller_product_save'), findsOneWidget);
    expect(find.text('go_back'), findsOneWidget);
    expect(find.text('جهاز'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('ج.م250.00'), findsOneWidget);

    await _tapSubmit(tester);

    expect(fixture.tabs, isEmpty);
    expect(fixture.service.addProductCalls, 1);
    final product = fixture.service.lastProduct!;
    expect(product.discount, 0);
    expect(product.discountType, 'percent');
    expect(product.productType, 'physical');
    expect(product.shippingCost, 0);
    expect(product.taxIds, [1, 2]);
    expect(product.taxModel, 'include');
    expect(product.unitPrice, 250);
    expect(product.unit, 'pc');
    expect(product.code, '654321');
    expect(product.multiplyWithQuantity, 0);
    expect(product.brandId, 5);
    expect(product.metaTitle, isNull);
    expect(product.metaDescription, isNull);
    expect(product.currentStock, 12);
    expect(product.minimumOrderQty, 3);
    expect(product.digitalProductType, 'ready_product');
    expect(product.saleUnitType, 'package');
    expect(product.piecesPerUnit, 6);
    expect(product.length, 10);
    expect(product.width, 20);
    expect(product.height, 5);
    expect(product.dimensionUnit, 'cm');
    expect(product.weight, 2.5);
    expect(product.weightUnit, 'kg');
    expect(product.noProductionExpiryDates, isTrue);
    expect(product.productionDate, '2026-01-01');
    expect(product.expiryDate, '2026-12-01');
    expect(product.categoryIds!.map((category) => category.id).toList(),
        ['10', '22']);

    final submitted = fixture.service.lastAddProduct!;
    expect(submitted.slotId, 77);
    expect(submitted.slotReservationToken, 'tok-1');
    expect(submitted.titleList, ['منتج']);
    expect(submitted.descriptionList, ['وصف']);
    expect(submitted.videoUrl, isNull);
    expect(submitted.brandName, 'Sigma');
    expect(submitted.colorCodeList, isEmpty);
    expect(submitted.languageList, ['ar']);
    expect(fixture.service.lastTags, ['tag1', 'tag2']);
    expect(fixture.service.lastIsAdd, isTrue);
    expect(fixture.service.lastThumbnail, '');
    expect(fixture.service.lastMetaImage, '');
    expect(fixture.shop.tutorialCalls, 1);
    expect(fixture.shop.setupGuideCalls, 1);
    expect(fixture.shop.shopModel!.setupGuideApp!['add_new_product'], 1);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'existing product preloads tags and uses update defaults on submit',
      (tester) async {
    final product = Product(
      id: 9,
      tags: [Tags(id: 1, tag: 'existing'), Tags(id: 2, tag: 'shared')],
      metaSeoInfo: MetaSeoInfo(metaTitle: 'meta t', metaDescription: 'meta d'),
      thumbnail: 'thumb.png',
      metaImage: 'meta.png',
      imagesFullUrl: [ImageFullUrl(key: 'a.png', path: '/images/a.png', status: 200)],
    );
    final generalSetup = GeneralSetupModel(
        data: Data(searchTags: const ['shared', 'newtag']));
    final fixture = _SeoFixture(
      product: product,
      addProduct: AddProductModel(),
      generalSetup: generalSetup,
      guide: {'add_new_product': 1},
      unit: 'select_unit',
      brandyId: '0',
      widgetUnitPrice: '250',
    );
    fixture.imgCtrl.withoutColor.clear();
    fixture.addCtrl.piecesPerUnitController.text = '9';

    await fixture.mount(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('update'), findsOneWidget);

    await _tapSubmit(tester);

    expect(fixture.tabs, isEmpty);
    expect(fixture.service.addProductCalls, 1);
    final submitted = fixture.service.lastProduct!;
    expect(submitted.taxModel, 'exclude');
    expect(submitted.unit, isNull);
    expect(submitted.brandId, isNull);
    expect(submitted.currentStock, 999999);
    expect(submitted.minimumOrderQty, 1);
    expect(submitted.digitalProductType, 'ready_after_sell');
    expect(submitted.saleUnitType, 'piece');
    expect(submitted.piecesPerUnit, isNull);
    expect(submitted.categoryIds!.map((category) => category.id).toList(),
        ['10']);
    expect(submitted.metaTitle, isNull);
    expect(submitted.metaDescription, isNull);
    expect(fixture.service.lastTags, ['existing', 'shared', 'newtag']);
    expect(fixture.service.lastIsAdd, isFalse);
    expect(fixture.service.lastThumbnail, 'thumb.png');
    expect(fixture.service.lastMetaImage, 'meta.png');
    expect(fixture.shop.tutorialCalls, 0);
    expect(fixture.shop.setupGuideCalls, 0);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid general info, variations and missing images switch tabs without submit',
      (tester) async {
    // General validation failure (empty title).
    final generalFixture = _SeoFixture(widgetUnitPrice: '250');
    generalFixture.addCtrl.titleControllerList.first.text = '';
    await generalFixture.mount(tester);
    await _tapSubmit(tester);
    expect(generalFixture.tabs, [0]);
    expect(generalFixture.service.addProductCalls, 0);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());

    // Variation validation failure (empty unit price).
    final variationFixture = _SeoFixture(widgetUnitPrice: '250');
    variationFixture.addCtrl.unitPriceController.text = '';
    await variationFixture.mount(tester);
    await _tapSubmit(tester);
    expect(variationFixture.tabs, [1]);
    expect(variationFixture.service.addProductCalls, 0);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());

    // New product missing required image.
    final imageFixture = _SeoFixture(widgetUnitPrice: '250');
    imageFixture.imgCtrl.withoutColor.clear();
    await imageFixture.mount(tester);
    await _tapSubmit(tester);
    expect(imageFixture.tabs, [0]);
    expect(imageFixture.service.addProductCalls, 0);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());

    // Update product without stored images or picked images.
    final updateFixture = _SeoFixture(
      product: Product(id: 5, imagesFullUrl: const []),
      addProduct: AddProductModel(),
      widgetUnitPrice: '250',
    );
    updateFixture.imgCtrl.withoutColor.clear();
    await updateFixture.mount(tester);
    await _tapSubmit(tester);
    expect(updateFixture.tabs, [0]);
    expect(updateFixture.service.addProductCalls, 0);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI meta setup runs on first frame and clears the request flag',
      (tester) async {
    final fixture = _SeoFixture(
      requestTypeImage: true,
      widgetTitle: 'عنوان',
      widgetDescription: 'وصف المنتج',
      widgetUnitPrice: '250',
    );

    await fixture.mount(tester);
    await tester.pump();

    expect(fixture.ai.generateCalls, 1);
    expect(fixture.ai.lastTitle, 'عنوان');
    expect(fixture.ai.lastDescription, 'وصف المنتج');
    expect(fixture.ai.lastFormInit, isTrue);
    expect(fixture.ai.lastIsActive, isTrue);
    expect(fixture.ai.setRequestCalls, 1);
    expect(fixture.ai.lastSetRequestType, isFalse);
    expect(fixture.ai.lastWillUpdate, isFalse);
    expect(fixture.ai.requestTypeImage, isFalse);
    expect(tester.takeException(), isNull);
  });
}
