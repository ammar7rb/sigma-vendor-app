import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/no_data_screen.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/paginated_list_view_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/title_row_widget.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/top_selling_product_model.dart';
import 'package:sixvalley_vendor_app/features/product/screens/most_popular_product_screen.dart';
import 'package:sixvalley_vendor_app/features/product/screens/top_selling_product_screen.dart';
import 'package:sixvalley_vendor_app/features/product/widgets/top_most_product_card_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash() : super(serviceInterface: _SplashService());

  final ConfigModel _config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
    productMaxPriceRange: 100,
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

class _Products extends ChangeNotifier implements ProductController {
  List<Product>? popular;
  TopSellingProductModel? topSelling;
  bool loading = false;
  final List<({int offset, String language, bool reload})> popularCalls = [];
  final List<({int offset, String language, bool reload})> topCalls = [];

  @override
  List<Product>? get mostPopularProductList => popular;

  @override
  TopSellingProductModel? get topSellingProductModel => topSelling;

  @override
  bool get isLoading => loading;

  @override
  Future<void> getMostPopularProductList(int offset, BuildContext context,
      String languageCode,
      {bool reload = false}) async {
    popularCalls.add((offset: offset, language: languageCode, reload: reload));
  }

  @override
  Future<void> getTopSellingProductList(int offset, BuildContext context,
      String languageCode,
      {bool reload = false}) async {
    topCalls.add((offset: offset, language: languageCode, reload: reload));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

Product _product(int id) => Product(
      id: id,
      name: 'Product $id',
      unitPrice: 120,
      discount: 0,
      discountType: 'flat',
      currentStock: 5,
      status: 1,
      requestStatus: 1,
      thumbnailFullUrl: null,
      totalQtySold: 7,
    );

Products _soldProduct(int id) => Products(
      productId: id,
      count: '3',
      product: _product(id),
    );

class _Harness {
  _Harness(this.localization, this.splash, this.theme, this.products);
  final AppLocalization localization;
  final _Splash splash;
  final ThemeController theme;
  final _Products products;
}

Future<_Harness> _pump(WidgetTester tester, Widget screen,
    {required void Function(_Products) setup}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final localization = AppLocalization(const Locale('en'));
  await tester.runAsync(localization.load);
  final splash = _Splash();
  final theme = ThemeController(sharedPreferences: null);
  final products = _Products();
  setup(products);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  addTearDown(products.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<ProductController>.value(value: products),
    ],
    child: MaterialApp(
      theme: light,
      locale: const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: [
        LoadedLocale(localization),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: screen),
    ),
  ));
  await tester.pump();
  return _Harness(localization, splash, theme, products);
}

