import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_loader_widget.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/order_edit/controllers/order_edit_controller.dart';
import 'package:sixvalley_vendor_app/features/order_edit/domain/models/order_edit_cart_model.dart';
import 'package:sixvalley_vendor_app/features/order_edit/domain/services/order_edit_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order_edit/widgets/edit%20_product_bottomsheet.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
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

class _FakeSplash extends Fake
    with ChangeNotifier
    implements SplashController {
  final cfg.ConfigModel _config = cfg.ConfigModel(
    languageList: [cfg.Language(code: 'en')],
    currencyList: [cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0)],
    systemDefaultCurrency: 1,
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..currencySymbolPosition = 'right';

  @override
  cfg.ConfigModel get configModel => _config;

  @override
  cfg.CurrencyList get myCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);

  @override
  cfg.CurrencyList get usdCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
}

class _FakeTheme extends Fake
    with ChangeNotifier
    implements ThemeController {
  bool _darkTheme = false;

  @override
  bool get darkTheme => _darkTheme;

  void setDarkTheme(bool value) {
    _darkTheme = value;
    notifyListeners();
  }
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  _FakeLocalization({this.isLtr = true});

  @override
  final bool isLtr;

  @override
  Locale get locale => const Locale('en');
}

class _FakeCartController extends Fake
    with ChangeNotifier
    implements CartController {}

ApiResponse _successResponse(String amount) {
  return ApiResponse.withSuccess(Response(
    requestOptions: RequestOptions(path: '/order-edit/validation'),
    statusCode: 200,
    data: {'order_amount': amount},
  ));
}

class _OrderEditServiceFake extends Fake implements OrderEditServiceInterface {
  final List<Map<String, dynamic>> validationPayloads = [];
  Completer<ApiResponse>? pendingValidation;
  ApiResponse? validationResponse;

  @override
  Future<ApiResponse> editOrderValidation(
      {required Map<String, dynamic> data}) async {
    validationPayloads.add(Map<String, dynamic>.from(data));
    if (pendingValidation != null) return pendingValidation!.future;
    return validationResponse ?? _successResponse('0');
  }
}

class _EditHarness {
  _EditHarness({
    required this.controller,
    required this.service,
    required this.theme,
    required this.localization,
    required this.splash,
    required this.cart,
  });

  final OrderEditController controller;
  final _OrderEditServiceFake service;
  final _FakeTheme theme;
  final _FakeLocalization localization;
  final _FakeSplash splash;
  final _FakeCartController cart;
}

Product _product({
  int id = 1,
  String? name = 'Gloves',
  double unitPrice = 100,
  double discount = 0,
  String discountType = 'flat',
  int currentStock = 5,
  int minimumOrderQty = 1,
  String productType = 'physical',
  List<ProductColors>? colors,
  List<ChoiceOptions>? choiceOptions,
  List<Variation>? variation,
  List<Reviews>? reviews,
  bool reviewsNull = false,
  int? reviewsCount,
  ClearanceSale? clearanceSale,
  Map<String, dynamic>? digitalProductExtensions,
  List<ColorImagesFullUrl>? colorImagesFullUrl,
  List<ImageFullUrl>? imagesFullUrl,
  ImageFullUrl? thumbnailFullUrl,
}) {
  final List<Reviews>? effectiveReviews =
      reviewsNull ? null : (reviews ?? const <Reviews>[]);
  return Product(
    id: id,
    name: name,
    unitPrice: unitPrice,
    discount: discount,
    discountType: discountType,
    currentStock: currentStock,
    minimumOrderQty: minimumOrderQty,
    productType: productType,
    colors: colors ?? const <ProductColors>[],
    choiceOptions: choiceOptions ?? const <ChoiceOptions>[],
    variation: variation ?? const <Variation>[],
    reviews: effectiveReviews,
    reviewsCount: reviewsCount ?? (effectiveReviews?.length ?? 0),
    clearanceSale: clearanceSale,
    digitalProductExtensions: digitalProductExtensions,
    colorImagesFullUrl: colorImagesFullUrl,
    imagesFullUrl: imagesFullUrl,
    thumbnailFullUrl: thumbnailFullUrl ?? ImageFullUrl(path: ''),
  );
}

