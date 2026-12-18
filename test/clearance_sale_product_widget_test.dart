import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/clearance_sale/controllers/clearance_sale_controller.dart';
import 'package:sixvalley_vendor_app/features/clearance_sale/domain/models/clearnace_sale_product_model.dart';
import 'package:sixvalley_vendor_app/features/clearance_sale/domain/services/clearance_sale_service_interface.dart';
import 'package:sixvalley_vendor_app/features/clearance_sale/widgets/clearance_product_update_widget.dart';
import 'package:sixvalley_vendor_app/features/clearance_sale/widgets/clearance_product_widget.dart';
import 'package:sixvalley_vendor_app/features/clearance_sale/widgets/delete_confiramation_dialog_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

ApiResponse _ok(dynamic data) => ApiResponse.withSuccess(Response(
    requestOptions: RequestOptions(path: '/clearance'),
    statusCode: 200,
    data: data));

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

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash() : super(serviceInterface: _SplashService());

  final ConfigModel _config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..currencySymbolPosition = 'right';

  @override
  ConfigModel? get configModel => _config;

  @override
  CurrencyList? get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);

  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(code: 'USD', symbol: r'$', exchangeRate: 1);
}

class _ClearanceService extends Fake implements ClearanceSaleServiceInterface {
  final List<List<int>> statusCalls = [];
  ApiResponse? configResponse;
  Map<String, dynamic>? productListData;

  @override
  Future<dynamic> clearanceSaleProductStatusUpdate(
      int productId, int isActive) {
    statusCalls.add([productId, isActive]);
    return Future.value(_ok({'message': 'updated'}));
  }

  @override
  Future<dynamic> getConfigData() =>
      Future.value(configResponse ?? _ok({'products': []}));

  @override
  Future<dynamic> getClearanceSaleProductList(int offset) =>
      Future.value(_ok(productListData ?? {'products': []}));
}

ThemeData _theme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A428A)),
      primaryColor: const Color(0xFF1A428A),
      cardColor: Colors.white,
      hintColor: const Color(0xFF667085),
      highlightColor: const Color(0xFFF2F4F7),
      disabledColor: const Color(0xFF98A2B3),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF101828)),
      ),
    );

Map<String, dynamic> _productJson({
  bool physical = true,
  double unitPrice = 100,
  double purchasePrice = 80,
  double discount = 0,
  String discountType = 'flat',
  int stock = 7,
  String? clearanceDiscountType = 'flat',
  double? clearanceDiscountAmount = 10,
  List<Map<String, dynamic>>? variation,
}) {
  return {
    'id': 9,
    'name': 'Paracetamol',
    'product_type': physical ? 'physical' : 'digital',
    'unit_price': unitPrice,
    'purchase_price': purchasePrice,
    'discount': discount,
    'discount_type': discountType,
    'current_stock': stock,
    'category': {'id': 3, 'name': 'Painkillers'},
    'brand': {'id': 4, 'name': 'Sigma'},
    if (clearanceDiscountType != null)
      'clearance_sale': {
        'discount_type': clearanceDiscountType,
        if (clearanceDiscountAmount != null)
          'discount_amount': clearanceDiscountAmount,
      },
    if (variation != null) 'variation': variation,
  };
}

Map<String, dynamic> _outerJson({
  int productId = 9,
  int isActive = 1,
  String discountType = 'percentage',
  double discountAmount = 10,
  Map<String, dynamic>? product,
}) {
  return {
    'id': 1,
    'added_by': 'seller',
    'user_id': 5,
    'shop_id': 2,
    'product_id': productId,
    'is_active': isActive,
    'discount_type': discountType,
    'discount_amount': '$discountAmount',
    'product': product ?? _productJson(),
  };
}

class _Harness {
  _Harness(this.service, this.controller);

  final _ClearanceService service;
  final ClearanceSaleController controller;
}

