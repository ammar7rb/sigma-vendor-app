import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/common/controller/tutorial_controller.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_tax_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/add_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/edt_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/product_image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/ai/controllers/ai_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/dark_theme.dart' as dark_theme;
import 'package:sixvalley_vendor_app/theme/light_theme.dart' as light_theme;
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_screen.dart';

class _EditorService extends Fake implements AddProductServiceInterface {
  final Map<int, List<Completer<ApiResponse>>> edits = {};
  final List<Completer<ApiResponse>> uploads = [];
  final List<String> requestedImageIds = [];
  final List<String> deletedRequests = [];
  List<Map<String, dynamic>>? submittedProductImages;
  int addProductCalls = 0;
  ApiResponse? addProductResponse;

  Future<ApiResponse> Function(String id)? imageResponder;
  Future<ApiResponse> Function(String lang)? attributeResponder;

  Completer<ApiResponse> latestEdit(int id) => edits[id]!.last;

  @override
  Future<dynamic> getEditProduct(int? id) {
    final c = Completer<ApiResponse>();
    edits.putIfAbsent(id!, () => []).add(c);
    return c.future;
  }

  @override
  Future<dynamic> getAttributeList(String language) async {
    if (attributeResponder != null) return attributeResponder!(language);
    return _ok(const []);
  }

  @override
  Future<dynamic> getProductImage(String id) async {
    requestedImageIds.add(id);
    if (imageResponder != null) return imageResponder!(id);
    return _ok({
      'images': const [],
      'images_full_url': const [],
      'color_images_full_url': const [],
    });
  }

  @override
  Future<dynamic> addImage(BuildContext c, ImageModel m, bool b) {
    final completer = Completer<ApiResponse>();
    uploads.add(completer);
    return completer.future;
  }

  @override
  Future<dynamic> deleteProductImage(String id, String name, String? color) async {
    deletedRequests.add('$id:$name:${color ?? ""}');
    return _ok({'message': 'removed'});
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
    addProductCalls++;
    submittedProductImages = productImages;
    return addProductResponse ?? _ok({'message': 'saved'});
  }
}

ApiResponse _ok(dynamic data) => ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/fixture'),
      statusCode: 200,
      data: data,
    ));

class _Splash extends Fake with ChangeNotifier implements SplashController {
  @override
  cfg.ConfigModel get configModel =>
      cfg.ConfigModel(languageList: [cfg.Language(code: 'ar')]);

  @override
  Future<List<int?>> getColorList() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return [];
  }
}

class _Digital extends Fake with ChangeNotifier implements DigitalProductController {
  @override
  int get digitalProductTypeIndex => 0;
  @override
  List<String> get selectedAuthors => [];
  @override
  List<String> get selectedPublishingHouse => [];
  @override
  List<Never> get authorsList => [];
  @override
  List<Never> get publishingHouseList => [];
  @override
  List<String> get selectedDigitalVariation => [];
  @override
  File? get selectedFileForImport => null;
  @override
  void setDigitalProductTypeIndex(int index, bool notify) {}
  @override
  void initDigitalProductVariation(EditProductModel product) {}
  @override
  void emptyDigitalProductData() {}
}

class _Ai extends Fake with ChangeNotifier implements AiController {
  @override
  bool get addProductSetupLoading => false;
  @override
  bool get descLoading => false;
  @override
  bool get generalSetupLoading => false;
  @override
  bool get titleLoading => false;
  @override
  void setRequestType(bool type, {bool willUpdate = true}) {}
}

class _Tutorial extends Fake with ChangeNotifier implements TutorialController {
  @override
  void setVisibility(bool isVisible, {bool isUpdate = true}) {}
}

class _Tax extends Fake with ChangeNotifier implements AddProductTaxController {
  @override
  Future<void> getTaxVatList() async {}
}

class _Loc extends Fake with ChangeNotifier implements LocalizationController {
  _Loc(this._locale);
  final Locale _locale;
  @override
  bool get isLtr => _locale.languageCode != 'ar';
  @override
  Locale get locale => _locale;
}

class _Cat extends Fake with ChangeNotifier implements CategoryController {
  @override
  List<int?> get categoryIds => [0];
  @override
  List<int?> get subCategoryIds => [0];
  @override
  int get categoryIndex => 0;
  @override
  int get subCategoryIndex => 0;
  @override
  List<Never> get categoryList => [];
  @override
  List<Never> get subCategoryList => [];
  @override
  void resetCategory() {}
  @override
  void removeCategory() {}
  @override
  Future<void> getCategoryList(BuildContext context, Product? p, String l) async {}
}

