import 'dart:io';

import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/dropdown_decorator_widget.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/addProduct/widgets/digital_product_widget.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/utill/images.dart';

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

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash() : super(serviceInterface: _SplashService()) {
    config = ConfigModel(
      currencyModel: 'single_currency',
      decimalPointSettings: 2,
    )..systemGeneralFileUploadMaxSize = 2;
  }

  late ConfigModel config;

  @override
  ConfigModel? get configModel => config;
}

class _ProductService extends Fake implements AddProductServiceInterface {}

class _Harness {
  _Harness(this.addProduct, this.digitalProduct, this.splash);

  final AddProductController addProduct;
  final DigitalProductController digitalProduct;
  final _Splash splash;
}

ThemeData _theme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A428A)),
      primaryColor: const Color(0xFF1A428A),
      cardColor: Colors.white,
      hintColor: const Color(0xFF667085),
      highlightColor: const Color(0xFFF2F4F7),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF101828)),
        bodySmall: TextStyle(color: Color(0xFF475467)),
      ),
    );

Future<_Harness> _pump(
  WidgetTester tester, {
  required int productTypeIndex,
  int digitalTypeIndex = 1,
  bool fromNextScreen = true,
  Product? product,
  bool includeDigitalProvider = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final service = _ProductService();
  final addProduct = AddProductController(shopServiceInterface: service)
    ..setProductTypeIndex(productTypeIndex, false);
  final digitalProduct = DigitalProductController(
      addProductServiceInterface: service)
    ..setDigitalProductTypeIndex(digitalTypeIndex, false);
  final splash = _Splash();
  addTearDown(addProduct.dispose);
  addTearDown(digitalProduct.dispose);
  addTearDown(splash.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<AddProductController>.value(value: addProduct),
      if (includeDigitalProvider)
        ChangeNotifierProvider<DigitalProductController>.value(
            value: digitalProduct),
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [_KeyLabelsDelegate()],
      theme: _theme(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: DigitalProductWidget(
            resProvider: addProduct,
            product: product,
            fromAddProductNextScreen: fromNextScreen,
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
  return _Harness(addProduct, digitalProduct, splash);
}

class _PickerMock {
  _PickerMock() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return result;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null));
  }

  static const MethodChannel _channel =
      MethodChannel('miguelruivo.flutter.plugins.filepicker');

  final List<MethodCall> calls = [];
  List<Map<String, Object?>>? result;

  void returnFile(String name, String path, {int size = 3}) {
    result = [
      {
        'name': name,
        'path': path,
        'size': size,
        'bytes': Uint8List.fromList([1, 2, 3]),
        'identifier': null,
      }
    ];
  }
}

Future<void> _settlePicker(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
  });
  await tester.pump();
}

Future<void> _clearSnackBar(WidgetTester tester) async {
  final context = tester.element(find.byType(Scaffold));
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  await tester.pump();
}

