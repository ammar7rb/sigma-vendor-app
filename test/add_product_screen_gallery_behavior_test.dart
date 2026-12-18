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
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/edt_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_screen.dart';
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
import 'package:sixvalley_vendor_app/theme/light_theme.dart' as light_theme;

class _EditorService extends Fake implements AddProductServiceInterface {
  final Map<int, List<Completer<ApiResponse>>> edits = {};
  final List<String> deletedRequests = [];
  final List<String> requestedImageIds = [];

  Future<ApiResponse> Function(String id)? imageResponder;

  Completer<ApiResponse> latestEdit(int id) => edits[id]!.last;

  @override
  Future<dynamic> getEditProduct(int? id) {
    final c = Completer<ApiResponse>();
    edits.putIfAbsent(id!, () => []).add(c);
    return c.future;
  }

  @override
  Future<dynamic> getAttributeList(String language) async =>
      _ok(const []);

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
  Future<dynamic> deleteProductImage(String id, String name, String? color) async {
    deletedRequests.add('$id:$name:${color ?? ""}');
    return _ok({'message': 'removed'});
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

class _GalleryHarness {
  _GalleryHarness({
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

Future<_GalleryHarness> _mountEditor(
  WidgetTester tester,
  _EditorService service,
) async {
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final edit = AddProductController(shopServiceInterface: service);
  final images = AddProductImageController(shopServiceInterface: service);
  final variation = VariationController(addProductServiceInterface: service);
  final selection = ValueNotifier<int?>(5);
  addTearDown(() {
    selection.dispose();
    edit.dispose();
    images.dispose();
    variation.dispose();
  });

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<ThemeController>.value(value: _Theme(false)),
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
      ChangeNotifierProvider<LocalizationController>.value(
          value: _Loc(const Locale('ar', 'EG'))),
    ],
    child: MaterialApp(
      theme: light_theme.light,
      locale: const Locale('ar'),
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
  return _GalleryHarness(
    service: service,
    edit: edit,
    images: images,
    variation: variation,
    selection: selection,
  );
}

Future<void> _completeProduct(
  WidgetTester tester,
  _GalleryHarness harness, {
  required int id,
  required String name,
}) async {
  harness.service.latestEdit(id).complete(_ok({
        'id': id,
        'name': name,
        'details': '$name details',
        'translations': const [],
      }));
  await tester.pump(const Duration(milliseconds: 250));
  await tester.pump(const Duration(milliseconds: 900));
}

List<String> _renderedImages(WidgetTester tester) => tester
    .widgetList<CustomImageWidget>(
        find.byType(CustomImageWidget, skipOffstage: false))
    .map((widget) => widget.image)
    .toList();

void main() {
  testWidgets('owned product gallery renders images and deletes the tapped filename',
      (tester) async {
    final service = _EditorService();
    service.imageResponder = (id) async {
      if (id == '5') {
        return _ok({
          'images': [
            {'image_name': 'five.png', 'storage': 'public'}
          ],
          'images_full_url': [
            {'key': 'five.png', 'path': '/images/five.png', 'status': 200}
          ],
          'color_images_full_url': const [],
        });
      }
      return ApiResponse.withError('offline');
    };

    final harness = await _mountEditor(tester, service);
    await _completeProduct(tester, harness, id: 5, name: 'Product Five');

    expect(harness.images.imagesWithoutColor, ['/images/five.png']);
    expect(_renderedImages(tester), contains('/images/five.png'));
    final deleteIcon = find.byIcon(Icons.delete_forever_rounded, skipOffstage: false);
    expect(deleteIcon, findsOneWidget);

    await tester.ensureVisible(deleteIcon);
    await tester.pump();
    await tester.tap(deleteIcon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(service.deletedRequests, ['5:five.png:']);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('gallery hides images that do not belong to the current product',
      (tester) async {
    final service = _EditorService();
    service.imageResponder = (id) async {
      if (id == '5') {
        return _ok({
          'images': [
            {'image_name': 'five.png', 'storage': 'public'}
          ],
          'images_full_url': [
            {'key': 'five.png', 'path': '/images/five.png', 'status': 200}
          ],
          'color_images_full_url': const [],
        });
      }
      return ApiResponse.withError('offline');
    };

    final harness = await _mountEditor(tester, service);
    await _completeProduct(tester, harness, id: 5, name: 'Product Five');
    expect(_renderedImages(tester), contains('/images/five.png'));

    harness.selection.value = 6;
    await tester.pump();
    expect(harness.images.imagesWithoutColor, isEmpty);
    await _completeProduct(tester, harness, id: 6, name: 'Product Six');

    expect(_renderedImages(tester), isNot(contains('/images/five.png')));
    expect(find.byIcon(Icons.delete_forever_rounded, skipOffstage: false),
        findsNothing);
    expect(tester.takeException(), isNull);
  });
}
