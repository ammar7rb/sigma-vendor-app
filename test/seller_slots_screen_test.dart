import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_extra_ads_screen.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_package_screen.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_slots_screen.dart';
import 'package:sixvalley_vendor_app/features/seller_package/widgets/saved_advertisement_tile.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';
import 'seller_order_phase3_widget_test.dart' show FinanceSplashFake, LoadedLocale;
import 'vendor_finance_widget_test.dart' show FinanceApiFixture;

Map<String, dynamic> _slotsPayload() => {
      'subscription': {
        'id': 3,
        'package_name': 'باقة الصيف',
        'status': 'active',
        'expires_at': '2026-12-31T00:00:00Z',
        'product_limit': 4,
      },
      'slots': [
        {
          'id': 1,
          'position': 1,
          'editable': true,
          'assignment_revision': 2,
          'capacity_status': 'occupied',
          'product_id': 1,
          'expires_at': '2026-12-31T00:00:00Z',
          'extra_ad_purchase_id': null,
          'product': {
            'id': 1,
            'name': 'منتج قائم',
            'thumbnail_url': null,
            'product_view_count': 12,
            'unit_price': 80,
          },
          'statistics': {'orders': 3},
        },
        {
          'id': 2,
          'position': 2,
          'editable': true,
          'assignment_revision': 0,
          'capacity_status': 'available',
          'product_id': null,
          'expires_at': '2026-12-31T00:00:00Z',
          'extra_ad_purchase_id': 9,
          'product': null,
          'statistics': null,
        },
        {
          'id': 3,
          'position': 3,
          'editable': true,
          'assignment_revision': 1,
          'capacity_status': 'reserved',
          'product_id': null,
          'expires_at': '2026-12-31T00:00:00Z',
          'product': null,
          'statistics': null,
        },
        {
          'id': 4,
          'position': 4,
          'editable': false,
          'assignment_revision': 0,
          'capacity_status': 'expired',
          'product_id': null,
          'expires_at': '2025-01-01T00:00:00Z',
          'product': null,
          'statistics': null,
        },
      ],
      'products': [
        {'id': 1, 'name': 'منتج قائم'},
        {
          'id': 2,
          'name': 'منتج بديل',
          'unit_price': '50.00',
          'product_view_count': 4,
          'thumbnail_url': null,
          'vendor_workspace': {
            'advertising_visible': false,
            'legacy_exempt': true
          },
        },
        {
          'id': 3,
          'name': 'منتج ثالث',
          'unit_price': '70.00',
          'product_view_count': 1,
          'thumbnail_url': null,
          'vendor_workspace': {
            'advertising_visible': true,
            'legacy_exempt': false
          },
        },
      ],
      'capacity': {'total': 4, 'used': 1},
      'extra_settings': {'enabled': true, 'unit_price': '150.00'},
      'can_buy_extra': true,
    };

Map<String, dynamic> _packagesPayload() => {
      'auto_renewal_available': false,
      'auto_renewal_enabled': false,
      'transition_ends_at': null,
      'packages': [
        {
          'id': 1,
          'name': 'باقة أساسية',
          'description': '',
          'package_price': 100,
          'product_limit': 5,
          'duration_unit': 'days',
          'duration_value': 30,
        },
      ],
      'subscription': {
        'can_purchase': true,
        'pending_review': false,
        'active': {
          'id': 3,
          'package_id': 1,
          'package_name': 'باقة الصيف',
          'paid_package_price': 100,
          'expires_at': '2026-12-31T00:00:00Z',
        },
        'pending': null,
        'scheduled': [],
      },
    };

class SlotsFixture extends FinanceApiFixture {
  SlotsFixture(super.prefs);
  Map<String, dynamic> slotsPayload = _slotsPayload();
  Map<String, dynamic> packagesPayload = _packagesPayload();
  final List<String> gets = [];
  final List<String> postUris = [];
  final List<Map<String, dynamic>> posts = [];
  final List<String> connectTokens = [];
  String? detailsError;

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    gets.add(uri);
    if (uri == '/api/v3/seller/packages/slots') {
      return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: slotsPayload);
    }
    if (uri == '/api/v3/seller/packages') {
      return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: packagesPayload);
    }
    if (uri == '/api/v3/seller/packages/extra-ads') {
      return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {
            'settings': {'enabled': true, 'unit_price': '200.00', 'max_slots': 5},
            'purchases': {'data': [], 'next_page_url': null}
          });
    }
    if (uri.startsWith('/api/v3/seller/products/details/')) {
      if (detailsError != null) {
        throw DioException(
            requestOptions: RequestOptions(path: uri),
            response: Response(
                requestOptions: RequestOptions(path: uri),
                statusCode: 422,
                data: {'message': detailsError}));
      }
      return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {
            'id': 1,
            'name': 'منتج قائم',
            'added_by': 'seller',
            'user_id': 7,
            'unit_price': 80,
          });
    }
    return Response(
        requestOptions: RequestOptions(path: uri), statusCode: 200, data: {});
  }

  @override
  Future<Response> post(String uri,
      {dynamic data,
      Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onSendProgress,
      ProgressCallback? onReceiveProgress}) async {
    postUris.add(uri);
    final map =
        data == null ? <String, dynamic>{} : Map<String, dynamic>.from(data as Map);
    posts.add(map);
    final token = map['reservation_token'];
    if (token is String) connectTokens.add(token);
    return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: {'message': 'ok'});
  }
}

