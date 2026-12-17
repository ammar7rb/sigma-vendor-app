import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/filter_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/category_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/widgets/product_filter_bottomsheet_widget.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash() : super(serviceInterface: _SplashService()) {
    _config.productMaxPriceRange = 100;
  }

  final ConfigModel _config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..currencySymbolPosition = 'right';

  @override
  ConfigModel get configModel => _config;

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);

  @override
  CurrencyList get usdCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

class _CategoryService extends Fake implements CategoryServiceInterface {
  @override
  Future<dynamic> getCategoryList(String languageCode) async {
    return ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/categories'),
      statusCode: 200,
      data: [
        {
          'id': 1,
          'name': 'Cat One',
          'childes': [
            {'id': 11, 'name': 'Sub One', 'childes': []}
          ]
        },
        {'id': 2, 'name': 'Cat Two', 'childes': []},
      ],
    ));
  }
}

class _AddProductService extends Fake implements AddProductServiceInterface {}

class _Profile extends ChangeNotifier implements ProfileController {
  @override
  int? get userId => 102;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _ProductService extends Fake implements ProductServiceInterface {
  final List<({String sellerId, int offset, String language, String search, FilterModel? filter})>
      calls = [];

  @override
  Future<dynamic> getSellerProductList({
    required String sellerId,
    required int offset,
    required String languageCode,
    required String search,
    FilterModel? filterModel,
  }) async {
    calls.add((
      sellerId: sellerId,
      offset: offset,
      language: languageCode,
      search: search,
      filter: filterModel,
    ));
    return ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/seller/products'),
      statusCode: 200,
      data: {
        'total_size': 1,
        'limit': 20,
        'offset': offset,
        'product_type': 'physical',
        'min_price': 10,
        'max_price': 100,
        'filter_sort_by': 'latest',
        'products': [],
      },
    ));
  }
}

class _Harness {
  _Harness({
    required this.localization,
    required this.splash,
    required this.theme,
    required this.profile,
    required this.digital,
    required this.category,
    required this.products,
    required this.productService,
  });

  final AppLocalization localization;
  final _Splash splash;
  final ThemeController theme;
  final _Profile profile;
  final DigitalProductController digital;
  final CategoryController category;
  final ProductController products;
  final _ProductService productService;
}

Future<_Harness> _pumpOpen(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final localization = AppLocalization(const Locale('en'));
  await tester.runAsync(localization.load);
  final splash = _Splash();
  final theme = ThemeController(sharedPreferences: null);
  final profile = _Profile();
  final digital = DigitalProductController(
      addProductServiceInterface: _AddProductService());
  final category = CategoryController(categoryServiceInterface: _CategoryService());
  final productService = _ProductService();
  final products = ProductController(productServiceInterface: productService);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  addTearDown(profile.dispose);
  addTearDown(digital.dispose);
  addTearDown(category.dispose);
  addTearDown(products.dispose);

  Widget wrap(Widget home) => MultiProvider(
        providers: [
          ChangeNotifierProvider<LocalizationController>.value(
              value: LocalizationController(sharedPreferences: prefs)),
          ChangeNotifierProvider<SplashController>.value(value: splash),
          ChangeNotifierProvider<ThemeController>.value(value: theme),
          ChangeNotifierProvider<ProfileController>.value(value: profile),
          ChangeNotifierProvider<DigitalProductController>.value(value: digital),
          ChangeNotifierProvider<CategoryController>.value(value: category),
          ChangeNotifierProvider<ProductController>.value(value: products),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          theme: light,
          locale: const Locale('en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: [
            LoadedLocale(localization),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: home,
        ),
      );

  await tester.pumpWidget(wrap(Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: ElevatedButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => const ProductFilterBottomSheet(),
            );
          },
          child: const Text('Open filter'),
        ),
      ),
    ),
  )));
  await tester.pump();
  final context = navigatorKey.currentContext!;
  await category.getCategoryList(context, null, 'en');
  await products.getSellerProductList('102', 1, 'en', '');
  productService.calls.clear();
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains(
        'ListTile background color or ink splashes may be invisible')) {
      return;
    }
    previousOnError?.call(details);
  };
  addTearDown(() => FlutterError.onError = previousOnError);
  await tester.tap(find.text('Open filter'));
  await tester.pumpAndSettle();
  return _Harness(
    localization: localization,
    splash: splash,
    theme: theme,
    profile: profile,
    digital: digital,
    category: category,
    products: products,
    productService: productService,
  );
}

