import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/cart_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/invoice_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/temporary_cart_for_customer_model.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';
import 'package:sixvalley_vendor_app/features/pos/widgets/category_filter_botto_sheet_widget.dart';
import 'package:sixvalley_vendor_app/features/pos/widgets/hold_order_product_list_popup.dart';
import 'package:sixvalley_vendor_app/features/pos/widgets/invoice_dialog_widget.dart';
import 'package:sixvalley_vendor_app/features/pos/widgets/item_card_widget.dart';
import 'package:sixvalley_vendor_app/features/pos/widgets/product_variation_selection_dialog_widget.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/category_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/helper/date_converter.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

class _FakeSplashService implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplashController extends SplashController {
  _FakeSplashController() : super(serviceInterface: _FakeSplashService());

  @override
  ConfigModel get configModel =>
      ConfigModel(currencyModel: 'single_currency', decimalPointSettings: 2)
        ..currencySymbolPosition = 'left';

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);

  @override
  CurrencyList get usdCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

class _FakeCategoryService implements CategoryServiceInterface {
  List<Map<String, dynamic>> payload = const [];

  @override
  Future<ApiResponse> getCategoryList(String language) async {
    return ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/categories'),
      statusCode: 200,
      data: payload,
    ));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingCategoryController extends CategoryController {
  final _FakeCategoryService service;
  int getCategoryListCalls = 0;

  _RecordingCategoryController(this.service)
      : super(categoryServiceInterface: service);

  @override
  Future<void> getCategoryList(
      BuildContext context, Product? product, String language) async {
    getCategoryListCalls++;
    await super.getCategoryList(context, product, language);
  }
}

class _FakeProductService implements ProductServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingProductController extends ProductController {
  final List<({int offset, List<String> ids})> posProductRequests = [];

  _RecordingProductController()
      : super(productServiceInterface: _FakeProductService());

  @override
  Future<void> getPosProductList(
      int offset, BuildContext context, List<String> id,
      {bool reload = true}) async {
    posProductRequests.add((offset: offset, ids: List<String>.from(id)));
  }
}

class _FakeCartService implements CartServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingCartController extends CartController {
  TemporaryCartListModel? testCartModel;
  final List<({CartModel cart, bool updateToCart})> addedItems = [];
  final List<({bool isIncrement, int? index, bool showToaster})> quantityCalls =
      [];
  final List<int> removedIndices = [];
  int getTaxAmountCalls = 0;

  _RecordingCartController({this.testCartModel})
      : super(cartServiceInterface: _FakeCartService());

  @override
  TemporaryCartListModel? get currentCartModel => testCartModel;

  @override
  void addToCart(BuildContext context, CartModel cartModel,
      {bool decreaseQuantity = false, bool updateToCart = false}) {
    addedItems.add((cart: cartModel, updateToCart: updateToCart));
    notifyListeners();
  }

  @override
  void setQuantity(BuildContext context, bool isIncrement, int? index,
      {bool showToaster = false}) {
    quantityCalls.add((
      isIncrement: isIncrement,
      index: index,
      showToaster: showToaster,
    ));
    if (index != null &&
        testCartModel?.cart != null &&
        index < testCartModel!.cart!.length) {
      final item = testCartModel!.cart![index];
      item.quantity = (item.quantity ?? 1) + (isIncrement ? 1 : -1);
    }
    notifyListeners();
  }

  @override
  void removeFromCart(int index) {
    removedIndices.add(index);
    notifyListeners();
  }

  @override
  Future<void> getTaxAmount() async {
    getTaxAmountCalls++;
  }
}

class _LoadedLocaleDelegate extends LocalizationsDelegate<AppLocalization> {
  final AppLocalization localization;
  const _LoadedLocaleDelegate(this.localization);

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(localization);

  @override
  bool shouldReload(_LoadedLocaleDelegate old) => false;
}

class _TestHarness {
  final AppLocalization localization;
  final _FakeSplashController splash;
  final ThemeController theme;
  final LocalizationController localizationController;
  final _FakeCategoryService categoryService;
  final _RecordingCategoryController categoryController;
  final _RecordingProductController productController;
  final _RecordingCartController cartController;

  _TestHarness._({
    required this.localization,
    required this.splash,
    required this.theme,
    required this.localizationController,
    required this.categoryService,
    required this.categoryController,
    required this.productController,
    required this.cartController,
  });