void main() {
  testWidgets('dropdown mode shows product types and skips digital provider',
      (tester) async {
    final harness = await _pump(
      tester,
      productTypeIndex: 0,
      fromNextScreen: false,
      includeDigitalProvider: false,
    );

    expect(find.byType(DropdownDecoratorWidget), findsOneWidget);
    expect(find.text('product_type'), findsOneWidget);
    final dropdown =
        tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>));
    expect(dropdown.value, 'physical');
    expect(find.text('upload_file'), findsNothing);
    expect(find.text('click_to_add'), findsNothing);
    expect(harness.addProduct.productTypeIndex, 0);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('digital').last);
    await tester.pumpAndSettle();
    expect(harness.addProduct.productTypeIndex, 1);

    final digitalHarness = await _pump(
      tester,
      productTypeIndex: 1,
      fromNextScreen: false,
      includeDigitalProvider: false,
    );
    final digitalDropdown =
        tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>));
    expect(digitalDropdown.value, 'digital');

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('physical').last);
    await tester.pumpAndSettle();
    expect(digitalHarness.addProduct.productTypeIndex, 0);
  });

  testWidgets('upload box only appears for digital file type on next screen',
      (tester) async {
    await _pump(tester, productTypeIndex: 0);
    expect(find.text('upload_file'), findsNothing);
    expect(find.text('click_to_add'), findsNothing);

    await _pump(tester, productTypeIndex: 1, digitalTypeIndex: 0);
    expect(find.text('upload_file'), findsNothing);
    expect(find.text('click_to_add'), findsNothing);

    await _pump(tester, productTypeIndex: 1, digitalTypeIndex: 1);
    expect(find.text('upload_file'), findsOneWidget);
    expect(find.text('click_to_add'), findsOneWidget);
    expect(find.byType(DottedBorder), findsOneWidget);
    final titleText = tester.widget<Text>(find.text('upload_file'));
    expect(titleText.style?.fontSize, 16);
    expect(titleText.style?.fontWeight, FontWeight.w600);
    expect(titleText.style?.color, const Color(0xFF101828));
    expect(titleText.overflow, TextOverflow.ellipsis);
    final dotted = tester.widget<DottedBorder>(find.byType(DottedBorder));
    final options = dotted.options as RoundedRectDottedBorderOptions;
    expect(options.radius, const Radius.circular(8));
    expect(options.padding, const EdgeInsets.all(5));
    expect(options.dashPattern, const [4, 5]);
    expect(options.color, const Color(0xFF667085));
    expect(find.byType(DropdownDecoratorWidget), findsNothing);
  });

  testWidgets('existing digital file name replaces click to add',
      (tester) async {
    await _pump(
      tester,
      productTypeIndex: 1,
      product: Product(id: 1, digitalFileReady: 'manual.pdf'),
    );

    expect(find.text('upload_file'), findsOneWidget);
    expect(find.text('manual.pdf'), findsOneWidget);
    expect(find.text('click_to_add'), findsNothing);
    final fileIcon = tester.widget<Image>(find.byWidgetPredicate((widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName ==
            Images.digitalPreviewFileIcon));
    expect(fileIcon, isNotNull);
  });

  testWidgets('valid file picked from click to add updates controller and UI',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('v07_digital_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final filePath = '${tempDir.path}/doc.pdf';
    File(filePath).writeAsBytesSync([1, 2, 3]);
    final picker = _PickerMock()..returnFile('doc.pdf', filePath);

    final harness = await _pump(tester, productTypeIndex: 1);

    await tester.tap(find.text('click_to_add'));
    await _settlePicker(tester);

    expect(picker.calls, hasLength(1));
    expect(picker.calls.single.method, 'custom');
    expect(harness.digitalProduct.selectedDigitalProductFile?.path, filePath);
    expect(find.text('doc.pdf'), findsOneWidget);
    expect(find.text('click_to_add'), findsNothing);
  });

  testWidgets('valid file picked from upload header also updates controller',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('v07_digital_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final filePath = '${tempDir.path}/guide.pdf';
    File(filePath).writeAsBytesSync([1, 2, 3]);
    final picker = _PickerMock()..returnFile('guide.pdf', filePath);

    final harness = await _pump(tester, productTypeIndex: 1);

    await tester.tap(find.text('upload_file'));
    await _settlePicker(tester);

    expect(picker.calls, hasLength(1));
    expect(harness.digitalProduct.selectedDigitalProductFile?.path, filePath);
    expect(find.text('guide.pdf'), findsOneWidget);
  });

  testWidgets('disallowed extension shows error snackbar and keeps state',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('v07_digital_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final filePath = '${tempDir.path}/evil.php';
    File(filePath).writeAsBytesSync([1, 2, 3]);
    _PickerMock().returnFile('evil.php', filePath);

    final harness = await _pump(tester, productTypeIndex: 1);

    await tester.tap(find.text('click_to_add'));
    await _settlePicker(tester);

    expect(find.text('invalid_file_type '), findsOneWidget);
    expect(harness.digitalProduct.selectedDigitalProductFile, isNull);
    expect(find.text('click_to_add'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  testWidgets('file larger than configured limit shows warning and keeps state',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('v07_digital_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final filePath = '${tempDir.path}/big.pdf';
    File(filePath).writeAsBytesSync([1, 2, 3]);
    _PickerMock().returnFile('big.pdf', filePath);

    final harness = await _pump(tester, productTypeIndex: 1);
    harness.splash.config.systemGeneralFileUploadMaxSize = 0;

    await tester.tap(find.text('click_to_add'));
    await _settlePicker(tester);

    expect(find.text('maximum_image_size 0MB'), findsOneWidget);
    expect(harness.digitalProduct.selectedDigitalProductFile, isNull);
    expect(find.text('click_to_add'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  testWidgets('zip file picked from click to add is accepted', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('v07_digital_');
    addTearDown(() {
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final filePath = '${tempDir.path}/archive.zip';
    File(filePath).writeAsBytesSync([1, 2, 3]);
    _PickerMock().returnFile('archive.zip', filePath);

    final harness = await _pump(tester, productTypeIndex: 1);

    await tester.tap(find.text('click_to_add'));
    await _settlePicker(tester);

    expect(find.text('invalid_file_type '), findsNothing);
    expect(harness.digitalProduct.selectedDigitalProductFile?.path, filePath);
    expect(find.text('archive.zip'), findsOneWidget);
  });

  testWidgets('zip file picked through upload header is accepted in production',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('v07_digital_');
    addTearDown(() {
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final filePath = '${tempDir.path}/archive.zip';
    File(filePath).writeAsBytesSync([1, 2, 3]);
    _PickerMock().returnFile('archive.zip', filePath);

    final harness = await _pump(tester, productTypeIndex: 1);

    await tester.tap(find.text('upload_file'));
    await _settlePicker(tester);

    expect(find.text('invalid_file_type '), findsNothing);
    expect(harness.digitalProduct.selectedDigitalProductFile?.path, filePath);
    expect(find.text('archive.zip'), findsOneWidget);
  });

  testWidgets('cancelled picker leaves selection unchanged', (tester) async {
    final picker = _PickerMock();
    picker.result = null;

    final harness = await _pump(tester, productTypeIndex: 1);

    await tester.tap(find.text('click_to_add'));
    await _settlePicker(tester);

    expect(picker.calls, hasLength(1));
    expect(harness.digitalProduct.selectedDigitalProductFile, isNull);
    expect(find.text('click_to_add'), findsOneWidget);
    expect(find.text('invalid_file_type '), findsNothing);
    expect(find.textContaining('maximum_image_size'), findsNothing);
  });
}