Future<SlotsFixture> _registerFixture() async {
  SharedPreferences.setMockInitialValues({});
  final fixture = SlotsFixture(await SharedPreferences.getInstance());
  di.sl.registerSingleton<DioClient>(fixture);
  addTearDown(() => di.sl.unregister<DioClient>());
  return fixture;
}

Future<void> _pumpScreen(WidgetTester tester, Widget home,
    {String code = 'ar'}) async {
  final locale = AppLocalization(Locale(code));
  await tester.runAsync(() async {
    await locale.load();
  });
  final splash = FinanceSplashFake();
  final theme = ThemeController(sharedPreferences: null);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  await tester.binding.setSurfaceSize(const Size(1000, 2000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
      ],
      child: MaterialApp(
          theme: light,
          locale: Locale(code),
          supportedLocales: [Locale(code)],
          localizationsDelegates: [
            LoadedLocale(locale),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: home)));
}

void main() {
  testWidgets('slots screen renders capacity, slot states and saved products',
      (tester) async {
    await _registerFixture();
    await _pumpScreen(tester, const SellerSlotsScreen());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('المساحات الإعلانية'), findsOneWidget);
    expect(find.text('باقة الصيف'), findsOneWidget);
    expect(find.textContaining('حتى'), findsWidgets);
    expect(find.text('الاشتراك'), findsOneWidget);
    expect(find.text('المساحات المستخدمة'), findsOneWidget);
    expect(find.text('1 من 4'), findsOneWidget);
    expect(find.text('نشط'), findsOneWidget);
    expect(find.text('متاحة'), findsOneWidget);
    expect(find.text('غير مكتملة'), findsOneWidget);
    expect(find.text('منتهية'), findsOneWidget);
    expect(find.text('المساحة 1'), findsOneWidget);
    expect(find.text('المساحة 2 · إضافية'), findsOneWidget);
    expect(find.text('المساحة 3'), findsOneWidget);
    expect(find.text('منتج قائم'), findsOneWidget);
    expect(find.text('12 مشاهدة · 3 طلب'), findsOneWidget);
    expect(find.text('إضافة منتج'), findsNWidgets(2));
    expect(find.text('منتج محفوظ'), findsOneWidget);
    expect(find.text('إلغاء الإضافة'), findsOneWidget);
    expect(find.text('إزالة من المساحة'), findsOneWidget);
    expect(find.text('مساحة إضافية'), findsOneWidget);
    expect(find.text('150.00ج.م'), findsOneWidget);
    expect(find.text('شراء'), findsOneWidget);
    expect(find.byType(SavedAdvertisementTile), findsNWidgets(2));
    expect(find.text('منتج بديل'), findsOneWidget);
    expect(find.text('منتج ثالث'), findsOneWidget);
    expect(find.text('مخفي عن العملاء'), findsOneWidget);
    expect(find.text('إعلان قديم مستثنى'), findsOneWidget);
    expect(find.textContaining('4 مشاهدة'), findsOneWidget);
    expect(find.textContaining('1 مشاهدة'), findsOneWidget);

    await tester.enterText(
        find.byKey(const ValueKey('saved-ad-search')), 'ثالث');
    await tester.pump();
    expect(find.text('منتج بديل'), findsNothing);
    expect(find.text('منتج ثالث'), findsOneWidget);
    expect(find.byType(SavedAdvertisementTile), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('saved-ad-search')), '');
    await tester.pump();
    expect(find.byType(SavedAdvertisementTile), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('slot actions post revisions, reservation token and removals',
      (tester) async {
    final client = await _registerFixture();
    final opened = <(int, String)>[];
    await _pumpScreen(
        tester,
        SellerSlotsScreen(
            openProductForm: (slotId, token) async {
              opened.add((slotId, token));
            }));
    await tester.pumpAndSettle();

    final initialGets =
        client.gets.where((uri) => uri == '/api/v3/seller/packages/slots').length;
    await tester.ensureVisible(find.text('إلغاء الإضافة'));
    await tester.tap(find.text('إلغاء الإضافة'));
    await tester.pumpAndSettle();
    expect(client.postUris.last,
        '/api/v3/seller/packages/slots/3/cancel-reservation');
    expect(client.posts.last, isEmpty);
    expect(
        client.gets.where((uri) => uri == '/api/v3/seller/packages/slots').length,
        initialGets + 1);

    final addProduct = find.widgetWithText(FilledButton, 'إضافة منتج');
    await tester.ensureVisible(addProduct);
    await tester.tap(addProduct);
    await tester.pumpAndSettle();
    expect(client.postUris.last, '/api/v3/seller/packages/slots/2/reserve');
    final token = client.posts.last['reservation_token'] as String;
    expect(
        RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')
            .hasMatch(token),
        isTrue);
    expect(opened.single, (2, token));

    await tester.ensureVisible(find.text('منتج محفوظ'));
    await tester.tap(find.text('منتج محفوظ'));
    await tester.pumpAndSettle();
    expect(find.text('اختر منتجًا محفوظًا'), findsOneWidget);
    expect(find.text('منتج قائم'), findsWidgets);
    await tester.tap(find.text('منتج بديل').last);
    await tester.pumpAndSettle();
    expect(client.postUris.last, '/api/v3/seller/packages/slots/2');
    expect(client.posts.last, {'product_id': 2, 'slot_revision': 0});

    await tester.ensureVisible(find.text('إزالة من المساحة'));
    await tester.tap(find.text('إزالة من المساحة'));
    await tester.pumpAndSettle();
    expect(find.text('إزالة من المساحة؟'), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();
    expect(client.postUris, hasLength(3));
    await tester.tap(find.text('إزالة من المساحة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إزالة'));
    await tester.pumpAndSettle();
    expect(client.postUris.last, '/api/v3/seller/packages/slots/1');
    expect(client.posts.last, {'product_id': null, 'slot_revision': 2});

    client.detailsError = 'تعذر فتح المنتج';
    await tester.tap(find.byTooltip('تعديل').first);
    await tester.pumpAndSettle();
    expect(client.gets, contains('/api/v3/seller/products/details/1'));
    expect(find.text('تعذر فتح المنتج'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('summary opens packages, extra slot buys extras and embedded hides app bar',
      (tester) async {
    final client = await _registerFixture();
    await _pumpScreen(tester, const SellerSlotsScreen());
    await tester.pumpAndSettle();
    final slotsGetsBefore =
        client.gets.where((uri) => uri == '/api/v3/seller/packages/slots').length;
    await tester.tap(find.text('باقة الصيف'));
    await tester.pumpAndSettle();
    expect(find.byType(SellerPackageScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(SellerPackageScreen))).pop();
    await tester.pumpAndSettle();
    expect(
        client.gets.where((uri) => uri == '/api/v3/seller/packages/slots').length,
        slotsGetsBefore + 1);

    await tester.ensureVisible(find.text('شراء'));
    await tester.tap(find.text('شراء'));
    await tester.pumpAndSettle();
    expect(find.byType(SellerExtraAdsScreen), findsOneWidget);
    expect(find.textContaining('النهاية: 2026-12-31T00:00:00Z'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('embedded slots body renders without a scaffold app bar',
      (tester) async {
    await _registerFixture();
    await _pumpScreen(
        tester,
        const Scaffold(body: SellerSlotsScreen(embedded: true)));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('المساحات الإعلانية'), findsNothing);
    expect(find.text('باقة الصيف'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('remove confirmation after the screen is disposed is ignored',
      (tester) async {
    final client = await _registerFixture();
    final visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);
    await _pumpScreen(
        tester,
        ValueListenableBuilder<bool>(
            valueListenable: visible,
            builder: (_, show, __) =>
                show ? const SellerSlotsScreen() : const SizedBox()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('إزالة من المساحة'));
    await tester.tap(find.text('إزالة من المساحة'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    visible.value = false;
    await tester.pump();
    await tester.tap(find.text('إزالة'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(client.postUris, isEmpty);
  });

  testWidgets('saved product selection after the screen is disposed is ignored',
      (tester) async {
    final client = await _registerFixture();
    final visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);
    await _pumpScreen(
        tester,
        ValueListenableBuilder<bool>(
            valueListenable: visible,
            builder: (_, show, __) =>
                show ? const SellerSlotsScreen() : const SizedBox()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('منتج محفوظ'));
    await tester.tap(find.text('منتج محفوظ'));
    await tester.pumpAndSettle();
    expect(find.text('اختر منتجًا محفوظًا'), findsOneWidget);
    visible.value = false;
    await tester.pump();
    await tester.tap(find.text('منتج بديل').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(client.postUris, isEmpty);
  });
}
