import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/no_data_screen.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/paginated_list_view_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/order/screens/order_screen.dart'
    show OrderShimmer;
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/filter_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/widgets/product_widget.dart';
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
  _Splash() : super(serviceInterface: _SplashService());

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

class _Profile extends ChangeNotifier implements ProfileController {
  _Profile({this.sellerInfoSuccess = true});

  final bool sellerInfoSuccess;
  int sellerInfoCalls = 0;
  String? savedUserId;

  @override
  int? get userId => savedUserId == null ? 77 : int.tryParse(savedUserId!);

  @override
  Future<ResponseModel> getSellerInfo() async {
    sellerInfoCalls++;
    return ResponseModel(sellerInfoSuccess, 'done');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _ProductService extends Fake implements ProductServiceInterface {
  final List<
      ({
        String sellerId,
        int offset,
        String language,
        String search,
        FilterModel? filter
      })> calls = [];
  Completer<ApiResponse>? pending;
  int totalSize = 25;
  bool empty = false;

  @override
  Future<dynamic> getSellerProductList({
    required String sellerId,
    required int offset,
    required String languageCode,
    required String search,
    FilterModel? filterModel,
  }) {
    calls.add((
      sellerId: sellerId,
      offset: offset,
      language: languageCode,
      search: search,
      filter: filterModel,
    ));
    if (pending != null) return pending!.future;
    return Future.value(_response(offset));
  }

  ApiResponse _response(int offset) {
    final products = empty
        ? <Map<String, dynamic>>[]
        : [
            {
              'id': offset == 1 ? 5 : 6,
              'name': offset == 1 ? 'Gloves' : 'Mask',
              'unit_price': 100,
              'purchase_price': 0,
              'discount': 0,
              'discount_type': 'flat',
              'digital_product_file_types': '[]',
              'digital_product_extensions': '[]',
              'current_stock': 4,
              'status': 1,
              'request_status': 1,
              'product_view_count': 12,
              'seller_orders_count': 3,
              'vendor_workspace': {'private_reference': 5},
            }
          ];
    return ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/seller/products'),
      statusCode: 200,
      data: {
        'total_size': totalSize,
        'limit': 20,
        'offset': offset,
        'product_type': 'physical',
        'min_price': 10,
        'max_price': 100,
        'brand_ids': [7],
        'category_ids': [3, 4],
        'publishing_house_ids': [9],
        'author_ids': [8],
        'products': products,
      },
    ));
  }
}

class _Harness {
  _Harness(this.localization, this.controller, this.service, this.profile,
      this.localizationController);

  final AppLocalization localization;
  final ProductController controller;
  final _ProductService service;
  final _Profile profile;
  final LocalizationController localizationController;
}

Future<_Harness> _pump(WidgetTester tester, Widget screen,
    {void Function(_ProductService)? setup,
    bool settle = true,
    bool sellerInfoSuccess = true}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final localization = AppLocalization(const Locale('en'));
  await tester.runAsync(localization.load);
  final splash = _Splash();
  final theme = ThemeController(sharedPreferences: null);
  final profile = _Profile(sellerInfoSuccess: sellerInfoSuccess);
  final localizationController =
      LocalizationController(sharedPreferences: prefs);
  final service = _ProductService();
  setup?.call(service);
  final controller = ProductController(productServiceInterface: service);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  addTearDown(profile.dispose);
  addTearDown(localizationController.dispose);
  addTearDown(controller.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<ProfileController>.value(value: profile),
      ChangeNotifierProvider<LocalizationController>.value(
          value: localizationController),
      ChangeNotifierProvider<ProductController>.value(value: controller),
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
      home: Scaffold(body: screen),
    ),
  ));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return _Harness(localization, controller, service, profile,
      localizationController);
}

