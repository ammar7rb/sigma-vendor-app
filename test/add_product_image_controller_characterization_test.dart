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
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attr.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attribute_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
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
  ApiResponse? uploadResponse;
  final List<String> deleted = [];
  final List<String> imageRequests = [];

  @override
  Future<dynamic> addImage(BuildContext c, ImageModel m, bool b) async =>
      uploadResponse ?? ApiResponse.withError('upload-failed');

  @override
  Future<dynamic> deleteProductImage(
      String id, String name, String? color) async {
    deleted.add('$id:$name:${color ?? ''}');
    return _ok({'message': 'ok'});
  }

  @override
  Future<dynamic> getProductImage(String id) async {
    imageRequests.add(id);
    return _ok({
      'images': [],
      'images_full_url': [],
      'color_images_full_url': [],
    });
  }
}

class _Splash extends Fake with ChangeNotifier implements SplashController {
  final cfg.ConfigModel config = cfg.ConfigModel(
    languageList: [cfg.Language(code: 'en')],
    currencyList: [
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0)
    ],
    systemDefaultCurrency: 1,
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..systemImageFileUploadMaxSize = 2;

  @override
  cfg.ConfigModel get configModel => config;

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

class _Variation extends Fake
    with ChangeNotifier
    implements VariationController {
  @override
  List<AttributeModel>? attributeList = [];

  void setColorActive(bool active) {
    attributeList = [
      AttributeModel(
        attribute: Attr(id: 0, name: 'Color'),
        active: active,
        controller: TextEditingController(),
        variants: [],
      )
    ];
  }
}

class _Harness {
  _Harness(this.service, this.controller, this.variation, this.splash);
  final _Service service;
  final AddProductImageController controller;
  final _Variation variation;
  final _Splash splash;
}

Future<_Harness> _mount(WidgetTester tester, {bool colorActive = false}) async {
  final service = _Service();
  final controller = AddProductImageController(shopServiceInterface: service);
  final variation = _Variation()..setColorActive(colorActive);
  final splash = _Splash();
  addTearDown(() {
    controller.dispose();
    variation.dispose();
    splash.dispose();
  });
  await tester.pumpWidget(MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<AddProductImageController>.value(value: controller),
      ChangeNotifierProvider<VariationController>.value(value: variation),
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const Scaffold(body: SizedBox()),
    ),
  ));
  return _Harness(service, controller, variation, splash);
}