Future<_EditHarness> _pumpEdit(
  WidgetTester tester,
  Product product, {
  int? orderId,
  bool pushed = false,
  bool isLtr = true,
  _OrderEditServiceFake? service,
  void Function(OrderEditController controller)? setupController,
}) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final _OrderEditServiceFake editService =
      service ?? _OrderEditServiceFake();
  final OrderEditController controller =
      OrderEditController(orderEditServiceInterface: editService);
  final _FakeSplash splash = _FakeSplash();
  final _FakeTheme theme = _FakeTheme();
  final _FakeLocalization localization = _FakeLocalization(isLtr: isLtr);
  final _FakeCartController cart = _FakeCartController();
  setupController?.call(controller);
  addTearDown(controller.dispose);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  addTearDown(localization.dispose);
  addTearDown(cart.dispose);

  Widget buildSheet(BuildContext sheetContext) => EditProductCartBottomSheetWidget(
        product: product,
        orderId: orderId,
      );

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<OrderEditController>.value(value: controller),
      ChangeNotifierProvider<CartController>.value(value: cart),
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<LocalizationController>.value(
          value: localization),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: pushed
            ? const Text('root')
            : Builder(builder: (context) => buildSheet(context)),
      ),
    ),
  ));
  if (pushed) {
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        body: Builder(builder: (sheetContext) => buildSheet(sheetContext)),
      ),
    ));
  }
  await tester.pumpAndSettle();
  return _EditHarness(
    controller: controller,
    service: editService,
    theme: theme,
    localization: localization,
    splash: splash,
    cart: cart,
  );
}

CustomButtonWidget _button(WidgetTester tester) {
  return tester.widget<CustomButtonWidget>(find.byType(CustomButtonWidget));
}

