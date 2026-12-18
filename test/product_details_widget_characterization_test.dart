import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/tax_vat_model.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product_details/controllers/product_details_controller.dart';
import 'package:sixvalley_vendor_app/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product_details/widgets/product_details_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale);
  @override
  String? translate(String? key) => key;
}

class _TestLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _TestLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_TestLabels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _SplashServiceFake implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashFake extends SplashController {
  _SplashFake(this._config) : super(serviceInterface: _SplashServiceFake());
  final ConfigModel _config;
  @override
  ConfigModel? get configModel => _config;
  @override
  CurrencyList? get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);
  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

class _LocalizationFake extends ChangeNotifier
    implements LocalizationController {
  @override
  Locale get locale => const Locale('ar', 'SA');
  @override
  bool get isLtr => false;
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _CategoryFake extends ChangeNotifier implements CategoryController {
  final List<({String language, Product? product})> calls = [];
  @override
  Future<void> getCategoryList(
      BuildContext context, Product? product, String language) async {
    calls.add((language: language, product: product));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _ProductServiceFake implements ProductDetailsServiceInterface {
  final List<int?> requestedIds = [];

  @override
  Future<dynamic> getProductDetails(int? productId) async {
    requestedIds.add(productId);
    return ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/product-details/$productId'),
      statusCode: 200,
      data: {
        'id': productId,
        'name': 'Loaded',
        'product_type': 'physical',
        'unit_price': 10.0,
        'purchase_price': 5.0,
        'discount': 0.0,
        'current_stock': 1,
        'status': 1,
        'request_status': 1,
        'details': 'Loaded details',
        'average_review': '0',
      },
    ));
  }

  @override
  Future<HttpClientResponse> previewDownload(String url) =>
      throw UnimplementedError();
}

ConfigModel _config() => ConfigModel(
      currencyModel: 'single_currency',
      decimalPointSettings: 2,
      languageList: [Language(code: 'en', name: 'English')],
    )
      ..currencySymbolPosition = 'right'
      ..systemTaxType = 'product_wise'
      ..systemTaxIncludeStatus = 0;

Product _physicalProduct({
  int id = 5,
  String name = 'Paracetamol',
  double discount = 0,
  String? discountType,
  int requestStatus = 0,
  String? deniedNote,
}) =>
    Product(
      id: id,
      name: name,
      productType: 'physical',
      unitPrice: 25.5,
      discount: discount,
      discountType: discountType,
      currentStock: 12,
      unit: 'box',
      code: 'SKU-$id',
      status: 1,
      requestStatus: requestStatus,
      deniedNote: deniedNote,
      details: '<p>Full details here</p>',
      taxVats: [
        TaxVats(tax: TaxVatModel(id: 1, name: 'VAT', taxRate: 14)),
      ],
    );

Future<void> _pumpDetails(
  WidgetTester tester,
  Product product, {
  required _ProductServiceFake service,
  required _CategoryFake category,
  ProductDetailsController? controller,
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(820, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final ownsController = controller == null;
  final details = controller ??
      ProductDetailsController(productDetailsServiceInterface: service);
  if (ownsController) addTearDown(details.dispose);
  final splash = _SplashFake(_config());
  final theme = ThemeController(sharedPreferences: null);
  final localization = _LocalizationFake();
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  addTearDown(localization.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
        ChangeNotifierProvider<LocalizationController>.value(
            value: localization),
        ChangeNotifierProvider<ProductDetailsController>.value(value: details),
        ChangeNotifierProvider<CategoryController>.value(value: category),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        theme: light,
        locale: const Locale('en'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          _TestLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(body: ProductDetailsWidget(productModel: product)),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void main() {
  testWidgets('renders information, price, tax, description and edit action',
      (tester) async {
    final service = _ProductServiceFake();
    final category = _CategoryFake();
    await _pumpDetails(tester, _physicalProduct(),
        service: service, category: category);

    expect(tester.takeException(), isNull);
    expect(find.text('general_information'), findsOneWidget);
    expect(find.text('price_information'), findsOneWidget);
    expect(find.text('unit_price'), findsOneWidget);
    expect(find.text('25.50EGP'), findsNWidgets(2));
    expect(find.text('tax'), findsOneWidget);
    expect(find.text('VAT 14.00%'), findsOneWidget);
    expect(find.text('SKU-5'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('title_and_description'), findsOneWidget);
    expect(find.text('Paracetamol'), findsNWidgets(2));
    expect(find.text('Full details here'), findsOneWidget);
    expect(find.text('edit_product'), findsOneWidget);

    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    expect(service.requestedIds, [5]);
    expect(category.calls.single.language, 'en');
    expect(category.calls.single.product, isNull);
  });

  testWidgets('renders percentage discount, SEO metadata, video and denial',
      (tester) async {
    final product = _physicalProduct(
      id: 6,
      name: 'Discounted',
      discount: 10,
      discountType: 'percent',
      requestStatus: 2,
      deniedNote: 'Fix images',
    )
      ..taxVats = []
      ..metaSeoInfo = MetaSeoInfo(
          metaTitle: 'SEO title', metaDescription: 'SEO description')
      ..videoUrl = 'https://example.invalid/video';
    await _pumpDetails(tester, product,
        service: _ProductServiceFake(), category: _CategoryFake());

    expect(tester.takeException(), isNull);
    expect(find.text('discount'), findsOneWidget);
    expect(find.text('10.0%'), findsOneWidget);
    expect(find.text('22.95EGP'), findsOneWidget);
    expect(find.text('25.50EGP'), findsNWidgets(2));
    expect(find.text('product_seo_and_meta_data'), findsOneWidget);
    expect(find.text('SEO title'), findsNWidgets(2));
    expect(find.text('SEO description'), findsOneWidget);
    expect(find.text('product_video'), findsOneWidget);
    expect(find.text('https://example.invalid/video'), findsOneWidget);
    expect(find.text('denied'), findsOneWidget);
    expect(find.textContaining('Fix images', findRichText: true), findsOneWidget);
  });

  testWidgets(
      'renders clearance sale percentage discount without conflicting positioned parent data',
      (tester) async {
    final product = _physicalProduct(
      id: 7,
      name: 'Clearance',
      discount: 0,
      discountType: 'percent',
    )..clearanceSale = ClearanceSale(
        discountType: 'percentage',
        discountAmount: 15,
      );
    await _pumpDetails(tester, product,
        service: _ProductServiceFake(), category: _CategoryFake());

    expect(tester.takeException(), isNull);
    expect(find.text('discount'), findsOneWidget);
    expect(find.text('15.0%'), findsOneWidget);
    expect(find.text('21.67EGP'), findsOneWidget);
    expect(find.text('25.50EGP'), findsNWidgets(2));
  });

  testWidgets('title and description switch tabs and fall back to product text',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final theme = ThemeController(sharedPreferences: null);
    final localization = _LocalizationFake();
    addTearDown(theme.dispose);
    addTearDown(localization.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeController>.value(value: theme),
          ChangeNotifierProvider<LocalizationController>.value(
              value: localization),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            _TestLabelsDelegate(),
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: TitleAndDescriptionWidget(
              translations: [
                Translations(locale: 'en', key: 'name', value: 'English Name'),
                Translations(
                    locale: 'en',
                    key: 'description',
                    value: '<p>English description</p>'),
              ],
              languageList: [
                Language(code: 'en', name: 'English'),
                Language(code: 'sa', name: 'Arabic'),
              ],
              productModel: Product(
                id: 1,
                name: 'Product name',
                details: '<p>Product details</p>',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('title_and_description'), findsOneWidget);
    expect(find.text('English Name'), findsOneWidget);
    expect(find.text('English description'), findsOneWidget);

    await tester.tap(find.text('Arabic (sa)'));
    await tester.pumpAndSettle();

    expect(find.text('Product name'), findsOneWidget);
    expect(find.text('Product details'), findsOneWidget);
    expect(find.text('English Name'), findsNothing);
  });

  testWidgets('title and description show fallback labels when empty',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final theme = ThemeController(sharedPreferences: null);
    final localization = _LocalizationFake();
    addTearDown(theme.dispose);
    addTearDown(localization.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeController>.value(value: theme),
          ChangeNotifierProvider<LocalizationController>.value(
              value: localization),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            _TestLabelsDelegate(),
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: TitleAndDescriptionWidget(
              translations: const [],
              languageList: [Language(code: 'en', name: 'English')],
              productModel: Product(id: 2, name: '', details: ''),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('no_title'), findsOneWidget);
    expect(find.text('no_description'), findsOneWidget);
  });
}