  static Future<_TestHarness> create(WidgetTester tester,
      {TemporaryCartListModel? cartModel}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final localization = AppLocalization(const Locale('en'));
    await tester.runAsync(() async {
      await localization.load();
    });
    final categoryService = _FakeCategoryService();
    final harness = _TestHarness._(
      localization: localization,
      splash: _FakeSplashController(),
      theme: ThemeController(sharedPreferences: null),
      localizationController: LocalizationController(sharedPreferences: prefs),
      categoryService: categoryService,
      categoryController: _RecordingCategoryController(categoryService),
      productController: _RecordingProductController(),
      cartController: _RecordingCartController(testCartModel: cartModel),
    );
    addTearDown(harness.dispose);
    return harness;
  }

  Widget wrap(Widget child) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
        ChangeNotifierProvider<LocalizationController>.value(
            value: localizationController),
        ChangeNotifierProvider<CategoryController>.value(
            value: categoryController),
        ChangeNotifierProvider<ProductController>.value(
            value: productController),
        ChangeNotifierProvider<CartController>.value(value: cartController),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: [
          _LoadedLocaleDelegate(localization),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(body: child),
      ),
    );
  }

  void dispose() {
    splash.dispose();
    theme.dispose();
    localizationController.dispose();
    categoryController.dispose();
    productController.dispose();
    cartController.dispose();
  }
}

Product _buildPhysicalProduct({
  int id = 10,
  String name = 'Surgical Gloves',
  double unitPrice = 100.0,
  double discount = 10.0,
  String discountType = 'percent',
  int currentStock = 20,
  int minimumOrderQty = 1,
  List<ProductColors>? colors,
  List<ChoiceOptions>? choiceOptions,
  List<Variation>? variation,
  List<Reviews>? reviews,
  int reviewsCount = 2,
  ClearanceSale? clearanceSale,
  String unit = 'box',
}) {
  return Product(
    id: id,
    name: name,
    productType: 'physical',
    unit: unit,
    unitPrice: unitPrice,
    discount: discount,
    discountType: discountType,
    tax: 5.0,
    taxModel: 'exclude',
    currentStock: currentStock,
    minimumOrderQty: minimumOrderQty,
    thumbnailFullUrl: ImageFullUrl(path: ''),
    imagesFullUrl: const [],
    colors: colors ??
        [
          ProductColors(name: 'Red', code: '#FF0000'),
          ProductColors(name: 'Blue', code: '#0000FF'),
        ],
    choiceOptions: choiceOptions ??
        [
          ChoiceOptions(name: 'choice_1', title: 'size', options: [' S', ' M']),
        ],
    variation: variation ??
        [
          Variation(type: 'Red-S', price: 120.0, sku: 'SKU-RS', qty: 8),
          Variation(type: 'Red-M', price: 140.0, sku: 'SKU-RM', qty: 5),
          Variation(type: 'Blue-S', price: 160.0, sku: 'SKU-BS', qty: 0),
          Variation(type: 'Blue-M', price: 180.0, sku: 'SKU-BM', qty: 3),
        ],
    reviews: reviews ?? [Reviews(rating: 4), Reviews(rating: 5)],
    reviewsCount: reviewsCount,
    clearanceSale: clearanceSale,
  );
}

Product _buildDigitalProduct() {
  return Product(
    id: 22,
    name: 'Clinical Guide PDF',
    productType: 'digital',
    unit: 'pcs',
    unitPrice: 50.0,
    discount: 0.0,
    discountType: 'flat',
    tax: 0.0,
    taxModel: 'exclude',
    currentStock: 0,
    minimumOrderQty: 1,
    thumbnailFullUrl: ImageFullUrl(path: ''),
    imagesFullUrl: const [],
    colors: const [],
    choiceOptions: const [],
    variation: const [],
    reviews: const [],
    reviewsCount: 0,
    digitalProductExtensions: {
      'document': ['pdf', 'epub'],
    },
    digitalVariation: [
      DigitalVariation(variantKey: 'document-pdf', price: 65.0),
      DigitalVariation(variantKey: 'document-epub', price: 80.0),
    ],
  );
}