class _Brand extends Fake with ChangeNotifier implements ProductController {
  @override
  List<Never> get brandList => [];
  @override
  int get brandIndex => 0;
  @override
  Future<void> getBrandList(BuildContext context, String l) async {}
  @override
  void setBrandIndex(int? index, bool notify) {}
}

class _Auth extends Fake with ChangeNotifier implements AuthController {
  @override
  String getUserToken() => 'test-token';
}

class _Theme extends Fake with ChangeNotifier implements ThemeController {
  _Theme(this.darkTheme);
  @override
  final bool darkTheme;
}

class _Labels extends AppLocalization {
  _Labels(super.locale)
      : values = _loadLabels(locale.languageCode);

  static Map<String, dynamic> _loadLabels(String code) {
    final base = jsonDecode(File('assets/language/$code.json').readAsStringSync())
        as Map<String, dynamic>;
    final extraFile = File('assets/language/vendor_workspace_$code.json');
    if (extraFile.existsSync()) {
      base.addAll(
          jsonDecode(extraFile.readAsStringSync()) as Map<String, dynamic>);
    }
    return base;
  }

  final Map<String, dynamic> values;

  @override
  String? translate(String? key) => values[key]?.toString();
}

class _LocalLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LocalLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_Labels(locale));
  @override
  bool shouldReload(LocalizationsDelegate<AppLocalization> old) => false;
}

class _MountedHarness {
  _MountedHarness({
    required this.service,
    required this.edit,
    required this.images,
    required this.variation,
    required this.selection,
  });
  final _EditorService service;
  final AddProductController edit;
  final AddProductImageController images;
  final VariationController variation;
  final ValueNotifier<int?> selection;
}

Future<_MountedHarness> _mountEditor(
  WidgetTester tester, {
  int? initialProductId = 5,
  Locale locale = const Locale('ar', 'EG'),
  bool dark = false,
  _EditorService? customService,
}) async {
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final service = customService ?? _EditorService();
  final edit = AddProductController(shopServiceInterface: service);
  final images = AddProductImageController(shopServiceInterface: service);
  final variation = VariationController(addProductServiceInterface: service);
  final selection = ValueNotifier<int?>(initialProductId);
  addTearDown(() {
    selection.dispose();
    edit.dispose();
    images.dispose();
    variation.dispose();
  });

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<ThemeController>.value(value: _Theme(dark)),
      ChangeNotifierProvider<AuthController>.value(value: _Auth()),
      ChangeNotifierProvider<AddProductController>.value(value: edit),
      ChangeNotifierProvider<AddProductImageController>.value(value: images),
      ChangeNotifierProvider<VariationController>.value(value: variation),
      ChangeNotifierProvider<DigitalProductController>.value(value: _Digital()),
      ChangeNotifierProvider<AddProductTaxController>.value(value: _Tax()),
      ChangeNotifierProvider<SplashController>.value(value: _Splash()),
      ChangeNotifierProvider<AiController>.value(value: _Ai()),
      ChangeNotifierProvider<TutorialController>.value(value: _Tutorial()),
      ChangeNotifierProvider<CategoryController>.value(value: _Cat()),
      ChangeNotifierProvider<ProductController>.value(value: _Brand()),
      ChangeNotifierProvider<LocalizationController>.value(value: _Loc(locale)),
    ],
    child: MaterialApp(
      theme: dark ? dark_theme.dark : light_theme.light,
      locale: Locale(locale.languageCode),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        _LocalLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      navigatorKey: navigatorKey,
      home: ValueListenableBuilder<int?>(
        valueListenable: selection,
        builder: (_, id, __) => AddProductScreen(
          product: id == null ? null : (Product()..id = id..colors = []),
          onTabChanged: (_) {},
        ),
      ),
    ),
  ));
  await tester.pump();
  expect(tester.takeException(), isNull);
  return _MountedHarness(
    service: service,
    edit: edit,
    images: images,
    variation: variation,
    selection: selection,
  );
}