Future<_Harness> _pump(
  WidgetTester tester,
  Products products, {
  List<Map<String, dynamic>>? serviceProducts,
  bool populateService = true,
  int? index = 0,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final service = _ClearanceService();
  if (populateService) {
    service.productListData = {
      'total_size': 1,
      'limit': 10,
      'offset': 1,
      'products': serviceProducts ?? [_outerJson()],
    };
  }
  final controller =
      ClearanceSaleController(chatServiceInterface: service);
  final splash = _Splash();
  addTearDown(controller.dispose);
  addTearDown(splash.dispose);
  if (populateService) {
    await controller.getClearanceSaleProductList(1);
  }

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<ClearanceSaleController>.value(value: controller),
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: _theme(),
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
      ],
      home: Scaffold(
        body: SingleChildScrollView(
          child: ClearanceProductWidget(products: products, index: index),
        ),
      ),
    ),
  ));
  await tester.pump();
  return _Harness(service, controller);
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.more_vert));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders physical product details, discounted price and menu',
      (tester) async {
    final products = Products.fromJson(_outerJson());
    await _pump(tester, products);

    expect(tester.takeException(), isNull);
    expect(find.text('Paracetamol'), findsOneWidget);
    expect(find.text('category : '), findsOneWidget);
    expect(find.text('Painkillers'), findsOneWidget);
    expect(find.text(' | '), findsNWidgets(2));
    expect(find.text('brand : '), findsOneWidget);
    expect(find.text('Sigma'), findsOneWidget);
    expect(find.text('stock : '), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('10.0%'), findsOneWidget);
    expect(find.text('discount'), findsOneWidget);
    expect(find.text('90.00EGP'), findsOneWidget);
    expect(find.text('100.00EGP'), findsOneWidget);
    final struck = tester.widget<Text>(find.text('100.00EGP'));
    expect(struck.style?.decoration, TextDecoration.lineThrough);
    expect(struck.style?.fontSize, 14);
    expect(find.byIcon(Icons.more_vert), findsOneWidget);

    await _openMenu(tester);
    expect(find.text('statuss'), findsOneWidget);
    expect(find.text('edit_discount'), findsOneWidget);
    expect(find.text('delete_product'), findsOneWidget);
    expect(find.byIcon(Icons.edit), findsOneWidget);
    expect(find.byIcon(Icons.delete), findsOneWidget);
    final toggle = tester.widget<FlutterSwitch>(find.byType(FlutterSwitch));
    expect(toggle.value, isTrue);
    expect(toggle.width, 40.0);
    expect(toggle.height, 20.0);
    expect(toggle.toggleSize, 18.0);
  });

  testWidgets('toggling status switch sends the product id and flips local state',
      (tester) async {
    final products = Products.fromJson(_outerJson());
    final harness = await _pump(tester, products);
    expect(harness.controller.clearanceSaleProductModel?.products?.length, 1);

    await _openMenu(tester);
    await tester.tap(find.byType(FlutterSwitch));
    await tester.pump();

    expect(harness.service.statusCalls, [
      [9, 0]
    ]);
    expect(
        harness.controller.clearanceSaleProductModel!.products![0].isActive,
        0);
    expect(find.text('updated'), findsOneWidget);
  });

  testWidgets('invalid flat discount shows amount alert and blocks status change',
      (tester) async {
    final json = _outerJson(
      product: _productJson(
        unitPrice: 100,
        clearanceDiscountType: 'flat',
        clearanceDiscountAmount: 150,
        variation: [
          {'type': 'size', 'price': 50, 'sku': 's', 'qty': 3}
        ],
      ),
    );
    final products = Products.fromJson(json);
    final harness = await _pump(tester, products);

    expect(find.byType(JustTheTooltip), findsOneWidget);
    expect(find.text('100.00EGP'), findsOneWidget);
    final boldPrice = tester.widget<Text>(find.text('100.00EGP'));
    expect(boldPrice.style?.decoration, isNull);
    expect(boldPrice.style?.fontSize, 16);

    await _openMenu(tester);
    await tester.tap(find.byType(FlutterSwitch));
    await tester.pump();

    expect(harness.service.statusCalls, isEmpty);
    expect(find.text('your_products_unit'), findsOneWidget);
  });

  testWidgets('digital product hides brand and stock rows', (tester) async {
    final json = _outerJson(
      product: _productJson(
        physical: false,
        discountType: 'percentage',
        discount: 20,
        clearanceDiscountAmount: 0,
      ),
    );
    final products = Products.fromJson(json);
    await _pump(tester, products);

    expect(find.text('category : '), findsOneWidget);
    expect(find.text('Painkillers'), findsOneWidget);
    expect(find.text('brand : '), findsNothing);
    expect(find.text('stock : '), findsNothing);
    expect(find.text(' | '), findsNothing);
    expect(find.text('80.00EGP'), findsOneWidget);
  });

  testWidgets('flat clearance config hides edit discount and shows delete only',
      (tester) async {
    final products = Products.fromJson(_outerJson());
    final harness = await _pump(tester, products);
    harness.service.configResponse = _ok({
      'id': 1,
      'is_active': 1,
      'discount_type': 'flat',
      'discount_amount': '10',
      'offer_active_time': 'always',
    });
    harness.service.productListData = {
      'total_size': 0,
      'limit': 10,
      'offset': 1,
      'products': [],
    };
    await harness.controller.getClearanceConfigData();
    expect(harness.controller.clearanceConfigModel?.discountType, 'flat');
    await tester.pump();

    await _openMenu(tester);
    expect(find.text('edit_discount'), findsNothing);
    expect(find.text('delete_product'), findsOneWidget);
    expect(find.byIcon(Icons.edit), findsNothing);
    expect(find.byIcon(Icons.delete), findsOneWidget);
  });

  testWidgets('percentage clearance config keeps edit discount menu item',
      (tester) async {
    final products = Products.fromJson(_outerJson());
    final harness = await _pump(tester, products);
    harness.service.configResponse = _ok({
      'id': 1,
      'is_active': 1,
      'discount_type': 'product_wise',
      'discount_amount': '10',
      'offer_active_time': 'always',
    });
    harness.service.productListData = {'products': []};
    await harness.controller.getClearanceConfigData();
    await tester.pump();

    await _openMenu(tester);
    expect(find.text('edit_discount'), findsOneWidget);
    expect(find.text('delete_product'), findsOneWidget);
  });

  testWidgets('delete and edit menu entries open their dialogs', (tester) async {
    final products = Products.fromJson(_outerJson());
    await _pump(tester, products);

    await _openMenu(tester);
    await tester.tap(find.text('delete_product'));
    await tester.pumpAndSettle();
    expect(find.byType(DeleteConfirmationDialogWidget), findsOneWidget);
    expect(find.text('are_you_sure_remove_this_item'), findsOneWidget);
    await tester.tap(find.text('no'));
    await tester.pumpAndSettle();
    expect(find.byType(DeleteConfirmationDialogWidget), findsNothing);

    await _openMenu(tester);
    await tester.tap(find.text('edit_discount'));
    await tester.pumpAndSettle();
    expect(find.byType(ClearanceProductUpdateWidget), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(ClearanceProductUpdateWidget), findsNothing);
  });

  testWidgets('disposes the tooltip controller when the item is unmounted',
      (tester) async {
    final json = _outerJson(
      product: _productJson(
        unitPrice: 100,
        clearanceDiscountType: 'flat',
        clearanceDiscountAmount: 150,
        variation: [
          {'type': 'size', 'price': 50, 'sku': 's', 'qty': 3}
        ],
      ),
    );
    await _pump(tester, Products.fromJson(json));
    final tooltip = tester.widget<JustTheTooltip>(find.byType(JustTheTooltip));
    final controller = tooltip.controller!;

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(() => controller.addListener(() {}), throwsFlutterError,
        reason: 'tooltip controller must be disposed with the widget');
  });
}
