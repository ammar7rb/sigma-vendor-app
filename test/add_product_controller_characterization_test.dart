import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_tax_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/add_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attr.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attribute_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/edt_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/file_upload_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/tax_vat_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/variant_type_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/ai/controllers/ai_controller.dart';
import 'package:sixvalley_vendor_app/features/ai/domain/models/genara_setup_model.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart'
    hide Translations;
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/helper/product_helper.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

ApiResponse _ok(dynamic data) => ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/fixture'),
      statusCode: 200,
      data: data,
    ));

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

class _Service extends Fake implements AddProductServiceInterface {
  final Map<int, List<Completer<ApiResponse>>> edits = {};
  ApiResponse? addProductResponse;
  Object? addProductError;
  List<dynamic>? addProductArgs;

  @override
  Future<dynamic> getEditProduct(int? id) {
    final c = Completer<ApiResponse>();
    edits.putIfAbsent(id!, () => []).add(c);
    return c.future;
  }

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
    addProductArgs = [
      product,
      addProduct,
      attributes,
      productImages,
      thumbnail,
      metaImage,
      isAdd,
      isActiveColor,
      colorImageObject,
      tags,
      digitalFileReady,
      digitalVariationModel,
      isDigitalVariationActive,
      token,
    ];
    if (addProductError != null) throw addProductError!;
    return addProductResponse ?? ApiResponse.withError('save-failed');
  }
}

class _Splash extends Fake with ChangeNotifier implements SplashController {
  @override
  cfg.ConfigModel get configModel {
    final model = cfg.ConfigModel(
      languageList: [cfg.Language(code: 'ar'), cfg.Language(code: 'en')],
      currencyList: [
        cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0)
      ],
      systemDefaultCurrency: 1,
      currencyModel: 'single_currency',
      decimalPointSettings: 2,
    );
    model.currencySymbolPosition = 'right';
    return model;
  }

  @override
  cfg.CurrencyList get myCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
  @override
  cfg.CurrencyList get usdCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
  @override
  cfg.CurrencyList get defaultCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
}

class _Digital extends Fake with ChangeNotifier implements DigitalProductController {
  @override
  int digitalProductTypeIndex = 0;
  @override
  List<String> selectedDigitalVariation = [];
  @override
  List<List<String>> digitalVariationExtantion = [];
  @override
  List<List<FileUploadModel>> variationFileList = [];
  @override
  File? selectedFileForImport;
  DigitalVariationModel? model;
  int emptyCalls = 0;
  final List<String> typeIndexCalls = [];

  @override
  DigitalVariationModel getDigitalVariationModel() {
    return model ?? DigitalVariationModel();
  }

  @override
  void emptyDigitalProductData() {
    emptyCalls++;
  }

  @override
  void initDigitalProductVariation(EditProductModel product) {}

  @override
  void setDigitalProductTypeIndex(int index, bool notify) {
    typeIndexCalls.add('$index:$notify');
    digitalProductTypeIndex = index;
    if (notify) notifyListeners();
  }
}

class _Variation extends Fake
    with ChangeNotifier
    implements VariationController {
  @override
  bool hasAttributeLoadError = false;
  @override
  String? attributeLoadError;
  @override
  List<AttributeModel>? attributeList = [];
  @override
  List<VariantTypeModel> variantTypeList = [];
  Map<String, dynamic> variationFields = const {};
  AddProductModel? clearedFor;

  @override
  Map<String, dynamic> processVariantData(BuildContext context) =>
      variationFields;

  @override
  void onClearColorVariations(AddProductModel addProduct) {
    clearedFor = addProduct;
  }
}

class _VariationForAdd extends _Variation {}

class _Tax extends Fake with ChangeNotifier implements AddProductTaxController {
  @override
  List<TaxVatModel> selectedTaxList = [];
}

class _Auth extends Fake with ChangeNotifier implements AuthController {
  @override
  String getUserToken() => 'vendor-token';
}

class _Ai extends Fake with ChangeNotifier implements AiController {
  GeneralSetupModel? model;
  final List<String> calls = [];

  @override
  GeneralSetupModel? get generalSetupModel => model;

  @override
  Future<void> generateGeneralSetup({
    required String title,
    required String description,
    required String langCode,
  }) async {
    calls.add('$title|$description|$langCode');
  }
}