void main() {
  group('CategoryFilterBottomSheetWidget', () {
    testWidgets('shows loader when categories are empty', (tester) async {
      final harness = await _TestHarness.create(tester);
      await tester
          .pumpWidget(harness.wrap(const CategoryFilterBottomSheetWidget()));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('selects categories, searches with selected IDs, and resets',
        (tester) async {
      final harness = await _TestHarness.create(tester);
      harness.categoryService.payload = [
        {'id': 11, 'name': 'Dental'},
        {'id': 22, 'name': 'Diagnostics'},
      ];

      await tester.pumpWidget(harness.wrap(Builder(
        builder: (context) => ElevatedButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              builder: (_) => const CategoryFilterBottomSheetWidget(),
            );
          },
          child: const Text('Open'),
        ),
      )));

      final context = tester.element(find.text('Open'));
      await harness.categoryController.getCategoryList(context, null, 'en');

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Dental'), findsOneWidget);
      expect(find.text('Diagnostics'), findsOneWidget);
      expect(
        find.text(harness.localization.translate('category_wise_filter')!),
        findsOneWidget,
      );
      expect(
        find.text(harness.localization.translate('reset')!),
        findsOneWidget,
      );

      // Select second category ("Diagnostics", id 22)
      final checkboxes = find.byType(Checkbox);
      expect(checkboxes, findsNWidgets(2));
      await tester.tap(checkboxes.at(1));
      await tester.pump();
      expect(harness.categoryController.selectedCategory, [false, true]);

      // Tap search -> pops sheet and requests POS products with ['22']
      await tester
          .tap(find.text(harness.localization.translate('search')!));
      await tester.pumpAndSettle();

      expect(find.byType(CategoryFilterBottomSheetWidget), findsNothing);
      expect(harness.productController.posProductRequests.length, 1);
      expect(harness.productController.posProductRequests.single.offset, 1);
      expect(harness.productController.posProductRequests.single.ids, ['22']);

      // Re-open and test Reset button
      final callsBeforeReset = harness.categoryController.getCategoryListCalls;
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(harness.localization.translate('reset')!));
      await tester.pumpAndSettle();

      expect(harness.productController.isFilterApplied, isFalse);
      expect(harness.productController.posProductRequests.length, 2);
      expect(harness.productController.posProductRequests.last.ids, isEmpty);
      expect(harness.categoryController.getCategoryListCalls,
          callsBeforeReset + 1);

      // Re-open with isFilterApplied == false -> Reset hidden
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        find.text(harness.localization.translate('reset')!),
        findsNothing,
      );
    });
  });

  group('HoldOrderProductListPopup', () {
    testWidgets('renders header, items, resolved variant keys, and prices',
        (tester) async {
      final harness = await _TestHarness.create(tester);
      final physicalProduct = _buildPhysicalProduct(
        name: 'Stethoscope',
        unit: 'pcs',
        unitPrice: 100.0,
        discount: 10.0,
        discountType: 'flat',
      );
      final digitalProduct = _buildDigitalProduct();

      final items = [
        CartModel(
          100.0,
          10.0,
          2,
          5.0,
          'Red-S',
          Variation(type: 'Red-S', price: 120.0, qty: 4),
          'fallback-key',
          null,
          physicalProduct,
          'exclude',
        ),
        CartModel(
          50.0,
          0.0,
          3,
          0.0,
          '',
          null,
          'document-pdf',
          65.0,
          digitalProduct,
          'exclude',
        ),
      ];

      await tester.pumpWidget(
        harness.wrap(HoldOrderProductListPopup(cart: items)),
      );
      await tester.pump();

      expect(
        find.text(harness.localization.translate('product_list')!),
        findsOneWidget,
      );
      expect(find.text('Stethoscope'), findsOneWidget);
      expect(find.text('1 pcs'), findsNWidgets(2));
      expect(find.text('Red-S'), findsOneWidget);
      expect(find.text('x2'), findsOneWidget);
      // (120 * 2) - (10 * 2) = 220.00
      expect(find.text('\$220.00'), findsOneWidget);

      expect(find.text('Clinical Guide PDF'), findsOneWidget);
      expect(find.text('document-pdf'), findsOneWidget);
      expect(find.text('x3'), findsOneWidget);
      // 65 * 3 = 195.00
      expect(find.text('\$195.00'), findsOneWidget);

      expect(find.byType(Divider), findsOneWidget);
    });
  });

  group('InvoiceDialogWidget', () {
    testWidgets('renders shop header, line items, fallback name, and totals',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final harness = await _TestHarness.create(tester);
      final screenshotController = ScreenshotController();
      const createdAt = '2026-12-10T13:30:00.000';
      final invoice = InvoiceModel(
        orderAmount: 195.5,
        paidAmount: 200.0,
        createdAt: createdAt,
        details: [
          Details(
            id: 1,
            productDetails: ProductDetails(name: 'Thermometer'),
            qty: 2,
            price: 90.0,
          ),
          Details(
            id: 2,
            productDetails: null,
            qty: 1,
            price: 30.0,
          ),
        ],
      );
      final shop = ShopModel(name: 'Sigma Medical', contact: '01001234567');

      await tester.pumpWidget(harness.wrap(InvoiceDialogWidget(
        shopModel: shop,
        orderId: 1042,
        invoice: invoice,
        discountProduct: 12.5,
        couponDiscountProduct: 5.0,
        extraDiscountAmount: 2.0,
        tax: 5.0,
        total: 195.5,
        subTotal: 210.0,
        screenshotController: screenshotController,
      )));
      await tester.pump();

      expect(find.byType(Screenshot), findsOneWidget);
      expect(find.text('Sigma Medical'), findsOneWidget);
      expect(find.text('01001234567'), findsOneWidget);
      expect(
        find.text(
            '${harness.localization.translate('invoice')!.toUpperCase()}#1042'),
        findsOneWidget,
      );
      expect(
        find.text(DateConverter.dateTimeStringToMonthAndTime(createdAt)),
        findsOneWidget,
      );
      expect(find.text('Cash'), findsOneWidget);
      expect(find.text('Thermometer'), findsOneWidget);
      expect(
        find.text(harness.localization.translate('no_data_found')!),
        findsOneWidget,
      );
      expect(find.text('210.00'), findsOneWidget);
      expect(find.text('12.5'), findsOneWidget);
      expect(find.text('5.0'), findsNWidgets(2)); // coupon discount + tax
      expect(find.text('2.0'), findsOneWidget);
      expect(find.text('195.5'), findsOneWidget);
      expect(
        find.text(harness.localization.translate('thank_you')!),
        findsOneWidget,
      );
    });
  });

  group('ItemCartWidget', () {
    testWidgets(
        'resolves variation, digital, and base prices and handles +/- and close',
        (tester) async {
      final product = _buildPhysicalProduct(name: 'Bandage Pack');
      final cartItem = CartModel(
        50.0,
        0.0,
        2,
        0.0,
        'Red-S',
        Variation(type: 'Red-S', price: 75.0, qty: 10),
        null,
        null,
        product,
        'exclude',
      );
      final harness = await _TestHarness.create(
        tester,
        cartModel: TemporaryCartListModel(cart: [cartItem]),
      );

      int onChangedCount = 0;
      await tester.pumpWidget(harness.wrap(ItemCartWidget(
        cartModel: cartItem,
        index: 0,
        onChanged: () => onChangedCount++,
      )));
      await tester.pump();

      expect(find.text('Bandage Pack'), findsOneWidget);
      expect(find.text('\$75.00'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Increment quantity
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      expect(harness.cartController.quantityCalls.length, 1);
      expect(harness.cartController.quantityCalls.last.isIncrement, isTrue);
      expect(harness.cartController.quantityCalls.last.index, 0);
      expect(harness.cartController.quantityCalls.last.showToaster, isTrue);
      expect(onChangedCount, 1);
      expect(find.text('3'), findsOneWidget);

      // Debounced getTaxAmount fires after 500ms
      expect(harness.cartController.getTaxAmountCalls, 0);
      await tester.pump(const Duration(milliseconds: 550));
      expect(harness.cartController.getTaxAmountCalls, 1);

      // Decrement quantity
      await tester.tap(find.byIcon(Icons.remove));
      await tester.pump();
      expect(harness.cartController.quantityCalls.length, 2);
      expect(harness.cartController.quantityCalls.last.isIncrement, isFalse);
      expect(onChangedCount, 2);
      expect(find.text('2'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 550));
      expect(harness.cartController.getTaxAmountCalls, 2);

      // Close icon removes item and calls getTaxAmount immediately
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(harness.cartController.removedIndices, [0]);
      expect(onChangedCount, 3);
      expect(harness.cartController.getTaxAmountCalls, 3);
    });

    testWidgets('uses digitalVariationPrice and base price fallback, and supports swipe dismiss',
        (tester) async {
      final product = _buildDigitalProduct();
      final digitalCartItem = CartModel(
        50.0,
        0.0,
        1,
        0.0,
        null,
        null,
        'document-pdf',
        65.0,
        product,
        'exclude',
      );
      final baseCartItem = CartModel(
        42.0,
        0.0,
        1,
        0.0,
        null,
        null,
        null,
        null,
        product,
        'exclude',
      );
      final harness = await _TestHarness.create(
        tester,
        cartModel: TemporaryCartListModel(cart: [digitalCartItem, baseCartItem]),
      );

      int onChangedCount = 0;
      await tester.pumpWidget(harness.wrap(Column(
        children: [
          ItemCartWidget(
            cartModel: digitalCartItem,
            index: 0,
            onChanged: () => onChangedCount++,
          ),
          ItemCartWidget(
            cartModel: baseCartItem,
            index: 1,
            onChanged: () => onChangedCount++,
          ),
        ],
      )));
      await tester.pump();

      expect(find.text('\$65.00'), findsOneWidget);
      expect(find.text('\$42.00'), findsOneWidget);

      await tester.drag(find.byType(Dismissible).first, const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(harness.cartController.removedIndices, [0]);
      expect(onChangedCount, 1);
      expect(harness.cartController.getTaxAmountCalls, 1);
    });
  });

  group('CartBottomSheetWidget', () {
    testWidgets(
        'renders physical product variations, updates selection & total, and adds to cart',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(450, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final product = _buildPhysicalProduct();
      final harness = await _TestHarness.create(
        tester,
        cartModel: TemporaryCartListModel(cart: []),
      );

      await tester.pumpWidget(harness.wrap(Builder(
        builder: (context) => ElevatedButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => CartBottomSheetWidget(product: product),
            );
          },
          child: const Text('Show Sheet'),
        ),
      )));

      await tester.tap(find.text('Show Sheet'));
      await tester.pumpAndSettle();

      // Default selection: Red-S => price 120, 10% discount => 108.00, qty 1
      expect(find.text('Surgical Gloves'), findsOneWidget);
      expect(find.text('4.5'), findsOneWidget);
      expect(find.text('(2)'), findsOneWidget);
      expect(find.text('\$120.00'), findsOneWidget);
      expect(find.text('\$108.00'), findsNWidgets(2)); // unit + total
      expect(find.text('-10.0 %'), findsOneWidget);

      // Select size M => Red-M => price 140, 10% discount => 126.00
      await tester.tap(find.text('M'));
      await tester.pump();
      expect(find.text('\$140.00'), findsOneWidget);
      expect(find.text('\$126.00'), findsNWidgets(2));

      // Increment quantity to 2 => total 252.00
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      expect(find.text('2'), findsOneWidget);
      expect(find.text('\$252.00'), findsOneWidget);

      // Add to cart -> creates CartModel and pops sheet
      await tester
          .tap(find.text(harness.localization.translate('add_to_cart')!));
      await tester.pumpAndSettle();

      expect(find.byType(CartBottomSheetWidget), findsNothing);
      expect(harness.cartController.addedItems.length, 1);
      final recorded = harness.cartController.addedItems.single;
      expect(recorded.updateToCart, isFalse);
      expect(recorded.cart.quantity, 2);
      expect(recorded.cart.variant, 'Red-M');
      expect(recorded.cart.variation?.price, 140.0);
      expect(recorded.cart.varientKey, isNull);
    });

    testWidgets('syncs existing cart item quantity and shows update_cart',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(450, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final product = _buildPhysicalProduct();
      final existingItem = CartModel(
        100.0,
        10.0,
        3,
        5.0,
        'Red-S',
        Variation(type: 'Red-S', price: 120.0, qty: 8),
        null,
        null,
        product,
        'exclude',
      );
      final harness = await _TestHarness.create(
        tester,
        cartModel: TemporaryCartListModel(cart: [existingItem]),
      );

      await tester.pumpWidget(harness.wrap(Builder(
        builder: (context) => ElevatedButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => CartBottomSheetWidget(product: product),
            );
          },
          child: const Text('Show Sheet'),
        ),
      )));

      await tester.tap(find.text('Show Sheet'));
      await tester.pumpAndSettle();

      // Existing quantity 3 synced from cart => 108 * 3 = 324.00
      expect(find.text('3'), findsOneWidget);
      expect(find.text('\$324.00'), findsOneWidget);
      expect(
        find.text(harness.localization.translate('update_cart')!),
        findsOneWidget,
      );

      await tester
          .tap(find.text(harness.localization.translate('update_cart')!));
      await tester.pumpAndSettle();

      expect(harness.cartController.addedItems.length, 1);
      expect(harness.cartController.addedItems.single.updateToCart, isTrue);
      expect(harness.cartController.addedItems.single.cart.quantity, 3);
    });

    testWidgets('shows out_of_stock and disables action when stock < minQty',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(450, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final product = _buildPhysicalProduct(
        colors: [ProductColors(name: 'Blue', code: '#0000FF')],
        choiceOptions: [
          ChoiceOptions(name: 'choice_1', title: 'size', options: ['S']),
        ],
        variation: [
          Variation(type: 'Blue-S', price: 160.0, sku: 'SKU-BS', qty: 0),
        ],
        clearanceSale: ClearanceSale(
          isActive: 1,
          discountAmount: 20.0,
          discountType: 'flat',
        ),
      );
      final harness = await _TestHarness.create(
        tester,
        cartModel: TemporaryCartListModel(cart: []),
      );

      await tester
          .pumpWidget(harness.wrap(CartBottomSheetWidget(product: product)));
      await tester.pump();

      // Clearance sale discount 20 flat off 160 => 140.00
      expect(find.text('\$160.00'), findsOneWidget);
      expect(find.text('\$140.00'), findsNWidgets(2));
      expect(
        find.text(harness.localization.translate('out_of_stock')!),
        findsOneWidget,
      );

      await tester
          .tap(find.text(harness.localization.translate('out_of_stock')!));
      await tester.pump();
      expect(harness.cartController.addedItems, isEmpty);
    });

    testWidgets('handles digital variations, zero-stock increment, and cart add',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(450, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final product = _buildDigitalProduct();
      final harness = await _TestHarness.create(
        tester,
        cartModel: TemporaryCartListModel(cart: []),
      );

      await tester.pumpWidget(harness.wrap(Builder(
        builder: (context) => ElevatedButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => CartBottomSheetWidget(product: product),
            );
          },
          child: const Text('Show Digital'),
        ),
      )));

      await tester.tap(find.text('Show Digital'));
      await tester.pumpAndSettle();

      expect(find.text('Document : '), findsOneWidget);
      expect(find.text('pdf'), findsOneWidget);
      expect(find.text('epub'), findsOneWidget);
      expect(find.text('\$65.00'), findsNWidgets(2));

      // Switch to epub => 80.00
      await tester.tap(find.text('epub'));
      await tester.pump();
      expect(find.text('\$80.00'), findsNWidgets(2));

      // Increment digital quantity even though stock == 0 => 160.00
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      expect(find.text('\$160.00'), findsOneWidget);

      await tester
          .tap(find.text(harness.localization.translate('add_to_cart')!));
      await tester.pumpAndSettle();

      expect(harness.cartController.addedItems.length, 1);
      final recorded = harness.cartController.addedItems.single;
      expect(recorded.cart.varientKey, 'document-epub');
      expect(recorded.cart.digitalVariationPrice, 80.0);
      expect(recorded.cart.quantity, 2);
    });

    testWidgets('close button dismisses CartBottomSheetWidget', (tester) async {
      await tester.binding.setSurfaceSize(const Size(450, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final product = _buildDigitalProduct();
      final harness = await _TestHarness.create(
        tester,
        cartModel: TemporaryCartListModel(cart: []),
      );

      await tester.pumpWidget(harness.wrap(Builder(
        builder: (context) => ElevatedButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => CartBottomSheetWidget(product: product),
            );
          },
          child: const Text('Open'),
        ),
      )));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(CartBottomSheetWidget), findsOneWidget);

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(find.byType(CartBottomSheetWidget), findsNothing);
    });
  });
}
