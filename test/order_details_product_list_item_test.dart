import 'dart:io';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
// ignore: implementation_imports
import 'package:file_picker/src/platform/file_picker_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order_details/controllers/order_details_controller.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_details_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/order_product_list_item_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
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

class _SplashServiceFake implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashFake extends SplashController {
  _SplashFake() : super(serviceInterface: _SplashServiceFake());

  @override
  ConfigModel get configModel =>
      ConfigModel(currencyModel: 'single_currency', decimalPointSettings: 2)
        ..currencySymbolPosition = 'right';

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);
}

class _OrderDetailsServiceFake implements OrderDetailsServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingOrderDetailsController extends OrderDetailsController {
  _RecordingOrderDetailsController()
      : super(orderDetailsServiceInterface: _OrderDetailsServiceFake());

  final List<Map<String, Object?>> downloads = [];
  final List<Map<String, Object?>> uploads = [];
  File? selected;
  bool downloadLoading = false;
  int activeDownloadIndex = -1;
  bool uploadLoading = false;

  @override
  bool get isDownloadLoading => downloadLoading;

  @override
  int get downloadIndex => activeDownloadIndex;

  @override
  bool get isUploadLoading => uploadLoading;

  @override
  File? get selectedFileForImport => selected;

  @override
  void setSelectedFileName(File? fileName) {
    selected = fileName;
    notifyListeners();
  }

  @override
  void productDownload(
      {required String url,
      required String fileName,
      required int index,
      bool isIos = false}) {
    downloads.add({'url': url, 'fileName': fileName, 'index': index});
  }

  @override
  Future<ApiResponse> uploadReadyAfterSellDigitalProduct(BuildContext context,
      File? digitalProductAfterSellFile, String token, String orderId) async {
    uploads.add({
      'file': digitalProductAfterSellFile?.path,
      'token': token,
      'orderId': orderId,
    });
    return ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/upload'),
        statusCode: 200,
        data: {}));
  }
}

class _AuthServiceFake implements AuthServiceInterface {
  @override
  String getUserToken() => 'auth-token';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FilePickerFixture extends FilePickerPlatform {
  _FilePickerFixture(this.path);
  final String? path;
  List<String>? allowedExtensions;
  FileType? type;

  @override
  Future<FilePickerResult?> pickFiles(
      {String? dialogTitle,
      String? initialDirectory,
      FileType type = FileType.any,
      List<String>? allowedExtensions,
      Function(FilePickerStatus)? onFileLoading,
      int compressionQuality = 0,
      bool allowMultiple = false,
      bool withData = false,
      bool withReadStream = false,
      bool lockParentWindow = false,
      bool readSequential = false,
      bool cancelUploadOnWindowBlur = true}) async {
    this.type = type;
    this.allowedExtensions = allowedExtensions;
    if (path == null) return null;
    final file = File(path!);
    return FilePickerResult([
      PlatformFile(name: 'guide.pdf', size: file.lengthSync(), path: path)
    ]);
  }
}

Map<String, dynamic> _physicalJson({
  String name = 'جهاز ضغط',
  String? variant,
  double discount = 0,
  String? discountType = 'flat',
  double unitPrice = 100,
  int qty = 2,
  List<Map<String, dynamic>>? variation,
  Map<String, dynamic>? clearanceSale,
}) =>
    {
      'id': 9,
      'order_id': 5,
      'product_id': 3,
      'seller_id': 1,
      'qty': qty,
      'price': 80,
      'tax': 0,
      'discount': discount,
      'discount_type': discountType,
      'variant': variant,
      'product_details': {
        'id': 3,
        'name': name,
        'product_type': 'physical',
        'unit_price': unitPrice,
        'purchase_price': 50,
        'discount': discount,
        'discount_type': discountType,
        'variation': variation ?? [],
        'thumbnail_full_url': {
          'key': 'thumb',
          'path': 'https://img.test/thumb.png',
          'status': 200,
        },
        if (clearanceSale != null) 'clearance_sale': clearanceSale,
      },
    };

Map<String, dynamic> _digitalJson({
  String name = 'كتاب رقمي',
  String? variant,
  String? digitalProductType = 'ready_after_sell',
  double discount = 0,
  String? discountType = 'flat',
  double unitPrice = 150,
  String? digitalFileAfterSell,
  Map<String, dynamic>? afterSellFullUrl,
  Map<String, dynamic>? readyFullUrl,
  List<Map<String, dynamic>>? digitalVariation,
}) =>
    {
      'id': 12,
      'order_id': 5,
      'product_id': 4,
      'seller_id': 1,
      'qty': 1,
      'price': 150,
      'tax': 0,
      'discount': discount,
      'discount_type': discountType,
      'variant': variant,
      'digital_file_after_sell': digitalFileAfterSell,
      if (afterSellFullUrl != null)
        'digital_file_after_sell_full_url': afterSellFullUrl,
      'product_details': {
        'id': 4,
        'name': name,
        'product_type': 'digital',
        'digital_product_type': digitalProductType,
        'unit_price': unitPrice,
        'purchase_price': 50,
        'discount': discount,
        'discount_type': discountType,
        if (digitalVariation != null) 'digital_variation': digitalVariation,
        if (readyFullUrl != null) 'digital_file_ready_full_url': readyFullUrl,
        'thumbnail_full_url': {
          'key': 'thumb',
          'path': 'https://img.test/digital.png',
          'status': 200,
        },
      },
    };

Widget _wrap(
  Widget child, {
  required SplashController splash,
  OrderDetailsController? details,
  AuthController? auth,
}) {
  final providers = <ChangeNotifierProvider<ChangeNotifier>>[
    ChangeNotifierProvider<SplashController>.value(value: splash),
    if (details != null)
      ChangeNotifierProvider<OrderDetailsController>.value(value: details),
    if (auth != null) ChangeNotifierProvider<AuthController>.value(value: auth),
  ];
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
      home: Scaffold(
        body: SingleChildScrollView(child: child),
      ),
    ),
  );
}