class _ProductCtrl extends Fake with ChangeNotifier implements ProductController {
  final List<int?> brands = [];
  @override
  void setAiBrandIndex(int? brandId) {
    brands.add(brandId);
  }
}

class _CategoryCtrl extends Fake
    with ChangeNotifier
    implements CategoryController {
  final List<String> categories = [];
  @override
  void setAiCategoryIndex(
      int? categoryId, int? subCategoryId, int? subSubCategoryId) {
    categories.add('$categoryId/$subCategoryId/$subSubCategoryId');
  }
}

Widget _app(List<SingleChildWidget> providers, {Widget? home}) {
  return MultiProvider(
    providers: providers,
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: home ?? const Scaffold(body: SizedBox()),
    ),
  );
}

Future<void> _expectWarning(
    WidgetTester tester, BuildContext context, bool result, String message) async {
  expect(result, isFalse);
  await tester.pump();
  expect(find.text(message), findsOneWidget);
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  await tester.pump();
}

AttributeModel _attr(int id, String name, bool active, List<String?> variants) {
  return AttributeModel(
    attribute: Attr(id: id, name: name),
    active: active,
    controller: TextEditingController(),
    variants: variants,
  );
}

void main() {
  test('getTitleAndDescriptionList maps edit fields and translations', () {
    final service = _Service();
    final controller = AddProductController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    final languages = [cfg.Language(code: 'ar'), cfg.Language(code: 'en')];
    final edit = EditProductModel(
      id: 1,
      name: 'Base name',
      details: '<p>Base <b>details</b></p>',
      translations: [
        Translations(
            locale: 'en', key: 'name', value: 'English name'),
        Translations(
            locale: 'en',
            key: 'description',
            value: '<p>English <b>details</b></p>'),
        Translations(locale: 'fr', key: 'name', value: 'Ignored'),
      ],
    );

    controller.getTitleAndDescriptionList(languages, edit);

    expect(controller.titleControllerList.map((c) => c.text),
        ['Base name', 'English name']);
    expect(
        controller.descriptionControllerList.map((c) => c.text),
        [
          ProductHelper.htmlToPlainText('<p>Base <b>details</b></p>'),
          ProductHelper.htmlToPlainText('<p>English <b>details</b></p>'),
        ]);
  });

  test('getTitleAndDescriptionList creates empty controllers in create mode',
      () {
    final service = _Service();
    final controller = AddProductController(shopServiceInterface: service);
    addTearDown(controller.dispose);

    controller.getTitleAndDescriptionList([
      cfg.Language(code: 'ar'),
      cfg.Language(code: 'en'),
      cfg.Language(code: 'fr'),
    ], null);

    expect(controller.titleControllerList.map((c) => c.text), ['', '', '']);
    expect(controller.descriptionControllerList.map((c) => c.text),
        ['', '', '']);
  });

  testWidgets(
      'getTitleAndDescriptionList fills missing edit translations from current edit product',
      (tester) async {
    final service = _Service();
    final controller = AddProductController(shopServiceInterface: service);
    final digital = _Digital();
    addTearDown(controller.dispose);
    addTearDown(digital.dispose);
    await tester.pumpWidget(_app([
      ChangeNotifierProvider<AddProductController>.value(value: controller),
      ChangeNotifierProvider<SplashController>.value(value: _Splash()),
      ChangeNotifierProvider<DigitalProductController>.value(value: digital),
    ]));
    final context = navigatorKey.currentContext!;

    final load = controller.getEditProduct(context, 5);
    service.edits[5]!.single.complete(_ok({
      'id': 5,
      'name': 'Fallback name',
      'details': '<p>Raw details</p>',
      'translations': [],
    }));
    await load;

    expect(controller.editProductState, EditProductLoadState.success);
    expect(controller.titleControllerList.map((c) => c.text),
        ['Fallback name', 'Fallback name']);
    expect(controller.descriptionControllerList.map((c) => c.text),
        [ProductHelper.htmlToPlainText('<p>Raw details</p>'), '<p>Raw details</p>']);
  });

  testWidgets('validateGeneralInfo enforces required fields, policy and formats',
      (tester) async {
    final service = _Service();
    final controller = AddProductController(shopServiceInterface: service);
    final image = AddProductImageController(shopServiceInterface: service);
    final categoryWithIndex = _CategoryWithIndex();
    addTearDown(controller.dispose);
    addTearDown(image.dispose);
    addTearDown(categoryWithIndex.dispose);
    await tester.pumpWidget(_app([
      ChangeNotifierProvider<AddProductController>.value(value: controller),
    ]));
    final context = tester.element(find.byType(Scaffold));

    controller.titleControllerList.add(TextEditingController(text: 'Title'));
    controller.descriptionControllerList
        .add(TextEditingController(text: 'Description'));
    controller.productCode.text = '123456';
    controller.noProductionExpiryDates = true;

    bool run({String? youtubeLink}) => controller.validateGeneralInfo(
          context,
          categoryController: categoryWithIndex,
          imageController: image,
          existingProduct: null,
          youtubeLink: youtubeLink,
        );

    expect(run(), isTrue);

    // Empty title.
    controller.titleControllerList.first.text = '';
    await _expectWarning(tester, context, run(), 'please_input_all_title');
    controller.titleControllerList.first.text = 'Title';

    // Empty description.
    controller.descriptionControllerList.first.text = '';
    await _expectWarning(tester, context, run(), 'please_input_all_des');
    controller.descriptionControllerList.first.text = 'Description';

    // Restricted contact data (phone / direct contact) in title or description.
    controller.titleControllerList.first.text = 'Call 01012345678 now';
    await _expectWarning(tester, context, run(),
        'seller_product_description_policy_warning');
    controller.titleControllerList.first.text = 'Title';
    controller.descriptionControllerList.first.text =
        'Message us on whatsapp';
    await _expectWarning(tester, context, run(),
        'seller_product_description_policy_warning');
    controller.descriptionControllerList.first.text = 'Description';

    // Category required.
    categoryWithIndex.categoryIndex = null;
    await _expectWarning(
        tester, context, run(), 'choose_category_or_other');
    categoryWithIndex.categoryIndex = 0;
    await _expectWarning(
        tester, context, run(), 'choose_category_or_other');
    categoryWithIndex.categoryIndex = 1;

    // Product code required and minimum rules.
    controller.productCode.text = '';
    await _expectWarning(
        tester, context, run(), 'product_code_is_required');
    controller.productCode.text = '12345';
    await _expectWarning(
        tester, context, run(), 'product_code_minimum_6_digit');
    controller.productCode.text = '000000';
    await _expectWarning(
        tester, context, run(), 'product_code_minimum_6_digit');
    controller.productCode.text = '123456';

    // Package sale unit needs pieces per unit >= 1.
    controller.setSaleUnitType('package');
    controller.piecesPerUnitController.text = '';
    await _expectWarning(
        tester, context, run(), 'seller_product_pieces_per_unit_required');
    controller.piecesPerUnitController.text = '0';
    await _expectWarning(
        tester, context, run(), 'seller_product_pieces_per_unit_required');
    controller.piecesPerUnitController.text = '2';
    expect(run(), isTrue);
    controller.setSaleUnitType('piece');

    // Production and expiry dates.
    controller.noProductionExpiryDates = false;
    controller.productionDateController.text = '';
    controller.expiryDateController.text = '';
    await _expectWarning(
        tester, context, run(), 'product_dates_are_required');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    controller.productionDateController.text = _day(today);
    controller.expiryDateController.text = _day(today);
    await _expectWarning(
        tester, context, run(), 'product_expiry_date_is_invalid');
    controller.productionDateController.text = _day(today.add(const Duration(days: 3)));
    controller.expiryDateController.text = _day(today.add(const Duration(days: 2)));
    await _expectWarning(
        tester, context, run(), 'product_expiry_date_is_invalid');
    controller.productionDateController.text = _day(today);
    controller.expiryDateController.text =
        _day(today.add(const Duration(days: 1)));
    expect(run(), isTrue);

    // Optional measurements must be positive numbers when present.
    controller.noProductionExpiryDates = true;
    controller.lengthController.text = '0';
    await _expectWarning(
        tester, context, run(), 'seller_product_measurement_invalid');
    controller.lengthController.text = 'abc';
    await _expectWarning(
        tester, context, run(), 'seller_product_measurement_invalid');
    controller.lengthController.text = '';
    controller.weightController.text = '-2';
    await _expectWarning(
        tester, context, run(), 'seller_product_measurement_invalid');
    controller.weightController.text = '1.5';
    expect(run(), isTrue);
    controller.weightController.text = '';

    // YouTube link must be an embed link when present.
    await _expectWarning(tester, context, run(youtubeLink: 'https://youtube.com/watch?v=1'),
        'provide_embedded_link');
    expect(run(youtubeLink: 'https://youtube.com/embed/abc'), isTrue);
    expect(run(youtubeLink: '   '), isTrue);
    expect(run(youtubeLink: null), isTrue);
  });

  testWidgets('validateVariations checks edit state, attributes and variant values',
      (tester) async {
    final service = _Service();
    final controller = AddProductController(shopServiceInterface: service);
    final variation = _Variation();
    final digital = _Digital();
    final tax = _Tax();
    final images = AddProductImageController(shopServiceInterface: service);
    final splash = _Splash();
    addTearDown(controller.dispose);
    addTearDown(digital.dispose);
    addTearDown(tax.dispose);
    addTearDown(images.dispose);
    addTearDown(splash.dispose);
    await tester.pumpWidget(_app([
      ChangeNotifierProvider<AddProductController>.value(value: controller),
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<DigitalProductController>.value(value: digital),
    ]));
    final context = tester.element(find.byType(Scaffold));

    bool validate({
      String unitPrice = '10',
      String orderQuantity = '1',
      bool isUpdate = true,
      cfg.ConfigModel? configModel,
    }) =>
        controller.validateVariations(
          context,
          digitalProductController: digital,
          variationController: variation,
          taxController: tax,
          imageController: images,
          configModel: configModel,
          unitPrice: unitPrice,
          currentStock: '',
          orderQuantity: orderQuantity,
          shippingCost: '0',
          isUpdate: isUpdate,
        );

    expect(validate(), isTrue);

    // Edit load state loading / failure blocks validation with error message.
    final pending = controller.getEditProduct(context, 3);
    expect(controller.editProductState, EditProductLoadState.loading);
    await _expectWarning(tester, context, validate(), 'vendor_save_error');
    service.edits[3]!.single.complete(ApiResponse.withError('offline'));
    await pending;
    expect(controller.editProductState, EditProductLoadState.failure);
    await tester.pump();
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();
    await _expectWarning(tester, context, validate(), 'vendor_save_error');
    // Recover state through a successful response.
    final recovered = controller.getEditProduct(context, 3);
    service.edits[3]!.last.complete(_ok({
      'id': 3,
      'name': 'P',
      'details': 'D',
      'translations': [],
    }));
    await recovered;
    expect(controller.editProductState, EditProductLoadState.success);
    expect(validate(), isTrue);

    // Attribute load error.
    variation.hasAttributeLoadError = true;
    variation.attributeLoadError = 'attribute offline';
    await _expectWarning(tester, context, validate(), 'attribute offline');
    variation.attributeLoadError = null;
    await _expectWarning(tester, context, validate(), 'Could not load attributes');
    variation.hasAttributeLoadError = false;

    // Unit price / minimum order quantity.
    await _expectWarning(
        tester, context, validate(unitPrice: ''), 'enter_unit_price');
    await _expectWarning(tester, context, validate(orderQuantity: ''),
        'enter_minimum_order_quantity');

    // Physical variants.
    variation.attributeList = [_attr(1, 'Size', true, [])];
    await _expectWarning(
        tester,
        context,
        validate(),
        'add_at_least_one_variant_for_every_attribute');
    variation.attributeList = [
      _attr(1, 'Size', true, ['S']),
      _attr(2, 'Color', false, []),
    ];
    expect(validate(), isTrue);

    variation.variantTypeList = [
      VariantTypeModel(
        variantType: 'S',
        controller: TextEditingController(),
        qtyController: TextEditingController(text: '1'),
        node: FocusNode(),
      ),
    ];
    await _expectWarning(
        tester, context, validate(), 'enter_price_for_every_variant');
    variation.variantTypeList = [
      VariantTypeModel(
        variantType: 'S',
        controller: TextEditingController(text: '5'),
        qtyController: TextEditingController(),
        node: FocusNode(),
      ),
    ];
    await _expectWarning(
        tester, context, validate(), 'enter_quantity_for_every_variant');
    variation.variantTypeList = [
      VariantTypeModel(
        variantType: 'S',
        controller: TextEditingController(text: '5'),
        qtyController: TextEditingController(text: '2'),
        node: FocusNode(),
      ),
    ];
    expect(validate(), isTrue);
    variation.variantTypeList = [];
    variation.attributeList = [];

    // Digital variants.
    controller.setProductTypeIndex(1, false);
    final file = FileUploadModel(
      fileName: null,
      priceController: TextEditingController(text: '5'),
      skuController: TextEditingController(text: 'SKU'),
    );
    digital.selectedDigitalVariation = ['Pdf'];
    digital.digitalVariationExtantion = [
      ['pdf']
    ];
    digital.variationFileList = [
      [file]
    ];
    digital.digitalProductTypeIndex = 1;
    await _expectWarning(
        tester, context, validate(), 'digital_product_file_empty');

    digital.digitalProductTypeIndex = 0;
    file.fileName = 'ready.pdf';
    file.priceController!.text = '';
    await _expectWarning(
        tester, context, validate(), 'digital_product_price_empty');

    file.priceController!.text = '5';
    file.skuController!.text = '';
    await _expectWarning(
        tester, context, validate(), 'digital_product_sku_empty');

    file.skuController!.text = 'SKU';
    digital.variationFileList = [
      []
    ];
    digital.digitalVariationExtantion = [
      []
    ];
    await _expectWarning(
        tester, context, validate(), 'digital_product_variation_empty');

    // Choosing the digital product on create.
    digital.digitalVariationExtantion = [];
    digital.selectedDigitalVariation = [];
    digital.digitalProductTypeIndex = 1;
    digital.selectedFileForImport = null;
    await _expectWarning(tester, context, validate(isUpdate: false),
        'please_choose_digital_product');
    // Existing ready product file satisfies file check but is not required on update.
    controller.setProductTypeIndex(0, false);

    // Tax configuration.
    final taxConfig = cfg.ConfigModel()
      ..systemTaxType = 'product_wise'
      ..systemTaxIncludeStatus = 0;
    tax.selectedTaxList = [];
    await _expectWarning(tester, context, validate(configModel: taxConfig),
        'please_add_your_product_tax');
    tax.selectedTaxList = [TaxVatModel(id: 1, name: 'VAT')];
    expect(validate(configModel: taxConfig), isTrue);

    // Image controller disposal helper cleanup.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('generateAndSetOtherData applies AI setup data conditionally',
      (tester) async {
    final service = _Service();
    final controller = AddProductController(shopServiceInterface: service);
    final ai = _Ai();
    final product = _ProductCtrl();
    final category = _CategoryCtrl();
    final digital = _Digital();
    addTearDown(controller.dispose);
    addTearDown(ai.dispose);
    addTearDown(product.dispose);
    addTearDown(category.dispose);
    addTearDown(digital.dispose);
    await tester.pumpWidget(_app([
      ChangeNotifierProvider<AddProductController>.value(value: controller),
      ChangeNotifierProvider<AiController>.value(value: ai),
      ChangeNotifierProvider<ProductController>.value(value: product),
      ChangeNotifierProvider<CategoryController>.value(value: category),
      ChangeNotifierProvider<DigitalProductController>.value(value: digital),
    ]));
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.generateAndSetOtherData();
    expect(ai.calls, ['||']);
    expect(product.brands, isEmpty);
    expect(category.categories, isEmpty);
    expect(controller.unitValue, isNull);
    expect(controller.productTypeIndex, 0);
    expect(digital.typeIndexCalls, isEmpty);
    expect(notifications, 1);

    controller.setValueForUnit('piece');
    ai.model = GeneralSetupModel(
      success: true,
      data: Data(
        brandId: 9,
        categoryId: 3,
        subCategoryId: 4,
        subSubCategoryId: 5,
        unitName: '',
        productType: null,
        deliveryType: 'ready_product',
      ),
    );
    await controller.generateAndSetOtherData(
        title: 'T', description: 'D', langCode: 'ar');
    expect(ai.calls.last, 'T|D|ar');
    expect(product.brands, [9]);
    expect(category.categories, ['3/4/5']);
    expect(controller.unitValue, 'piece');
    expect(controller.productTypeIndex, 0);
    expect(digital.typeIndexCalls, isEmpty);
    expect(notifications, 2);

    ai.model = GeneralSetupModel(
      success: true,
      data: Data(
        brandId: 0,
        unitName: 'box',
        productType: 'digital',
        deliveryType: 'ready_product',
      ),
    );
    await controller.generateAndSetOtherData();
    expect(product.brands.last, 0);
    expect(controller.unitValue, 'box');
    expect(controller.productTypeIndex, 1);
    expect(digital.typeIndexCalls, ['1:true']);

    ai.model = GeneralSetupModel(
      success: true,
      data: Data(productType: 'digital', deliveryType: 'shareable_product'),
    );
    await controller.generateAndSetOtherData();
    expect(digital.typeIndexCalls, ['1:true', '0:true']);

    ai.model = GeneralSetupModel(
      success: true,
      data: Data(productType: 'physical', deliveryType: 'ready_product'),
    );
    await controller.generateAndSetOtherData();
    expect(controller.productTypeIndex, 0);
    expect(digital.typeIndexCalls, ['1:true', '0:true']);
  });

  testWidgets('addProduct uploads media and payload then resets state on success',
      (tester) async {
    final service = _Service();
    final controller = AddProductController(shopServiceInterface: service);
    final images = AddProductImageController(shopServiceInterface: service);
    final variation = _VariationForAdd();
    final digital = _Digital();
    final auth = _Auth();
    final splash = _Splash();
    addTearDown(controller.dispose);
    addTearDown(images.dispose);
    addTearDown(variation.dispose);
    addTearDown(digital.dispose);
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);

    final tempDir = Directory.systemTemp.createTempSync('v03_add_product_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final png = File('${tempDir.path}/pick.png');
    png.writeAsBytesSync([1, 2, 3]);
    const pickerChannel = MethodChannel('plugins.flutter.io/image_picker');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pickerChannel, (call) async {
      if (call.method == 'pickImage') return png.path;
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(pickerChannel, null));

    await tester.pumpWidget(_app([
      ChangeNotifierProvider<AddProductController>.value(value: controller),
      ChangeNotifierProvider<AddProductImageController>.value(value: images),
      ChangeNotifierProvider<VariationController>.value(value: variation),
      ChangeNotifierProvider<DigitalProductController>.value(value: digital),
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ]));
    final rootContext = navigatorKey.currentContext!;

    // Pick thumbnail + meta image through the real picker path.
    await tester.runAsync(() async {
      images.pickImage(true, false, false, null, isAddProduct: true);
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    expect(images.selectedLogoFile?.path, png.path);
    expect(images.selectedMetaImageFile?.path, png.path);

    images.withoutColor = [
      ImageModel(image: XFile('plain.png'), type: 'product', color: '')
    ];
    images.imagesWithColor = [
      ImageModel(color: '#AABBCC', image: XFile('red.png'))
    ];
    digital.selectedDigitalVariation = [];
    digital.selectedFileForImport = File('${tempDir.path}/digital.pdf');
    digital.model = DigitalVariationModel()..authors = ['Author'];
    variation.attributeList = [_attr(1, 'Size', true, ['S'])];
    variation.variationFields = {'choice_attributes': '[1]'};
    controller.setImagePreviewType('small', false);
    controller.productCode.text = '123456';
    controller.titleControllerList.add(TextEditingController(text: 'T'));
    controller.descriptionControllerList.add(TextEditingController(text: 'D'));
    controller.setProductTypeIndex(1, false);

    final product = Product()
      ..id = 7
      ..productType = 'digital'
      ..digitalProductType = 'ready_product'
      ..digitalFileReady = 'old-ready';
    final addProduct = AddProductModel();
    service.addProductResponse = _ok({'message': 'saved'});

    late BuildContext routeContext;
    bool? popResult;
    final routeFuture = navigatorKey.currentState!.push<bool>(
      MaterialPageRoute<bool>(builder: (context) {
        routeContext = context;
        return const Scaffold(body: SizedBox());
      }),
    );
    await tester.pumpAndSettle();
    final resultFuture = routeFuture.then((value) {
      popResult = value;
      return value;
    });

    var notifications = 0;
    controller.addListener(() => notifications++);
    await controller.addProduct(
        routeContext, product, addProduct, 'thumb.png', 'meta.png', false, const ['a', 'b']);
    await tester.pump();
    expect(find.text('product_updated_successfully'), findsWidgets);
    await tester.pumpAndSettle();
    expect(await resultFuture, isTrue);
    expect(popResult, isTrue);

    final args = service.addProductArgs!;
    expect(identical(args[0], product), isTrue);
    expect(identical(args[1], addProduct), isTrue);
    expect(args[2], {'choice_attributes': '[1]'});
    expect(args[3], images.productReturnImageListFor(7));
    expect(args[4], 'thumb.png');
    expect(args[5], 'meta.png');
    expect(args[6], false);
    expect(args[7], true);
    expect(args[8], images.colorImageObjectFor(7));
    expect(args[9], ['a', 'b']);
    expect(args[10], 'old-ready');
    expect(identical(args[11], digital.model), isTrue);
    expect(args[12], false);
    expect(args[13], 'vendor-token');
    expect(variation.clearedFor, same(addProduct));
    expect(variation.attributeList?.first.active, isTrue);

    final media = addProduct.mediaUploads;
    expect(media['thumbnail_file']?.path, png.path);
    expect(media['meta_image_file']?.path, png.path);
    expect(media['product_images[0]']?.path, 'plain.png');
    expect(media['product_color_images[AABBCC]']?.path, 'red.png');
    expect(media['digital_file_upload']?.path,
        '${tempDir.path}/digital.pdf');

    expect(product.metaSeoInfo?.metaMaxImagePreviewValue, 'small');
    expect(controller.productCode.text, isEmpty);
    expect(controller.titleControllerList, isEmpty);
    expect(controller.descriptionControllerList, isEmpty);
    expect(images.withoutColor, isEmpty);
    expect(images.imagesWithColor, isEmpty);
    expect(digital.emptyCalls, 1);
    expect(controller.isLoading, isFalse);
    expect(controller.metaSeoInfo?.metaMaxImagePreviewValue, isNull);
    expect(notifications, greaterThan(0));
    expect(rootContext.mounted, isTrue);
    ScaffoldMessenger.of(rootContext).removeCurrentSnackBar();
    await tester.pump();
  });

  testWidgets('addProduct keeps data and reports failure on error and exception',
      (tester) async {
    final service = _Service();
    final controller = AddProductController(shopServiceInterface: service);
    final images = AddProductImageController(shopServiceInterface: service);
    final variation = _VariationForAdd();
    final digital = _Digital();
    final auth = _Auth();
    addTearDown(controller.dispose);
    addTearDown(images.dispose);
    addTearDown(variation.dispose);
    addTearDown(digital.dispose);
    addTearDown(auth.dispose);
    await tester.pumpWidget(_app([
      ChangeNotifierProvider<AddProductController>.value(value: controller),
      ChangeNotifierProvider<AddProductImageController>.value(value: images),
      ChangeNotifierProvider<VariationController>.value(value: variation),
      ChangeNotifierProvider<DigitalProductController>.value(value: digital),
      ChangeNotifierProvider<AuthController>.value(value: auth),
    ]));
    final context = tester.element(find.byType(Scaffold));
    controller.productCode.text = '123456';
    controller.titleControllerList.add(TextEditingController(text: 'T'));
    final addProduct = AddProductModel();

    service.addProductResponse = ApiResponse.withError('backend-said-no');
    await controller.addProduct(
        context, Product()..id = 2, addProduct, null, null, true, const []);
    await tester.pump();
    expect(find.text('backend-said-no'), findsOneWidget);
    expect(controller.isLoading, isFalse);
    expect(controller.productCode.text, '123456');
    expect(controller.titleControllerList.length, 1);
    expect(digital.emptyCalls, 0);
    final args = service.addProductArgs!;
    expect(args[10], isNull);
    expect(args[11], isA<DigitalVariationModel>());
    expect((args[11] as DigitalVariationModel).variationType, isNull);
    expect(args[12], false);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();

    service.addProductError = StateError('transport');
    await controller.addProduct(
        context, Product()..id = 2, addProduct, null, null, true, const []);
    await tester.pump();
    expect(find.text('product_upload_failed'), findsOneWidget);
    expect(controller.isLoading, isFalse);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();
  });
}

class _CategoryWithIndex extends Fake
    with ChangeNotifier
    implements CategoryController {
  @override
  int? categoryIndex = 1;
}

String _day(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