void main() {
  test('pickImage remove clears selected images and decrements count', () async {
    final service = _Service();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    controller.totalSelectedImages = 5;
    controller.imagesWithColor = [ImageModel(color: '#111111')];
    controller.withoutColor = [
      ImageModel(image: XFile('a.png'), type: 'product', color: '')
    ];
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.pickImage(false, false, true, null);

    expect(controller.totalSelectedImages, 4);
    expect(controller.imagesWithColor, isEmpty);
    expect(controller.withoutColor, isEmpty);
    expect(notifications, 1);
  });

  testWidgets('pickImage sets logo, meta and product images via picker',
      (tester) async {
    final h = await _mount(tester);
    final tempDir = Directory.systemTemp.createTempSync('v03_pick_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final png = File('${tempDir.path}/picked.png');
    png.writeAsBytesSync([1, 2, 3]);
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    String? pickerPath = png.path;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'pickImage') return pickerPath;
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final controller = h.controller;
    var notifications = 0;
    controller.addListener(() => notifications++);

    Future<void> pick(void Function() action) async {
      await tester.runAsync(() async {
        action();
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
    }

    // Logo pick with isAddProduct also sets the meta image.
    await pick(() =>
        controller.pickImage(true, false, false, null, isAddProduct: true));
    expect(controller.selectedLogoFile?.path, png.path);
    expect(controller.thumbnailImageModel.image?.path, png.path);
    expect(controller.selectedMetaImageFile?.path, png.path);
    expect(controller.metaImageModel.image?.path, png.path);
    expect(controller.totalSelectedImages, 1);
    expect(notifications, 1);

    // Logo pick without isAddProduct leaves meta untouched.
    final h2 = await _mount(tester);
    await pick(() => h2.controller.pickImage(true, false, false, null));
    expect(h2.controller.selectedLogoFile?.path, png.path);
    expect(h2.controller.selectedMetaImageFile, isNull);
    expect(h2.controller.totalSelectedImages, 1);

    // Meta pick only sets meta fields.
    pickerPath = png.path;
    await pick(() =>
        h2.controller.pickImage(false, true, false, null));
    expect(h2.controller.selectedMetaImageFile?.path, png.path);
    expect(h2.controller.metaImageModel.image?.path, png.path);
    expect(h2.controller.totalSelectedImages, 2);

    // Covered image without index is appended to withoutColor.
    await pick(() =>
        h2.controller.pickImage(false, false, false, null));
    expect(h2.controller.withoutColor.length, 1);
    expect(h2.controller.withoutColor.single.type, 'product');
    expect(h2.controller.withoutColor.single.color, '');
    expect(h2.controller.withoutColor.single.image?.path, png.path);
    expect(h2.controller.totalSelectedImages, 3);

    // Covered image with index fills the color row entry and type.
    h2.controller.imagesWithColor = [ImageModel(color: '#112233')];
    await pick(() => h2.controller.pickImage(false, false, false, 0));
    expect(h2.controller.imagesWithColor.single.type, 'product');
    expect(h2.controller.imagesWithColor.single.image?.path, png.path);
    expect(h2.controller.totalSelectedImages, 4);

    // Update mode compensates the initial increment.
    await pick(
        () => h2.controller.pickImage(false, false, false, 0, update: true));
    expect(h2.controller.totalSelectedImages, 4);

    // Cancelled pick still increments the counter and sets nothing new.
    pickerPath = null;
    final before = h2.controller.totalSelectedImages;
    await pick(() =>
        h2.controller.pickImage(false, false, false, null));
    expect(h2.controller.totalSelectedImages, before + 1);
    expect(h2.controller.withoutColor.length, 1);
  });

  testWidgets('pickAdditionalImages assigns thumbnail and enforces max slots',
      (tester) async {
    final h = await _mount(tester);
    final tempDir = Directory.systemTemp.createTempSync('v03_multi_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final paths = <String>[];
    for (var i = 0; i < 4; i++) {
      final file = File('${tempDir.path}/image$i.png');
      file.writeAsBytesSync([i, 1, 2]);
      paths.add(file.path);
    }
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    List<String>? pickerPaths = paths;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'pickMultiImage') return pickerPaths;
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final controller = h.controller;

    Future<void> pick(Future<void> Function() action) async {
      await tester.runAsync(() async {
        await action();
      });
    }

    // availableSlots = 5 - 2 - 1 - 0 = 2; first picked becomes thumbnail,
    // remaining 2 fill both available slots without warning.
    controller.imagesWithColor = [ImageModel(color: '#111111')];
    var notifications = 0;
    controller.addListener(() => notifications++);
    await pick(() => controller.pickAdditionalImages(
        existingCount: 2, colorImageCount: 1, maxCount: 5));
    expect(controller.selectedLogoFile?.path, paths[0]);
    expect(controller.selectedMetaImageFile?.path, paths[0]);
    expect(controller.thumbnailImageModel.image?.path, paths[0]);
    expect(controller.metaImageModel.image?.path, paths[0]);
    expect(controller.withoutColor.map((i) => i.image?.path).toList(),
        [paths[1], paths[2]]);
    expect(controller.totalSelectedImages, 3);
    expect(notifications, 1);
    expect(find.textContaining('can_not_select_more_than'), findsNothing);

    // Early return when no slots and a thumbnail already exists.
    final h2 = await _mount(tester);
    final scaffoldContext = tester.element(find.byType(Scaffold));
    var notifications2 = 0;
    h2.controller.addListener(() => notifications2++);
    await pick(() => h2.controller.pickAdditionalImages(
        existingCount: 5, colorImageCount: 0, maxCount: 5,
        hasExistingThumbnail: true));
    await tester.pump();
    expect(find.text('can_not_select_more_than 5'), findsOneWidget);
    expect(h2.controller.withoutColor, isEmpty);
    expect(h2.controller.totalSelectedImages, 0);
    expect(notifications2, 0);
    ScaffoldMessenger.of(scaffoldContext).removeCurrentSnackBar();
    await tester.pump();

    // Partial selection warns and takes only available slots after thumbnail.
    pickerPaths = paths;
    await pick(() => h2.controller.pickAdditionalImages(
        existingCount: 3, colorImageCount: 1, maxCount: 5));
    await tester.pump();
    expect(find.text('can_not_select_more_than 5'), findsOneWidget);
    expect(h2.controller.selectedLogoFile?.path, paths[0]);
    expect(h2.controller.withoutColor.map((i) => i.image?.path).toList(),
        [paths[1]]);
    expect(h2.controller.totalSelectedImages, 2);
    ScaffoldMessenger.of(scaffoldContext).removeCurrentSnackBar();
    await tester.pump();

    // Empty selection returns without notifying or mutating.
    final h3 = await _mount(tester);
    pickerPaths = [];
    var notifications3 = 0;
    h3.controller.addListener(() => notifications3++);
    await pick(() => h3.controller.pickAdditionalImages(
        existingCount: 0, colorImageCount: 0, maxCount: 5));
    expect(h3.controller.withoutColor, isEmpty);
    expect(h3.controller.selectedLogoFile, isNull);
    expect(notifications3, 0);
  });

  testWidgets('addProductImage applies product and color image response maps',
      (tester) async {
    final h = await _mount(tester, colorActive: true);
    final context = tester.element(find.byType(Scaffold));
    final controller = h.controller;
    final callbacks = <String>[];
    void callback(bool ok, String? name, String? type, dynamic color) {
      callbacks.add('$ok:$name:$type:$color');
    }

    // Non-update color active map adds return image and color entry.
    h.service.uploadResponse = _ok({
      'image_name': 'img.png',
      'type': 'product',
      'storage': 's3',
      'color_image': {'color': 'FF0000'},
    });
    expect(
        await controller.addProductImage(context, ImageModel(type: 'product'),
            callback),
        isTrue);
    expect(controller.productReturnImageList,
        [{'image_name': 'img.png', 'storage': 's3'}]);
    expect(controller.colorImageObject.length, 1);
    expect(controller.colorImageObject.single.color, 'FF0000');
    expect(controller.colorImageObject.single.imageName?.key, 'img.png');
    expect(controller.colorImageObject.single.storage, 's3');
    expect(callbacks.single, 'true:img.png:product:FF0000');
    expect(controller.isLoading, isFalse);
    expect(controller.totalUploaded, 1);
    callbacks.clear();

    // Update replaces an existing color entry.
    controller.productReturnImageList = [];
    controller.imagesWithColorForUpdate = ['old.png'];
    controller.colorImageObject = [
      ColorImage(
          color: 'FF0000',
          imageName: ImageFullUrl(key: 'old.png'),
          storage: 'public')
    ];
    h.service.uploadResponse = _ok({
      'image_name': 'new.png',
      'type': 'product',
      'storage': 's3',
      'color_image': {'color': 'FF0000'},
    });
    expect(
        await controller.addProductImage(
            context, ImageModel(type: 'product'), callback,
            update: true, index: 0),
        isTrue);
    expect(controller.colorImageObject.length, 1);
    expect(controller.colorImageObject.single.imageName?.key, 'new.png');
    expect(controller.colorImageObject.single.storage, 's3');
    expect(controller.productReturnImageList,
        [{'image_name': 'new.png', 'storage': 's3'}]);
    callbacks.clear();

    // Update adds a new color entry when absent elsewhere.
    controller.productReturnImageList = [];
    controller.imagesWithColorForUpdate = ['placeholder'];
    controller.colorImageObject = [];
    controller.imagesWithColor = [];
    h.service.uploadResponse = _ok({
      'image_name': 'green.png',
      'type': 'product',
      'color_image': {'color': '00FF00'},
    });
    expect(
        await controller.addProductImage(
            context, ImageModel(type: 'product'), callback,
            update: true, index: 0),
        isTrue);
    expect(controller.colorImageObject.length, 1);
    expect(controller.colorImageObject.single.color, '00FF00');
    expect(controller.colorImageObject.single.imageName?.key, 'green.png');
    expect(controller.colorImageObject.single.storage, isNull);
    callbacks.clear();

    // Update skips adding when the color already exists in imagesWithColor.
    controller.productReturnImageList = [];
    controller.imagesWithColorForUpdate = ['placeholder'];
    controller.colorImageObject = [];
    controller.imagesWithColor = [ImageModel(color: '00FF00')];
    expect(
        await controller.addProductImage(
            context, ImageModel(type: 'product'), callback,
            update: true, index: 0),
        isTrue);
    expect(controller.colorImageObject, isEmpty);
    callbacks.clear();

    // Update index outside imagesWithColorForUpdate falls back to plain add.
    controller.imagesWithColorForUpdate = [];
    controller.imagesWithColor = [];
    h.service.uploadResponse = _ok({
      'image_name': 'fallback.png',
      'type': 'product',
      'color_image': {'color': 'ABCDEF'},
    });
    expect(
        await controller.addProductImage(
            context, ImageModel(type: 'product'), callback,
            update: true, index: 0),
        isTrue);
    expect(controller.colorImageObject.length, 1);
    expect(controller.colorImageObject.single.color, 'ABCDEF');
    expect(controller.colorImageObject.single.imageName?.key, 'fallback.png');
    callbacks.clear();

    // Non-map color image adds a null-colored entry; nonexistent map key.
    controller.colorImageObject = [];
    controller.productReturnImageList = [];
    h.service.uploadResponse = _ok({
      'image_name': 'no-color.png',
      'type': 'product',
      'color_image': 'invalid',
    });
    expect(
        await controller.addProductImage(context, ImageModel(), callback),
        isTrue);
    expect(controller.colorImageObject.single.color, isNull);
    expect(controller.productReturnImageList,
        [{'image_name': 'no-color.png', 'storage': 'public'}]);
    callbacks.clear();

    // Non-product type only invokes callback.
    final beforeImages = List<ColorImage>.from(controller.colorImageObject);
    controller.productReturnImageList = [];
    h.service.uploadResponse = _ok({
      'image_name': 'thumb.png',
      'type': 'thumbnail',
      'color_image': {'color': 'FF0000'},
    });
    expect(
        await controller.addProductImage(context, ImageModel(), callback),
        isTrue);
    expect(controller.productReturnImageList, isEmpty);
    expect(controller.colorImageObject, beforeImages);
    expect(callbacks.single, 'true:thumb.png:thumbnail:FF0000');
    callbacks.clear();

    // image_name "null" is not added to productReturnImageList.
    controller.colorImageObject = [];
    h.service.uploadResponse = _ok({
      'image_name': 'null',
      'type': 'product',
      'storage': 'public',
      'color_image': {'color': '111111'},
    });
    expect(
        await controller.addProductImage(context, ImageModel(), callback),
        isTrue);
    expect(controller.productReturnImageList, isEmpty);
    expect(controller.colorImageObject.single.imageName?.key, 'null');
    expect(callbacks.single, 'true:null:product:111111');
  });

  testWidgets(
      'addProductImage ignores color entries when color variation is inactive',
      (tester) async {
    final h = await _mount(tester, colorActive: false);
    final context = tester.element(find.byType(Scaffold));
    final callbacks = <String>[];
    h.service.uploadResponse = _ok({
      'image_name': 'plain.png',
      'type': 'product',
      'storage': 'public',
      'color_image': {'color': 'FF0000'},
    });
    expect(
        await h.controller.addProductImage(
            context, ImageModel(), (ok, name, type, color) {
          callbacks.add('$ok:$name:$type:$color');
        }),
        isTrue);
    expect(h.controller.productReturnImageList,
        [{'image_name': 'plain.png', 'storage': 'public'}]);
    expect(h.controller.colorImageObject, isEmpty);
    expect(callbacks.single, 'true:plain.png:product:FF0000');
  });

  test('onDeleteAllProductImage marks previous colors and deletes them',
      () async {
    final service = _Service();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    controller.previousColorImage = [
      ColorImage(
          color: 'FF0000',
          imageName: ImageFullUrl(key: 'old-red.png'),
          storage: 'public'),
      ColorImage(
          color: '00FF00',
          imageName: ImageFullUrl(key: 'old-green.png'),
          storage: 'public'),
    ];
    controller.imagesWithColor = [
      ImageModel(color: '#FF0000', image: XFile('new-red.png')),
      ImageModel(color: '#00FF00', image: null),
      ImageModel(color: '#0000FF', image: XFile('blue.png')),
    ];
    var notifications = 0;
    controller.addListener(() {
      notifications++;
    });

    await controller.onDeleteAllProductImage(true, 1, 0);
    expect(controller.isLoading, isFalse);
    expect(notifications, 2);

    final product = Product()..id = 1;
    await controller.onDeleteColorImages(product);
    expect(service.deleted, ['1:old-red.png:']);
    expect(service.imageRequests, ['1', '1']);

    // Deleted list was cleared, so a second pass does nothing.
    await controller.onDeleteColorImages(product);
    expect(service.deleted, ['1:old-red.png:']);

    // Early exits do not start loading or notify.
    notifications = 0;
    await controller.onDeleteAllProductImage(false, 1, 0);
    await controller.onDeleteAllProductImage(true, null, 0);
    await controller.onDeleteAllProductImage(true, 1, 1);
    controller.previousColorImage = [];
    await controller.onDeleteAllProductImage(true, 1, 0);
    expect(notifications, 0);
    expect(controller.isLoading, isFalse);
  });

  test('onDeleteAllProductImage skips when no colored image matches', () async {
    final service = _Service();
    final controller = AddProductImageController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    controller.previousColorImage = [
      ColorImage(
          color: 'FF0000',
          imageName: ImageFullUrl(key: 'old-red.png'),
          storage: 'public'),
    ];
    controller.imagesWithColor = [
      ImageModel(color: '#00FF00', image: XFile('new-green.png')),
      ImageModel(color: '#FF0000', image: null),
    ];
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.onDeleteAllProductImage(true, 1, 0);
    expect(notifications, 0);
    expect(controller.isLoading, isFalse);

    await controller.onDeleteColorImages(Product()..id = 1);
    expect(service.deleted, isEmpty);
    expect(service.imageRequests, isEmpty);
  });
}