void main() {
  testWidgets('loads seller products on init and renders the card',
      (tester) async {
    final harness = await _pump(
      tester,
      const ProductViewWidget(
          sellerId: 77, keyboardHeight: 0),
    );
    expect(tester.takeException(), isNull);
    expect(harness.service.calls.length, 1);
    final call = harness.service.calls.single;
    expect(call.sellerId, '77');
    expect(call.offset, 1);
    expect(call.language, 'sa');
    expect(call.search, '');
    expect(call.filter, isNull);
    expect(find.text('Gloves'), findsOneWidget);
    expect(find.text('P5'), findsOneWidget);
    expect(
        find.textContaining(
            '${harness.localization.translate('product_views')}: 12'),
        findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.text(harness.localization.translate('add_product')!),
        findsOneWidget);
  });

  testWidgets('refresh requests page one with the current filter model',
      (tester) async {
    final harness = await _pump(
      tester,
      const ProductViewWidget(sellerId: 77, keyboardHeight: 0),
    );
    final refresh =
        tester.widget<RefreshIndicator>(find.byType(RefreshIndicator));
    await refresh.onRefresh();
    await tester.pumpAndSettle();
    expect(harness.service.calls.length, 2);
    final call = harness.service.calls.last;
    expect(call.offset, 1);
    expect(call.language, 'sa');
    expect(identical(call.filter, harness.controller.filterModel), isTrue);
  });

  testWidgets('empty product response shows the no-data screen',
      (tester) async {
    await _pump(
      tester,
      const ProductViewWidget(sellerId: 77, keyboardHeight: 0),
      setup: (service) => service.empty = true,
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(NoDataScreen), findsOneWidget);
    expect(find.text('Gloves'), findsNothing);
  });

  testWidgets('pending load shows the order shimmer until answered',
      (tester) async {
    late Completer<ApiResponse> pending;
    final harness = await _pump(
      tester,
      const ProductViewWidget(sellerId: 77, keyboardHeight: 0),
      setup: (service) {
        pending = Completer<ApiResponse>();
        service.pending = pending;
      },
      settle: false,
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(OrderShimmer), findsOneWidget);
    expect(find.text('Gloves'), findsNothing);
    pending.complete(harness.service._response(1));
    await tester.pumpAndSettle();
    expect(find.byType(OrderShimmer), findsNothing);
    expect(find.text('Gloves'), findsOneWidget);
  });

  testWidgets('non-zero keyboard height hides the add-product button',
      (tester) async {
    await _pump(
      tester,
      const ProductViewWidget(sellerId: 77, keyboardHeight: 120),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('Gloves'), findsOneWidget);
  });

  testWidgets('pagination keeps the filter fields of the current model',
      (tester) async {
    final harness = await _pump(
      tester,
      const ProductViewWidget(sellerId: 77, keyboardHeight: 0),
    );
    final paginated = tester.widget<PaginatedListViewWidget>(
        find.byType(PaginatedListViewWidget));
    final dynamic result = paginated.onPaginate(2);
    await result;
    await tester.pumpAndSettle();
    expect(harness.service.calls.length, 2);
    final call = harness.service.calls.last;
    expect(call.sellerId, '77');
    expect(call.offset, 2);
    expect(call.language, 'en');
    expect(call.search, '');
    final filter = call.filter!;
    expect(filter.reload, isFalse);
    expect(filter.productType, ['physical']);
    expect(filter.minPrice, 10);
    expect(filter.maxPrice, 100);
    expect(filter.categoryIds, [3, 4]);
    expect(filter.brandIds, [7]);
    expect(filter.authorIds, [8]);
    expect(filter.publishingHouseIds, [9]);
    expect(filter.startDate, isNull);
    expect(filter.endDate, isNull);
  });

  testWidgets('notification source reloads seller info before products',
      (tester) async {
    final harness = await _pump(
      tester,
      const ProductViewWidget(
          sellerId: 77, fromNotification: true, keyboardHeight: 0),
    );
    expect(tester.takeException(), isNull);
    expect(harness.profile.sellerInfoCalls, 1);
    expect(harness.service.calls.length, 1);
    final call = harness.service.calls.single;
    expect(call.sellerId, '77');
    expect(call.offset, 1);
    expect(call.language, 'sa');
    expect(find.text('Gloves'), findsOneWidget);
  });

  testWidgets('notification source loads products even if seller info fails',
      (tester) async {
    final harness = await _pump(
      tester,
      const ProductViewWidget(
          sellerId: 77, fromNotification: true, keyboardHeight: 0),
      sellerInfoSuccess: false,
    );
    expect(tester.takeException(), isNull);
    expect(harness.profile.sellerInfoCalls, 1);
    expect(harness.service.calls.length, 1);
    expect(harness.service.calls.single.sellerId, '77');
  });
}