const MethodChannel _downloaderChannel = MethodChannel('vn.hunghd/downloader');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SplashController splash;
  late _RecordingOrderDetailsController details;
  late AuthController auth;

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_downloaderChannel, (call) async => null);
    await (FontLoader('VendorCare')
          ..addFont(rootBundle
              .load('assets/font/vendor-care/IBMPlexSansArabic-400.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    if (!FlutterDownloader.initialized) {
      await FlutterDownloader.initialize();
    }
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_downloaderChannel, null);
  });

  setUp(() {
    splash = _SplashFake();
    details = _RecordingOrderDetailsController();
    auth = AuthController(authServiceInterface: _AuthServiceFake());
  });

  tearDown(() {
    splash.dispose();
    details.dispose();
    auth.dispose();
  });

  testWidgets('physical product renders name, variant, qty and plain price',
      (tester) async {
    final model = OrderDetailsModel.fromJson(
        _physicalJson(name: 'جهاز قياس', variant: 'blue'));
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('جهاز قياس'), findsOneWidget);
    expect(find.text('blue'), findsOneWidget);
    expect(find.text('qty'), findsOneWidget);
    expect(find.text(': 2'), findsOneWidget);
    expect(find.text('100.00EGP'), findsOneWidget);
    expect(find.text('download'), findsNothing);
  });

  testWidgets('discount shows struck original and discounted final price',
      (tester) async {
    final model = OrderDetailsModel.fromJson(
        _physicalJson(discount: 10, discountType: 'flat'));
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();

    expect(find.text('100.00EGP'), findsOneWidget);
    expect(find.text('90.00EGP'), findsOneWidget);
    final original = tester.widget<Text>(find.text('100.00EGP'));
    expect(original.style?.decoration, TextDecoration.lineThrough);
    expect(find.text('-10.00EGP'), findsOneWidget);
  });

  testWidgets('matching variation price is used for physical products',
      (tester) async {
    final model = OrderDetailsModel.fromJson(_physicalJson(
      variant: 'blue',
      unitPrice: 100,
      discount: 10,
      variation: [
        {'type': 'red', 'price': 130, 'sku': 'r', 'qty': 3},
        {'type': 'blue', 'price': 120, 'sku': 'b', 'qty': 3},
      ],
    ));
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();

    expect(find.text('120.00EGP'), findsOneWidget);
    expect(find.text('110.00EGP'), findsOneWidget);
  });

  testWidgets('clearance sale drives the discount badge and percentage',
      (tester) async {
    final model = OrderDetailsModel.fromJson(_physicalJson(
      discount: 0,
      discountType: null,
      clearanceSale: {
        'discount_type': 'percent',
        'discount_amount': 15,
      },
    ));
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();

    expect(find.text('-15.0 %'), findsOneWidget);
    expect(find.text('100.00EGP'), findsOneWidget);
  });

  testWidgets('missing product details collapses the item', (tester) async {
    final model = OrderDetailsModel.fromJson({
      'id': 9,
      'order_id': 5,
      'product_id': 3,
      'seller_id': 1,
      'qty': 1,
      'price': 10,
      'tax': 0,
      'discount': 0,
    });
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(OrderedProductListItemWidget), findsOneWidget);
    expect(find.text('qty'), findsNothing);
  });

  testWidgets('digital ready_after_sell without uploaded file blocks download',
      (tester) async {
    final model = OrderDetailsModel.fromJson(_digitalJson());
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();

    expect(find.text('كتاب رقمي'), findsOneWidget);
    expect(find.text('download'), findsOneWidget);
    expect(find.text('choose_file'), findsOneWidget);
    await tester.tap(find.text('download'));
    await tester.pump();
    expect(details.downloads, isEmpty);
    expect(find.text('product_not_uploaded_yet'), findsOneWidget);
  });

  testWidgets('digital ready_after_sell downloads the after-sell file',
      (tester) async {
    final model = OrderDetailsModel.fromJson(_digitalJson(
      digitalFileAfterSell: 'file.pdf',
      afterSellFullUrl: {
        'key': 'stored.pdf',
        'path': 'https://files.test/after.pdf',
        'status': 200,
      },
    ));
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 2, length: 3),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();

    await tester.tap(find.text('download'));
    await tester.pump();
    expect(details.downloads.single, {
      'url': 'https://files.test/after.pdf',
      'fileName': 'stored.pdf',
      'index': 2,
    });
  });

  testWidgets('digital main-ready file downloads its product ready url',
      (tester) async {
    final model = OrderDetailsModel.fromJson(_digitalJson(
      digitalProductType: 'ready_main_file',
      readyFullUrl: {
        'key': 'main.pdf',
        'path': 'https://files.test/main.pdf',
        'status': 200,
      },
    ));
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 1, length: 2),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();

    expect(find.text('choose_file'), findsNothing);
    await tester.tap(find.text('download'));
    await tester.pump();
    expect(details.downloads.single, {
      'url': 'https://files.test/main.pdf',
      'fileName': 'main.pdf',
      'index': 1,
    });
  });

  testWidgets('digital variation price is used when variant matches',
      (tester) async {
    final model = OrderDetailsModel.fromJson(_digitalJson(
      variant: 'basic',
      unitPrice: 300,
      digitalVariation: [
        {'variant_key': 'other', 'price': 200},
        {'variant_key': 'basic', 'price': 150},
      ],
    ));
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();

    expect(find.text('150.00EGP'), findsOneWidget);
    expect(find.text('basic'), findsOneWidget);
  });

  testWidgets('rebuilding with another product does not reuse old variation',
      (tester) async {
    final first = OrderDetailsModel.fromJson(_physicalJson(
      variant: 'blue',
      unitPrice: 100,
      discount: 0,
      variation: [
        {'type': 'blue', 'price': 50, 'sku': 'b', 'qty': 1}
      ],
    ));
    final second = OrderDetailsModel.fromJson(_physicalJson(
      variant: 'green',
      unitPrice: 100,
      discount: 0,
      variation: [
        {'type': 'other', 'price': 999, 'sku': 'o', 'qty': 1}
      ],
    ));
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: first, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();
    expect(find.text('50.00EGP'), findsOneWidget);

    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: second, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();
    expect(find.text('50.00EGP'), findsNothing);
    expect(find.text('0.00EGP'), findsOneWidget);
  });

  testWidgets('disposing item releases the downloader callback port',
      (tester) async {
    final model = OrderDetailsModel.fromJson(_physicalJson());
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();
    expect(IsolateNameServer.lookupPortByName('downloader_send_port'),
        isNotNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(IsolateNameServer.lookupPortByName('downloader_send_port'), isNull);
  });

  testWidgets('picking a valid file shows upload and submits selected file',
      (tester) async {
    final old = FilePickerPlatform.instance;
    late Directory dir;
    late File file;
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('sigma_item_test');
      file = File('${dir.path}/guide.pdf')..writeAsBytesSync([1, 2, 3]);
    });
    addTearDown(() => dir.deleteSync(recursive: true));
    final picker = _FilePickerFixture(file.path);
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = old);
    final model = OrderDetailsModel.fromJson(_digitalJson(
      digitalFileAfterSell: null,
      digitalProductType: 'ready_after_sell',
    ));
    await tester.pumpWidget(_wrap(
      OrderedProductListItemWidget(
          orderDetailsModel: model, orderId: 5, index: 0, length: 1),
      splash: splash,
      details: details,
      auth: auth,
    ));
    await tester.pump();

    await tester.tap(find.text('choose_file'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(picker.type, FileType.custom);
    expect(picker.allowedExtensions, contains('exe'));
    expect(tester.takeException(), isNull);
    expect(find.text('guide.pdf'), findsOneWidget);
    expect(find.text('upload'), findsOneWidget);
    expect(details.selected?.path, file.path);

    await tester.tap(find.text('upload'));
    await tester.pump();
    expect(details.uploads.single['file'], file.path);
    expect(details.uploads.single['token'], 'auth-token');
    expect(details.uploads.single['orderId'], '12');
  });
}