void main() {
  testWidgets('filter sheet renders sections, toggles product types and closes',
      (tester) async {
    final harness = await _pumpOpen(tester);
    expect(tester.takeException(), isNull);
    final tr = harness.localization.translate;
    expect(find.byType(ProductFilterBottomSheet), findsOneWidget);
    for (final key in [
      'filter_data',
      'sorting',
      'product_type',
      'product_status',
      'brand',
      'category',
    ]) {
      expect(find.text(tr(key)!), findsOneWidget, reason: key);
    }
    for (final key in [
      'default_recent_created',
      'show_older_first',
      'top_selling_products',
      'most_popular_products',
    ]) {
      expect(find.text(tr(key)!), findsOneWidget, reason: key);
    }
    expect(find.text('Cat One'), findsOneWidget);
    expect(find.text('Cat Two'), findsOneWidget);
    expect(find.text(tr('physical')!), findsOneWidget);
    expect(find.text(tr('digital')!), findsOneWidget);
    expect(find.text(tr('active')!), findsOneWidget);
    expect(find.text(tr('inactive')!), findsOneWidget);
    expect(find.text(tr('all')!), findsOneWidget);
    expect(find.text(tr('clear_filter')!), findsOneWidget);
    expect(find.text(tr('filter')!), findsOneWidget);

    await tester.tap(find.text(tr('digital')!));
    await tester.pump();
    expect(harness.products.filterModel.productType, contains('digital'));
    expect(find.text(tr('brand')!), findsNothing);

    await tester.tap(find.text(tr('digital')!));
    await tester.pump();
    expect(harness.products.filterModel.productType, isNot(contains('digital')));
    expect(find.text(tr('brand')!), findsOneWidget);

    await tester.tap(find.text(tr('physical')!));
    await tester.pump();
    expect(harness.products.filterModel.productType, contains('physical'));
    expect(
        harness.products.selectedProductType?.name, 'physical');

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(ProductFilterBottomSheet), findsNothing);
  });

  testWidgets('filter button sends sorting, status and category selections',
      (tester) async {
    final harness = await _pumpOpen(tester);
    final tr = harness.localization.translate;

    await tester.tap(find.text(tr('top_selling_products')!));
    await tester.pump();
    expect(harness.products.filterSortIndex, 2);

    await tester.tap(find.text(tr('physical')!));
    await tester.pump();

    await tester.ensureVisible(find.text(tr('active')!));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('active')!));
    await tester.pump();
    expect(harness.products.filterModel.status, contains('active'));

    await tester.ensureVisible(find.text('Cat Two'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cat Two'));
    await tester.pump();
    expect(harness.category.categoryList![1].checked, isTrue);

    await tester.tap(find.text(tr('filter')!));
    await tester.pumpAndSettle();
    expect(find.byType(ProductFilterBottomSheet), findsNothing);
    expect(harness.productService.calls.length, 1);
    final call = harness.productService.calls.single;
    expect(call.sellerId, '102');
    expect(call.offset, 1);
    expect(call.language, 'en');
    expect(call.search, '');
    final filter = call.filter!;
    expect(filter.isUpdate, isTrue);
    expect(filter.sorting, 'top-selling');
    expect(filter.status, contains('active'));
    expect(filter.productType, contains('physical'));
    expect(filter.categoryIds, [2]);
    expect(filter.brandIds, isEmpty);
    expect(filter.filterSubCategoryIds, isEmpty);
    expect(filter.filterSubSubCategoryIds, isEmpty);
    expect(filter.publishingHouseIds, isEmpty);
    expect(filter.authorIds, isEmpty);
    expect(filter.minPrice, 10);
    expect(filter.maxPrice, 100);
  });

  testWidgets('clear filter resets controller state and closes the sheet',
      (tester) async {
    final harness = await _pumpOpen(tester);
    final tr = harness.localization.translate;
    harness.products
      ..setFilterSortIndex(2)
      ..filterModel.status!.add('active')
      ..setPriceRange(10, 100)
      ..setFilterIsActive(true);

    await tester.tap(find.text(tr('clear_filter')!));
    await tester.pumpAndSettle();
    expect(find.byType(ProductFilterBottomSheet), findsNothing);
    expect(harness.productService.calls.length, 1);
    final call = harness.productService.calls.single;
    expect(call.filter!.isUpdate, isTrue);
    expect(harness.products.filterSortIndex, 0);
    expect(harness.products.filterModel.productType, isEmpty);
    expect(harness.products.filterModel.status, isEmpty);
    expect(harness.products.minPrice, 0);
    expect(harness.products.maxPrice, 100);
    expect(harness.products.filterIsActive, isFalse);
  });
}