void main() {
  test('ProductImagesModel parses multiple stored maps linearly without duplication', () {
    final model = ProductImagesModel.fromJson({
      'images': [
        {'image_name': 'a.png', 'storage': 'public'},
        {'image_name': 'b.png', 'storage': 's3'},
      ],
      'images_full_url': [
        {'key': 'a.png', 'path': '/images/a.png', 'status': 200},
        {'key': 'b.png', 'path': '/images/b.png', 'status': 200},
      ],
      'color_images_full_url': const [],
    });
    expect(model.imagesStorage?.length, 2);
    expect(model.imagesStorage?.map((e) => e.imageName).toList(), ['a.png', 'b.png']);
    expect(model.imagesStorage?.map((e) => e.storage).toList(), ['public', 's3']);
  });

  testWidgets(
      'Arabic and English visible retry handles failed retry, wrong ID, late error, and zero framework diagnostics',
      (tester) async {
    for (final cfgCase in [
      (const Locale('ar', 'EG'), false, 'إعادة المحاولة'),
      (const Locale('en', 'US'), true, 'Retry'),
    ]) {
      final h = await _mountEditor(
        tester,
        initialProductId: 5,
        locale: cfgCase.$1,
        dark: cfgCase.$2,
      );

      // Initial failure shows visible localized retry.
      h.service.latestEdit(5).complete(ApiResponse.withError('offline'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));
      expect(find.text(cfgCase.$3), findsOneWidget);

      // First retry returns mismatched product ID (5.8 truncated or wrong product 6).
      await tester.tap(find.text(cfgCase.$3));
      await tester.pump();
      expect(h.edit.editProductState, EditProductLoadState.loading);
      h.service.latestEdit(5).complete(_ok({
            'id': 5.8,
            'name': 'Truncated ID',
            'details': 'Should be rejected',
            'translations': const [],
          }));
      await tester.pump();
      expect(h.edit.editProductState, EditProductLoadState.failure);
      expect(find.text(cfgCase.$3), findsOneWidget);

      // Second retry returns valid product 5; keep an extra stale error pending.
      await tester.tap(find.text(cfgCase.$3));
      await tester.pump();
      final pendingBeforeSuccess = h.service.latestEdit(5);
      // Trigger another load immediately to simulate rapid repeat retry.
      final freshLoad = h.edit.getEditProduct(
        tester.element(find.byType(AddProductScreen)),
        5,
      );
      h.service.latestEdit(5).complete(_ok({
            'id': 5,
            'name': 'Verified Product Five',
            'details': 'Verified Details Five',
            'translations': const [],
          }));
      await freshLoad;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(h.edit.editProductState, EditProductLoadState.success);
      expect(find.text('Verified Product Five'), findsWidgets);
      expect(find.text('Verified Details Five'), findsWidgets);
      expect(find.text(cfgCase.$3), findsNothing);

      // Late error from superseded retry cannot clobber populated form.
      pendingBeforeSuccess.complete(ApiResponse.withError('late-timeout'));
      await tester.pump();
      expect(h.edit.editProductState, EditProductLoadState.success);
      expect(h.edit.editProduct?.id, 5);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets(
      'product switch A->B(offline)->A and create mode isolate rendered images, delete callbacks and submit payload',
      (tester) async {
    final service = _EditorService();
    service.imageResponder = (id) async {
      if (id == '6') return ApiResponse.withError('offline');
      return _ok({
        'images': [
          {'image_name': 'five.png', 'storage': 'public'}
        ],
        'images_full_url': [
          {'key': 'five.png', 'path': '/images/five.png', 'status': 200}
        ],
        'color_images_full_url': const [],
      });
    };

    final h = await _mountEditor(tester, initialProductId: 5, customService: service);
    h.service.latestEdit(5).complete(_ok({
          'id': 5,
          'name': 'Product Five',
          'details': 'Details Five',
          'translations': const [],
        }));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 900));
    expect(h.images.imagesWithoutColor, ['/images/five.png']);

    // Switch to product 6 while image request fails offline.
    h.selection.value = 6;
    await tester.pump();
    expect(h.images.imagesWithoutColor, isEmpty);
    h.service.latestEdit(6).complete(_ok({
          'id': 6,
          'name': 'Product Six',
          'details': 'Details Six',
          'translations': const [],
        }));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.takeException(), isNull);
    expect(find.text('Product Six'), findsWidgets);

    final renderedUrls = tester
        .widgetList<CustomImageWidget>(
            find.byType(CustomImageWidget, skipOffstage: false))
        .map((w) => w.image)
        .toList();
    expect(renderedUrls, isNot(contains('/images/five.png')));

    // Stale delete action targeting product 6 with product 5 filename is blocked.
    await h.images.deleteProductImage('6', 'five.png', null);
    expect(service.deletedRequests, isEmpty);

    // Switch back to product 5 (A -> B -> A) reloads product 5 cleanly.
    h.selection.value = 5;
    await tester.pump();
    h.service.latestEdit(5).complete(_ok({
          'id': 5,
          'name': 'Product Five Again',
          'details': 'Details Five Again',
          'translations': const [],
        }));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 900));
    expect(h.images.imagesWithoutColor, ['/images/five.png']);

    // Switch to product 6 (offline) and verify mocked submission sends empty productImages.
    h.selection.value = 6;
    await tester.pump();
    h.service.latestEdit(6).complete(_ok({
          'id': 6,
          'name': 'Product Six Save',
          'details': 'Details Six Save',
          'translations': const [],
        }));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 900));
    expect(h.images.productReturnImageListFor(6), isEmpty);

    // Switch to create mode clears loaded product images immediately.
    h.selection.value = null;
    await tester.pump();
    expect(h.images.imagesWithoutColor, isEmpty);
    expect(h.images.productReturnImageList, isEmpty);

    // Mocked save for product 6 (with 422 response to stay on page) sends empty productImages.
    service.addProductResponse = ApiResponse.withError('validation');
    await h.edit.addProduct(
      tester.element(find.byType(AddProductScreen)),
      Product()..id = 6,
      AddProductModel(),
      null,
      null,
      false,
      const [],
    );
    expect(service.addProductCalls, 1);
    expect(service.submittedProductImages, isEmpty);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'invalid attribute IDs reject fractional/nonfinite/zero/blank, preserve good data, show retry and block submit',
      (tester) async {
    final service = _EditorService();
    dynamic nextAttrs = [
      {'id': 7, 'name': 'Size'}
    ];
    service.attributeResponder = (_) async => _ok(nextAttrs);

    final h = await _mountEditor(tester, initialProductId: 5, customService: service);
    h.service.latestEdit(5).complete(_ok({
          'id': 5,
          'name': 'Product Five',
          'details': 'Details Five',
          'translations': const [],
        }));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 900));
    expect(h.variation.hasAttributeLoadError, isFalse);
    expect(h.variation.attributeList!.last.attribute.id, 7);

    final ctx = tester.element(find.byType(AddProductScreen));
    for (final badPayload in [
      [
        {'id': 7.8, 'name': 'Size'}
      ],
      [
        {'id': double.nan, 'name': 'Size'}
      ],
      [
        {'id': double.infinity, 'name': 'Size'}
      ],
      [
        {'id': 0, 'name': 'Size'}
      ],
      [
        {'id': -3, 'name': 'Size'}
      ],
      [
        {'id': '7.8', 'name': 'Size'}
      ],
      [
        {'id': 8, 'name': '   '}
      ],
    ]) {
      nextAttrs = badPayload;
      await h.variation.getAttributeList(ctx, Product()..id = 5..colors = [], 'ar');
      await tester.pump();
      expect(h.variation.hasAttributeLoadError, isTrue);
      // Preserves previously confirmed good attribute list.
      expect(h.variation.attributeList!.last.attribute.id, 7);
    }

    // Visible retry banner appears in AddProductScreen and submission is blocked.
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    final blocked = h.edit.validateVariations(
      ctx,
      digitalProductController: _Digital(),
      variationController: h.variation,
      taxController: _Tax(),
      imageController: h.images,
      configModel: cfg.ConfigModel(),
      unitPrice: '100',
      currentStock: '10',
      orderQuantity: '1',
      shippingCost: '0',
      isUpdate: true,
    );
    expect(blocked, isFalse);

    // Tapping visible attribute retry recovers cleanly.
    nextAttrs = [
      {'id': '9', 'name': 'Material'}
    ];
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pump();
    expect(h.variation.hasAttributeLoadError, isFalse);
    expect(h.variation.attributeList!.last.attribute.id, 9);
    expect(find.text('إعادة المحاولة'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'late upload during switch interval with or without productId/owner never mutates or invokes callback',
      (tester) async {
    final service = _EditorService();
    final h = await _mountEditor(tester, initialProductId: 5, customService: service);
    h.service.latestEdit(5).complete(_ok({
          'id': 5,
          'name': 'Five',
          'details': 'Five details',
          'translations': const [],
        }));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 900));

    final ctx = tester.element(find.byType(AddProductScreen));
    var callbacks = 0;
    final uploadExplicit = h.images.addProductImage(
      ctx,
      ImageModel(type: 'product'),
      (_, __, ___, ____) => callbacks++,
      productId: 5,
    );
    final uploadOmitted = h.images.addProductImage(
      ctx,
      ImageModel(type: 'product'),
      (_, __, ___, ____) => callbacks++,
    );
    expect(service.uploads.length, 2);

    // Switch to product 6 before product 6 image load starts.
    h.selection.value = 6;
    await tester.pump();
    expect(h.images.productReturnImageList, isEmpty);

    service.uploads[0].complete(_ok({
      'type': 'product',
      'image_name': 'late-explicit.png',
      'storage': 'public',
    }));
    service.uploads[1].complete(_ok({
      'type': 'product',
      'image_name': 'late-omitted.png',
      'storage': 'public',
    }));
    expect(await uploadExplicit, isFalse);
    expect(await uploadOmitted, isFalse);
    expect(h.images.productReturnImageList, isEmpty);
    expect(callbacks, 0);
    expect(h.images.isLoading, isFalse);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(tester.takeException(), isNull);
  });
}