void main() {
  testWidgets(
      'renders product info, rating, discounted prices and add_to_cart',
      (tester) async {
    final Product product = _product(
      id: 1,
      name: 'Gloves',
      unitPrice: 100,
      discount: 10,
      currentStock: 5,
      reviews: [Reviews(rating: 5), Reviews(rating: 3)],
    );
    final _EditHarness harness = await _pumpEdit(tester, product);

    expect(tester.takeException(), isNull);
    expect(harness.controller.quantity, 1);
    expect(harness.controller.variantIndex, 0);
    expect(harness.controller.variationIndex, [0]);
    expect(harness.controller.cartList, isEmpty);
    expect(find.text('Gloves'), findsOneWidget);
    expect(find.text('4.0'), findsOneWidget);
    expect(find.text('(2)'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
    final Text oldPrice = tester.widget<Text>(find.text('100.00EGP'));
    expect(oldPrice.style?.decoration, TextDecoration.lineThrough);
    expect(find.text('90.00EGP'), findsNWidgets(2));
    expect(find.text('-10.00EGP'), findsOneWidget);
    expect(find.text('quantity'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('total_price'), findsOneWidget);
    expect(find.byType(DiscountTagWidget), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
    expect(find.byType(ColorSelectionWidget), findsNothing);
    expect(find.byType(QuantityButton), findsNWidgets(2));
    final CustomButtonWidget button = _button(tester);
    expect(button.btnTxt, 'add_to_cart');
    expect(button.buttonHeight, 45);
    expect(button.onTap, isNotNull);
  });

  testWidgets('no discount hides discount tag and rating row', (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      reviews: [],
    );
    await _pumpEdit(tester, product);
    expect(tester.takeException(), isNull);
    expect(find.byType(DiscountTagWidget), findsNothing);
    expect(find.byIcon(Icons.star), findsNothing);
    expect(find.text('0.0'), findsNothing);
    expect(find.text('100.00EGP'), findsNWidgets(2));
  });

  testWidgets('clearance sale percent drives discounted total and tag',
      (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 0,
      discountType: 'flat',
      currentStock: 5,
      clearanceSale:
          ClearanceSale(discountAmount: 20, discountType: 'percent'),
      reviews: [],
    );
    await _pumpEdit(tester, product);
    expect(tester.takeException(), isNull);
    expect(find.byType(DiscountTagWidget), findsOneWidget);
    expect(find.text('-20.0 %'), findsOneWidget);
    expect(find.text('80.00EGP'), findsNWidgets(2));
    final Text oldPrice = tester.widget<Text>(find.text('100.00EGP'));
    expect(oldPrice.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('clearance sale percent applies to ending variation price range',
      (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 10,
      discountType: 'flat',
      currentStock: 5,
      variation: [
        Variation(type: 'A', price: 100, qty: 4),
        Variation(type: 'B', price: 200, qty: 4),
      ],
      clearanceSale:
          ClearanceSale(discountAmount: 20, discountType: 'percent'),
      reviews: [],
    );
    await _pumpEdit(tester, product);
    expect(tester.takeException(), isNull);
    final Text oldPrice =
        tester.widget<Text>(find.text('100.00EGP - 200.00EGP'));
    expect(oldPrice.style?.decoration, TextDecoration.lineThrough);
    expect(find.text('-20.0 %'), findsOneWidget);
    expect(find.text('80.00EGP - 160.00EGP'), findsOneWidget);
  });

  testWidgets('quantity buttons update total and respect stock bounds',
      (tester) async {
    final Product product = _product(
      unitPrice: 50,
      discount: 0,
      currentStock: 2,
      minimumOrderQty: 1,
      reviews: [],
    );
    final _EditHarness harness = await _pumpEdit(tester, product);
    expect(find.text('50.00EGP'), findsNWidgets(2));

    IconButton minusButton() => tester.widget<IconButton>(find.ancestor(
        of: find.byIcon(Icons.remove), matching: find.byType(IconButton)));
    expect(minusButton().onPressed, isNull);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(harness.controller.quantity, 2);
    expect(find.text('100.00EGP'), findsOneWidget);
    expect(minusButton().onPressed, isNotNull);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(harness.controller.quantity, 2);

    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(harness.controller.quantity, 1);
    expect(find.text('50.00EGP'), findsNWidgets(2));
    expect(minusButton().onPressed, isNull);
  });

  testWidgets('stock below minimum disables add-to-cart for physical product',
      (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 0,
      minimumOrderQty: 1,
      productType: 'physical',
      reviews: [],
    );
    final _EditHarness harness = await _pumpEdit(tester, product);
    expect(find.text('out_of_stock'), findsOneWidget);
    expect(_button(tester).btnTxt, 'out_of_stock');
    expect(_button(tester).onTap, isNull);

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    expect(harness.controller.cartList, isEmpty);
    expect(harness.service.validationPayloads, isEmpty);
    expect(find.byType(CustomLoaderWidget), findsNothing);
  });

  testWidgets('digital product can be incremented even with zero stock',
      (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 0,
      minimumOrderQty: 2,
      productType: 'digital',
      reviews: [],
    );
    final _EditHarness harness = await _pumpEdit(tester, product);
    expect(_button(tester).btnTxt, 'add_to_cart');
    expect(_button(tester).onTap, isNotNull);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(harness.controller.quantity, 2);
    expect(find.text('200.00EGP'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(harness.controller.quantity, 3);

    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(harness.controller.quantity, 2);
  });

  testWidgets(
      'tapping add-to-cart builds cart item, shows loader until validation returns, then pops loader',
      (tester) async {
    final Product product = _product(
      id: 7,
      unitPrice: 100,
      discount: 10,
      currentStock: 5,
      reviews: [],
    );
    final _EditHarness harness =
        await _pumpEdit(tester, product, orderId: 42, pushed: true);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(harness.controller.quantity, 2);
    harness.service.pendingValidation = Completer<ApiResponse>();

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();

    expect(harness.controller.cartList.length, 1);
    final OrderEditCartModel item = harness.controller.cartList.single;
    expect(item.id, 7);
    expect(item.price, 100);
    expect(item.discountAmount, 0);
    expect(item.quantity, 2);
    expect(item.taxAmount, 0);
    expect(item.variant, '');
    expect(identical(item.product, product), isTrue);
    expect(item.taxModel, isNull);
    expect(item.isOrderProduct, isFalse);
    expect(item.getColor, '');
    expect(item.choice, <String?, dynamic>{});

    expect(harness.service.validationPayloads.length, 1);
    final Map<String, dynamic> payload =
        harness.service.validationPayloads.single;
    expect(payload['order_id'], '42');
    final List<dynamic> products =
        jsonDecode(payload['products'] as String) as List<dynamic>;
    expect(products.length, 1);
    final Map<String, dynamic> encoded =
        products.single as Map<String, dynamic>;
    expect(encoded['id'], 7);
    expect(encoded['price'], 100);
    expect(encoded['discount_amount'], 0);
    expect(encoded['quantity'], 2);
    expect(encoded['variant'], '');
    expect(encoded['tax_model'], '');
    expect(encoded['is_order_product'], isFalse);
    expect(encoded['color'], '');
    expect(encoded['choice'], isA<List<dynamic>>());
    expect((encoded['product'] as Map<String, dynamic>)['id'], 7);

    expect(find.byType(CustomLoaderWidget), findsOneWidget);
    expect(find.text('root'), findsOneWidget);
    expect(harness.controller.isLoading, isTrue);
    expect(harness.controller.apiHitCount, 1);

    harness.service.pendingValidation!.complete(_successResponse('180.00'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(harness.controller.orderAmount, 180.0);
    expect(harness.controller.isLoading, isFalse);
    expect(harness.controller.apiHitCount, 0);
    expect(find.byType(CustomLoaderWidget), findsNothing);
    expect(find.byType(EditProductCartBottomSheetWidget), findsNothing);
    expect(find.text('root'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'color and choice selection rebuilds variant price and stock from matching variation',
      (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      colors: [
        ProductColors(name: 'Red', code: '#ff0000'),
        ProductColors(name: 'Bl ue', code: '#0000ff'),
      ],
      choiceOptions: [
        ChoiceOptions(name: 'size', title: 'size', options: ['S', 'M']),
      ],
      variation: [
        Variation(type: 'Red-S', price: 120, qty: 4),
        Variation(type: 'Red-M', price: 150, qty: 2),
        Variation(type: 'Blue-S', price: 200, qty: 6),
        Variation(type: 'Blue-M', price: 180, qty: 8),
      ],
      reviews: [],
    );
    final _EditHarness harness = await _pumpEdit(tester, product);

    expect(tester.takeException(), isNull);
    expect(harness.controller.variantIndex, 0);
    expect(harness.controller.variationIndex, [0, 0]);
    expect(find.text('color '), findsOneWidget);
    expect(find.text('Size '), findsOneWidget);
    expect(find.text('S'), findsOneWidget);
    expect(find.text('M'), findsOneWidget);
    expect(find.text('120.00EGP - 200.00EGP'), findsOneWidget);
    expect(find.text('120.00EGP'), findsOneWidget);
    expect(find.byType(ColorSelectionWidget), findsOneWidget);

    final Finder colorInkWells = find.descendant(
        of: find.byType(ColorSelectionWidget),
        matching: find.byType(InkWell));
    expect(colorInkWells, findsNWidgets(2));

    await tester.tap(colorInkWells.at(1));
    await tester.pump();
    expect(harness.controller.variantIndex, 1);
    expect(harness.controller.quantity, 1);
    expect(harness.controller.isUpdateQuantity, isTrue);
    expect(find.text('200.00EGP'), findsOneWidget);

    await tester.tap(find.text('M'));
    await tester.pump();
    expect(harness.controller.variationIndex, [1, 0]);
    expect(find.text('180.00EGP'), findsOneWidget);

    await tester.tap(find.text('S'));
    await tester.pump();
    expect(harness.controller.variationIndex, [0, 0]);
    expect(find.text('200.00EGP'), findsOneWidget);
  });

  testWidgets(
      'hyphenated option variation falls back to base price when unmatched',
      (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      choiceOptions: [
        ChoiceOptions(name: 'size', title: 'size', options: ['S']),
        ChoiceOptions(
            name: 'material', title: 'material', options: ['Cotton', 'Wool']),
      ],
      variation: [Variation(type: 'S-Cotton', price: 140, qty: 2)],
      reviews: [],
    );
    final _EditHarness harness = await _pumpEdit(tester, product);
    expect(find.text('140.00EGP'), findsNWidgets(2));
    expect(find.text('Material '), findsOneWidget);

    await tester.tap(find.text('Wool'));
    await tester.pump();
    expect(harness.controller.variationIndex, [0, 1, 0]);
    expect(find.text('100.00EGP'), findsOneWidget);
    expect(find.text('140.00EGP'), findsOneWidget);
  });

  testWidgets(
      'matching cart variation prefills quantity and shows update_cart',
      (tester) async {
    final Product product = _product(
      id: 1,
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      colors: [ProductColors(name: 'Red', code: '#ff0000')],
      choiceOptions: [
        ChoiceOptions(name: 'size', title: 'size', options: ['S', 'M']),
      ],
      variation: [
        Variation(type: 'Red-S', price: 120, qty: 4),
        Variation(type: 'Red-M', price: 150, qty: 2),
      ],
      reviews: [],
    );
    final _EditHarness harness = await _pumpEdit(
      tester,
      product,
      setupController: (controller) {
        controller.addToCart(
          null,
          orderEditCartModel: OrderEditCartModel(
            1, 120, 0, 3, 0, 'Red-S', product, null, true, '#ff0000',
            {'size': 'S'},
          ),
        );
      },
    );

    // The existing setQuantity call updates the cart entry, not the sheet quantity.
    expect(harness.controller.quantity, 1);
    expect(harness.controller.isUpdateQuantity, isFalse);
    expect(_button(tester).btnTxt, 'update_cart');
    expect(find.text('120.00EGP'), findsOneWidget);
    expect(
        tester
            .state<EditProductCartBottomSheetWidgetState>(
                find.byType(EditProductCartBottomSheetWidget))
            .isNotSetQty,
        isFalse);
    expect(harness.controller.cartList.single.quantity, 3);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(harness.controller.quantity, 2);
    expect(harness.controller.isUpdateQuantity, isFalse);
    expect(find.text('240.00EGP'), findsOneWidget);
    expect(harness.controller.cartList.single.quantity, 3);
  });

  testWidgets('cart item with a different variation does not match',
      (tester) async {
    final Product product = _product(
      id: 1,
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      colors: [ProductColors(name: 'Red', code: '#ff0000')],
      choiceOptions: [
        ChoiceOptions(name: 'size', title: 'size', options: ['S', 'M']),
      ],
      variation: [
        Variation(type: 'Red-S', price: 120, qty: 4),
        Variation(type: 'Red-M', price: 150, qty: 2),
      ],
      reviews: [],
    );
    final _EditHarness harness = await _pumpEdit(
      tester,
      product,
      setupController: (controller) {
        controller.addToCart(
          null,
          orderEditCartModel: OrderEditCartModel(
            1, 150, 0, 4, 0, 'Red-M', product, null, true, '#ff0000',
            {'size': 'M'},
          ),
        );
      },
    );

    expect(harness.controller.quantity, 1);
    expect(harness.controller.isUpdateQuantity, isTrue);
    expect(_button(tester).btnTxt, 'add_to_cart');
    expect(find.text('120.00EGP'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(harness.controller.quantity, 2);
    expect(find.text('240.00EGP'), findsOneWidget);
  });

  testWidgets('colorless product matches cart item with null variant',
      (tester) async {
    final Product product = _product(
      id: 1,
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      reviews: [],
    );
    final _EditHarness harness = await _pumpEdit(
      tester,
      product,
      setupController: (controller) {
        controller.addToCart(
          null,
          orderEditCartModel: OrderEditCartModel(
            1, 100, 0, 2, 0, null, product, null, true, '', {},
          ),
        );
      },
    );
    expect(harness.controller.quantity, 1);
    expect(harness.controller.isUpdateQuantity, isFalse);
    expect(_button(tester).btnTxt, 'update_cart');
    expect(find.text('100.00EGP'), findsNWidgets(2));
    expect(harness.controller.cartList.single.quantity, 2);
  });

  testWidgets(
      'adding configured variation sends selected color, choice and order id 0',
      (tester) async {
    final Product product = _product(
      id: 9,
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      colors: [
        ProductColors(name: 'Red', code: '#ff0000'),
        ProductColors(name: 'Blue', code: '#0000ff'),
      ],
      choiceOptions: [
        ChoiceOptions(name: 'size', title: 'size', options: ['S', 'M']),
      ],
      variation: [
        Variation(type: 'Red-S', price: 120, qty: 4),
        Variation(type: 'Red-M', price: 150, qty: 2),
        Variation(type: 'Blue-S', price: 200, qty: 6),
        Variation(type: 'Blue-M', price: 180, qty: 8),
      ],
      reviews: [],
    );
    final _EditHarness harness = await _pumpEdit(tester, product, pushed: true);
    harness.service.validationResponse = _successResponse('360.00');

    await tester.tap(find.descendant(
        of: find.byType(ColorSelectionWidget),
        matching: find.byType(InkWell)).at(1));
    await tester.pump();
    await tester.tap(find.text('M'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(harness.controller.quantity, 2);

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pumpAndSettle();

    expect(harness.controller.cartList.length, 1);
    final OrderEditCartModel item = harness.controller.cartList.single;
    expect(item.id, 9);
    expect(item.price, 180);
    expect(item.quantity, 2);
    expect(item.variant, 'Blue-M');
    expect(item.getColor, '#0000ff');
    expect(item.choice, {'size': 'M'});
    expect(item.isOrderProduct, isFalse);

    final Map<String, dynamic> payload =
        harness.service.validationPayloads.single;
    expect(payload['order_id'], '0');
    final List<dynamic> products =
        jsonDecode(payload['products'] as String) as List<dynamic>;
    final Map<String, dynamic> encoded =
        products.single as Map<String, dynamic>;
    expect(encoded['variant'], 'Blue-M');
    expect(encoded['color'], '#0000ff');
    expect(encoded['choice'], [
      {'key': 'size', 'value': 'M'}
    ]);
    expect(harness.controller.orderAmount, 360.0);
    expect(find.byType(CustomLoaderWidget), findsNothing);
    expect(find.byType(EditProductCartBottomSheetWidget), findsNothing);
    expect(find.text('root'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('negative reviews count still shows computed rating', (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      reviews: [Reviews(rating: 4), Reviews(rating: 5)],
      reviewsCount: -1,
    );
    await _pumpEdit(tester, product);
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('(-1)'), findsOneWidget);
  });

  testWidgets('dark theme changes star color reactively', (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      reviews: [Reviews(rating: 5)],
    );
    final _EditHarness harness = await _pumpEdit(tester, product);
    expect(tester.widget<Icon>(find.byIcon(Icons.star)).color, Colors.orange);
    harness.theme.setDarkTheme(true);
    await tester.pump();
    expect(tester.widget<Icon>(find.byIcon(Icons.star)).color, Colors.white);
  });

  testWidgets('discount tag positions right for RTL and left for LTR',
      (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 10,
      currentStock: 5,
      reviews: [],
    );
    await _pumpEdit(tester, product, isLtr: false);
    expect(find.byType(DiscountTagWidget), findsOneWidget);
    Positioned positioned = tester.widget<Positioned>(find.byType(Positioned));
    expect(positioned.top, 0);
    expect(positioned.left, isNull);
    expect(positioned.right, 0);
    expect(find.text('-10.00EGP'), findsOneWidget);

    await _pumpEdit(tester, product, isLtr: true);
    positioned = tester.widget<Positioned>(find.byType(Positioned));
    expect(positioned.top, 0);
    expect(positioned.left, 0);
    expect(positioned.right, isNull);
    expect(find.text('-10.00EGP'), findsOneWidget);
  });

  testWidgets('digital extensions alone show the variation container',
      (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      reviews: [],
      digitalProductExtensions: {
        'pdf': <String>['a']
      },
    );
    await _pumpEdit(tester, product);
    expect(find.byType(ListView), findsOneWidget);
    expect(find.byType(ColorSelectionWidget), findsNothing);

    final Product emptyExtensions = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      reviews: [],
      digitalProductExtensions: <String, dynamic>{},
    );
    await _pumpEdit(tester, emptyExtensions);
    expect(find.byType(ListView), findsNothing);
  });

  testWidgets(
      'selected color image is used for the displayed product image',
      (tester) async {
    final Product product = _product(
      id: 3,
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      colors: [
        ProductColors(name: 'Red', code: '#ff0000'),
        ProductColors(name: 'Blue', code: '#0000ff'),
      ],
      choiceOptions: [
        ChoiceOptions(name: 'size', title: 'size', options: ['S']),
      ],
      variation: [
        Variation(type: 'Red-S', price: 100, qty: 5),
        Variation(type: 'Blue-S', price: 100, qty: 5),
      ],
      imagesFullUrl: [ImageFullUrl(path: 'gallery.png')],
      colorImagesFullUrl: [
        ColorImagesFullUrl(
            color: 'ff0000', imageName: ImageFullUrl(path: 'red.png')),
        ColorImagesFullUrl(
            color: '0000ff', imageName: ImageFullUrl(path: 'blue.png')),
      ],
      thumbnailFullUrl: ImageFullUrl(path: 'thumb.png'),
      reviews: [],
    );
    await _pumpEdit(tester, product);
    expect(tester.widget<CustomImageWidget>(find.byType(CustomImageWidget))
        .image, 'red.png');
    await tester.tap(find.descendant(
        of: find.byType(ColorSelectionWidget),
        matching: find.byType(InkWell)).at(1));
    await tester.pump();
    expect(tester.widget<CustomImageWidget>(find.byType(CustomImageWidget))
        .image, 'blue.png');

    final Product thumbnailOnly = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      thumbnailFullUrl: ImageFullUrl(path: 'thumb.png'),
      reviews: [],
    );
    await _pumpEdit(tester, thumbnailOnly);
    expect(tester.widget<CustomImageWidget>(find.byType(CustomImageWidget))
        .image, 'thumb.png');
  });

  testWidgets('getIsExistInCart handles null cart, other products and variants',
      (tester) async {
    final Product product = _product(id: 1, reviews: []);
    await _pumpEdit(tester, product);
    final EditProductCartBottomSheetWidgetState state =
        tester.state<EditProductCartBottomSheetWidgetState>(
            find.byType(EditProductCartBottomSheetWidget));
    final Product otherProduct = _product(id: 2, reviews: []);
    final List<OrderEditCartModel> items = [
      OrderEditCartModel(2, 10, 0, 1, 0, '', otherProduct, null, true, '', {}),
      OrderEditCartModel(1, 10, 0, 1, 0, null, product, null, true, '', {}),
      OrderEditCartModel(1, 10, 0, 1, 0, 'v2', product, null, true, '', {}),
    ];

    expect(state.getIsExistInCart(null, product, ''), -1);
    expect(state.getVariantKey(items[1]), '');
    expect(state.getVariantKey(items[2]), 'v2');
    expect(state.getIsExistInCart(items, product, ''), 1);
    expect(state.getIsExistInCart(items, product, 'v2'), 2);
    expect(state.getIsExistInCart(items, product, 'v3'), -1);
    expect(state.getIsExistInCart(items, otherProduct, ''), 0);
  });

  testWidgets('null reviews list renders as unrated product instead of throwing',
      (tester) async {
    final Product product = _product(
      unitPrice: 100,
      discount: 0,
      currentStock: 5,
      minimumOrderQty: 1,
      productType: 'physical',
      reviewsNull: true,
      reviewsCount: 0,
    );
    final _EditHarness harness = await _pumpEdit(tester, product);
    expect(tester.takeException(), isNull);
    expect(find.text('Gloves'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNothing);
    expect(find.text('100.00EGP'), findsNWidgets(2));
    expect(_button(tester).btnTxt, 'add_to_cart');
    expect(_button(tester).onTap, isNotNull);
    expect(harness.controller.quantity, 1);
  });
}
