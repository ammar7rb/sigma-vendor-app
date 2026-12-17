import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/edt_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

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

class _Service extends Fake implements AddProductServiceInterface {}

class _Splash extends Fake with ChangeNotifier implements SplashController {
  final cfg.ConfigModel config = cfg.ConfigModel(
    languageList: [cfg.Language(code: 'en')],
    currencyList: [
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0)
    ],
    systemDefaultCurrency: 1,
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  );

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

Widget _app(List<SingleChildWidget> providers) {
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
      home: const Scaffold(body: SizedBox()),
    ),
  );
}

void main() {
  test('initDigitalProductVariation rebuilds types, extensions and saved files',
      () {
    final service = _Service();
    final controller = DigitalProductController(
        addProductServiceInterface: service);
    addTearDown(controller.dispose);

    controller.addDigitalProductVariation('Old');
    controller.addExtension(0, 'old');

    final edit = EditProductModel(
      id: 1,
      digitalProductFileTypes: const ['pdf', 'zip'],
      digitalProductExtensions: const {
        'pdf': ['pdf', 'PDFX'],
        'ZIP': ['zip'],
      },
      digitalVariation: [
        DigitalVariation(
            variantKey: 'pdf-pdf',
            price: 100,
            sku: 'SKU1',
            file: 'file1.pdf'),
        DigitalVariation(
            variantKey: 'pdf-pdfx', price: 200, sku: 'SKU2', file: null),
        DigitalVariation(
            variantKey: 'zip-zip', price: 50, sku: 'SKU3', file: 'file3.zip'),
        DigitalVariation(variantKey: 'unknown', price: 1, sku: 'X'),
      ],
    );

    controller.initDigitalProductVariation(edit);

    expect(controller.selectedDigitalVariation, ['Pdf', 'Zip']);
    expect(controller.digitalVariationExtantion, [
      ['pdf', 'PDFX'],
      ['zip']
    ]);
    expect(controller.extentionControllerList.length, 2);
    expect(controller.extentionControllerList.every((c) => c.text == ''),
        isTrue);
    expect(controller.editVariantKeys, [
      ['pdf-pdf', 'pdf-pdfx'],
      ['zip-zip']
    ]);
    expect(controller.variationFileList.length, 2);
    expect(controller.variationFileList[0].length, 2);
    expect(controller.variationFileList[0][0].priceController?.text, '100');
    expect(controller.variationFileList[0][0].skuController?.text, 'SKU1');
    expect(controller.variationFileList[0][0].fileName, 'file1.pdf');
    expect(controller.variationFileList[0][0].file, isNull);
    expect(controller.variationFileList[0][1].priceController?.text, '200');
    expect(controller.variationFileList[0][1].skuController?.text, 'SKU2');
    expect(controller.variationFileList[0][1].fileName, isNull);
    expect(controller.variationFileList[1].length, 1);
    expect(controller.variationFileList[1][0].priceController?.text, '50');
    expect(controller.variationFileList[1][0].skuController?.text, 'SKU3');
    expect(controller.variationFileList[1][0].fileName, 'file3.zip');
    expect(controller.isDigitalVariationLoading, [
      [false, false],
      [false]
    ]);

    // Null digitals reset all lists cleanly.
    controller.initDigitalProductVariation(EditProductModel(id: 2));
    expect(controller.selectedDigitalVariation, isEmpty);
    expect(controller.digitalVariationExtantion, isEmpty);
    expect(controller.extentionControllerList, isEmpty);
    expect(controller.editVariantKeys, isEmpty);
    expect(controller.variationFileList, isEmpty);
    expect(controller.isDigitalVariationLoading, isEmpty);
  });

  test('getDigitalVariationModel builds variant keys and payload maps', () {
    final service = _Service();
    final controller = DigitalProductController(
        addProductServiceInterface: service);
    addTearDown(controller.dispose);

    final empty = controller.getDigitalVariationModel();
    expect(empty.variationType, isEmpty);
    expect(empty.digitalVariantKey, isEmpty);
    expect(empty.variationKeys, isEmpty);
    expect(empty.digitalVariantFiles, isEmpty);
    expect(empty.digitalVariantSku, isEmpty);
    expect(empty.digitalVariantPrice, isEmpty);
    expect(empty.digitalVariantKeyMap, isEmpty);
    expect(empty.authors, isEmpty);
    expect(empty.publishingHouse, isEmpty);
    expect(empty.digitalProductPreview, isNull);

    controller.initDigitalProductVariation(EditProductModel(
      id: 1,
      digitalProductFileTypes: const ['pdf', 'zip'],
      digitalProductExtensions: const {
        'pdf': ['pdf', 'PDFX'],
        'ZIP': ['zip'],
      },
      digitalVariation: [
        DigitalVariation(
            variantKey: 'pdf-pdf', price: 100, sku: 'SKU1', file: 'f1'),
        DigitalVariation(
            variantKey: 'pdf-pdfx', price: 200, sku: 'SKU2', file: null),
        DigitalVariation(
            variantKey: 'zip-zip', price: 50, sku: 'SKU3', file: 'f3'),
      ],
    ));
    controller.addAuthor('Author A');
    controller.addAuthor('Author A');
    controller.addAuthor('Author B');
    controller.removeAuthor(1);
    controller.addPublishingHouse('House');
    controller.addPublishingHouse('House');

    final model = controller.getDigitalVariationModel();

    expect(model.variationType, ['pdf', 'zip']);
    expect(model.variationKeys, [
      ['pdf', 'PDFX'],
      ['zip']
    ]);
    expect(model.digitalVariantKey, ['pdf_pdf', 'pdf_pdfx', 'zip_zip']);
    expect(model.digitalVariantFiles, {
      'pdf_pdf': null,
      'pdf_pdfx': null,
      'zip_zip': null,
    });
    expect(model.digitalVariantSku, {
      'pdf_pdf': 'SKU1',
      'pdf_pdfx': 'SKU2',
      'zip_zip': 'SKU3',
    });
    expect(model.digitalVariantPrice, {
      'pdf_pdf': '100',
      'pdf_pdfx': '200',
      'zip_zip': '50',
    });
    expect(model.digitalVariantKeyMap, {
      'pdf_pdf': 'pdf-pdf',
      'pdf_pdfx': 'pdf-pdfx',
      'zip_zip': 'zip-zip',
    });
    expect(model.authors, ['Author A']);
    expect(model.publishingHouse, ['House']);
    expect(model.digitalProductPreview, isNull);
  });

  testWidgets(
      'pickFileForDigitalProduct and preview validate extension, size and cancel',
      (tester) async {
    final service = _Service();
    final controller = DigitalProductController(
        addProductServiceInterface: service);
    final splash = _Splash();
    addTearDown(controller.dispose);
    addTearDown(splash.dispose);

    final tempDir = Directory.systemTemp.createTempSync('v03_digital_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final filePath = '${tempDir.path}/doc.pdf';
    File(filePath).writeAsBytesSync([1, 2, 3]);

    const channel = MethodChannel('miguelruivo.flutter.plugins.filepicker');
    Object? pickerResult;
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return pickerResult;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(_app([
      ChangeNotifierProvider<DigitalProductController>.value(value: controller),
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ]));

    controller.addDigitalProductVariation('Pdf');
    controller.addExtension(0, 'pdf');
    controller.variationFileList[0][0].priceController!.text = '10';
    var notifications = 0;
    controller.addListener(() => notifications++);
    final scaffoldContext = tester.element(find.byType(Scaffold));

    Future<void> runPicker(void Function() action) async {
      await tester.runAsync(() async {
        action();
        await Future<void>.delayed(const Duration(milliseconds: 120));
      });
      await tester.pump();
    }

    // Cancelled picker: no file set, but listeners are notified.
    pickerResult = null;
    await runPicker(() => controller.pickFileForDigitalProduct(0, 0));
    expect(controller.variationFileList[0][0].file, isNull);
    expect(controller.variationFileList[0][0].fileName, isNull);
    expect(notifications, 1);

    // Invalid extension is rejected with an error snackbar.
    pickerResult = [
      {
        'name': 'evil.php',
        'path': filePath,
        'size': 3,
        'bytes': Uint8List.fromList([1, 2, 3]),
        'identifier': null,
      }
    ];
    await runPicker(() => controller.pickFileForDigitalProduct(0, 0));
    expect(find.text('invalid_file_type '), findsOneWidget);
    expect(controller.variationFileList[0][0].file, isNull);
    expect(controller.variationFileList[0][0].fileName, isNull);
    ScaffoldMessenger.of(scaffoldContext).removeCurrentSnackBar();
    await tester.pump();

    // Oversized file is rejected with the configured maximum.
    splash.config.systemImageFileUploadMaxSize = 0;
    pickerResult = [
      {
        'name': 'doc.pdf',
        'path': filePath,
        'size': 3,
        'bytes': Uint8List.fromList([1, 2, 3]),
        'identifier': null,
      }
    ];
    await runPicker(() => controller.pickFileForDigitalProduct(0, 0));
    expect(find.text('maximum_image_size 0MB'), findsOneWidget);
    expect(controller.variationFileList[0][0].file, isNull);
    expect(controller.variationFileList[0][0].fileName, isNull);
    ScaffoldMessenger.of(scaffoldContext).removeCurrentSnackBar();
    await tester.pump();

    // Valid file is stored with its original name.
    splash.config.systemImageFileUploadMaxSize = 2;
    await runPicker(() => controller.pickFileForDigitalProduct(0, 0));
    expect(controller.variationFileList[0][0].file?.path, filePath);
    expect(controller.variationFileList[0][0].fileName, 'doc.pdf');
    expect(calls.last.method, 'custom');

    // Preview: invalid extension and oversize keep previous preview.
    pickerResult = [
      {
        'name': 'evil.php',
        'path': filePath,
        'size': 3,
        'bytes': Uint8List.fromList([1, 2, 3]),
        'identifier': null,
      }
    ];
    await runPicker(controller.pickFileDigitalProductPreview);
    expect(find.text('invalid_file_type '), findsOneWidget);
    expect(controller.digitalProductPreview, isNull);
    ScaffoldMessenger.of(scaffoldContext).removeCurrentSnackBar();
    await tester.pump();

    splash.config.systemImageFileUploadMaxSize = 0;
    pickerResult = [
      {
        'name': 'preview.png',
        'path': filePath,
        'size': 3,
        'bytes': Uint8List.fromList([1, 2, 3]),
        'identifier': null,
      }
    ];
    await runPicker(controller.pickFileDigitalProductPreview);
    expect(find.text('maximum_image_size 0MB'), findsOneWidget);
    expect(controller.digitalProductPreview, isNull);
    ScaffoldMessenger.of(scaffoldContext).removeCurrentSnackBar();
    await tester.pump();

    // Valid preview sets the XFile.
    splash.config.systemImageFileUploadMaxSize = 2;
    await runPicker(controller.pickFileDigitalProductPreview);
    expect(controller.digitalProductPreview?.path, filePath);

    // Invalid extension keeps the already-set preview untouched.
    pickerResult = [
      {
        'name': 'evil.php',
        'path': filePath,
        'size': 3,
        'bytes': Uint8List.fromList([1, 2, 3]),
        'identifier': null,
      }
    ];
    await runPicker(controller.pickFileDigitalProductPreview);
    expect(controller.digitalProductPreview?.path, filePath);
    expect(controller.isPreviewLoading, isFalse);
    ScaffoldMessenger.of(scaffoldContext).removeCurrentSnackBar();
    await tester.pump();
  });
}