void main() {
  group('MostPopularProductScreen', () {
    testWidgets('main section shows title, four cards and requests refresh',
        (tester) async {
      final harness = await _pump(
          tester, const MostPopularProductScreen(isMain: true),
          setup: (products) {
        products.popular = List.generate(6, (index) => _product(index + 1));
      });
      expect(tester.takeException(), isNull);
      expect(
          find.text(
              harness.localization.translate('most_popular_products')!),
          findsOneWidget);
      expect(find.byType(TopMostProductWidget), findsNWidgets(4));
      for (final id in [1, 2, 3, 4]) {
        expect(find.text('Product $id'), findsOneWidget);
      }
      expect(find.text('Product 5'), findsNothing);
      final title = tester.widget<TitleRowWidget>(find.byType(TitleRowWidget));
      expect(title.onTap, isNotNull);

      final refresh =
          tester.widget<RefreshIndicator>(find.byType(RefreshIndicator));
      await refresh.onRefresh();
      expect(harness.products.popularCalls.length, 1);
      expect(harness.products.popularCalls.single.offset, 1);
      expect(harness.products.popularCalls.single.language, 'en');
      expect(harness.products.popularCalls.single.reload, isFalse);
    });

    testWidgets('four or fewer products have no view-all action',
        (tester) async {
      await _pump(tester, const MostPopularProductScreen(isMain: true),
          setup: (products) {
        products.popular = List.generate(4, (index) => _product(index + 1));
      });
      expect(tester.takeException(), isNull);
      final title = tester.widget<TitleRowWidget>(find.byType(TitleRowWidget));
      expect(title.onTap, isNull);
      expect(find.byType(TopMostProductWidget), findsNWidgets(4));
    });

    testWidgets('loading indicator shows under the grid', (tester) async {
      await _pump(tester, const MostPopularProductScreen(isMain: true),
          setup: (products) {
        products.popular = [_product(1)];
        products.loading = true;
      });
      expect(tester.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('missing main list shows the shimmer branch', (tester) async {
      await _pump(tester, const MostPopularProductScreen(isMain: true),
          setup: (products) {
        products.popular = null;
      });
      expect(tester.takeException(), isNull);
      final shimmer = tester.widget<TopSellingProductSectionShimmer>(
          find.byType(TopSellingProductSectionShimmer));
      expect(shimmer.isMain, isTrue);
      expect(shimmer.isDarkMode, isFalse);
      expect(find.byType(TopMostProductWidget), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('non-main with missing list renders nothing', (tester) async {
      await _pump(tester, const MostPopularProductScreen(),
          setup: (products) {
        products.popular = null;
      });
      expect(tester.takeException(), isNull);
      expect(find.byType(TopSellingProductSectionShimmer), findsNothing);
      expect(find.byType(TitleRowWidget), findsNothing);
      expect(find.byType(NoDataScreen), findsNothing);
      expect(find.byType(TopMostProductWidget), findsNothing);
    });

    testWidgets('empty list shows no data', (tester) async {
      final harness = await _pump(
          tester, const MostPopularProductScreen(isMain: true),
          setup: (products) {
        products.popular = [];
      });
      expect(tester.takeException(), isNull);
      expect(find.byType(NoDataScreen), findsOneWidget);
      expect(find.text(harness.localization.translate('no_product_found')!),
          findsOneWidget);
      expect(find.byType(TopMostProductWidget), findsNothing);
      final title = tester.widget<TitleRowWidget>(find.byType(TitleRowWidget));
      expect(title.onTap, isNull);
    });
  });

  group('TopSellingProductScreen', () {
    testWidgets('main section shows title, four cards and paginates',
        (tester) async {
      final harness = await _pump(
          tester, const TopSellingProductScreen(isMain: true),
          setup: (products) {
        products.topSelling = TopSellingProductModel(
          totalSize: 12,
          limit: '10',
          offset: '1',
          products: List.generate(6, (index) => _soldProduct(index + 1)),
        );
      });
      expect(tester.takeException(), isNull);
      expect(
          find.text(harness.localization.translate('top_selling_products')!),
          findsOneWidget);
      expect(find.byType(TopMostProductWidget), findsNWidgets(4));
      expect(find.byType(PaginatedListViewWidget), findsOneWidget);
      final title = tester.widget<TitleRowWidget>(find.byType(TitleRowWidget));
      expect(title.onTap, isNotNull);

      final refresh =
          tester.widget<RefreshIndicator>(find.byType(RefreshIndicator));
      await refresh.onRefresh();
      expect(harness.products.topCalls.length, 1);
      expect(harness.products.topCalls.single.offset, 1);
      expect(harness.products.topCalls.single.language, 'en');
      expect(harness.products.topCalls.single.reload, isFalse);

      final paginated = tester.widget<PaginatedListViewWidget>(
          find.byType(PaginatedListViewWidget));
      final dynamic result = paginated.onPaginate(2);
      await result;
      expect(harness.products.topCalls.length, 2);
      expect(harness.products.topCalls.last.offset, 2);
      expect(harness.products.topCalls.last.language, 'en');
      expect(harness.products.topCalls.last.reload, isFalse);
    });

    testWidgets('four or fewer products have no view-all action',
        (tester) async {
      await _pump(tester, const TopSellingProductScreen(isMain: true),
          setup: (products) {
        products.topSelling = TopSellingProductModel(
          totalSize: 2,
          limit: '10',
          offset: '1',
          products: List.generate(2, (index) => _soldProduct(index + 1)),
        );
      });
      expect(tester.takeException(), isNull);
      final title = tester.widget<TitleRowWidget>(find.byType(TitleRowWidget));
      expect(title.onTap, isNull);
      expect(find.byType(TopMostProductWidget), findsNWidgets(2));
    });

    testWidgets('missing main model shows the shimmer branch', (tester) async {
      await _pump(tester, const TopSellingProductScreen(isMain: true),
          setup: (products) {
        products.topSelling = null;
      });
      expect(tester.takeException(), isNull);
      final shimmer = tester.widget<TopSellingProductSectionShimmer>(
          find.byType(TopSellingProductSectionShimmer));
      expect(shimmer.isMain, isTrue);
      expect(shimmer.isDarkMode, isFalse);
      expect(find.byType(PaginatedListViewWidget), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('non-main with missing model renders nothing', (tester) async {
      await _pump(tester, const TopSellingProductScreen(),
          setup: (products) {
        products.topSelling = null;
      });
      expect(tester.takeException(), isNull);
      expect(find.byType(TopSellingProductSectionShimmer), findsNothing);
      expect(find.byType(TitleRowWidget), findsNothing);
      expect(find.byType(PaginatedListViewWidget), findsNothing);
      expect(find.byType(NoDataScreen), findsNothing);
    });

    testWidgets('empty products show no data', (tester) async {
      final harness = await _pump(
          tester, const TopSellingProductScreen(isMain: true),
          setup: (products) {
        products.topSelling = TopSellingProductModel(
          totalSize: 0,
          limit: '10',
          offset: '1',
          products: [],
        );
      });
      expect(tester.takeException(), isNull);
      expect(find.byType(NoDataScreen), findsOneWidget);
      expect(find.text(harness.localization.translate('nothing_found')!),
          findsOneWidget);
      expect(find.byType(PaginatedListViewWidget), findsNothing);
    });
  });
}
