import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/seller_package/domain/models/seller_package_overview_model.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_extra_ads_screen.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_package_screen.dart';
import 'package:sixvalley_vendor_app/features/seller_package/widgets/seller_package_plan_card.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';
import 'seller_order_phase3_widget_test.dart' show FinanceSplashFake, LoadedLocale;
import 'vendor_finance_widget_test.dart' show FinanceApiFixture;

Map<String, dynamic> _packagePayload({
  bool autoRenewalAvailable = false,
  bool autoRenewalEnabled = false,
  bool pendingReview = false,
  Map<String, dynamic>? active = const {
    'id': 9,
    'package_id': 1,
    'package_name': 'الباقة النشطة',
    'product_limit': 7,
    'base_product_limit': 5,
    'remaining_product_limit': null,
    'product_publishing_unlimited': true,
    'paid_package_price': 100,
    'expires_at': '2026-12-31T00:00:00Z',
  },
  Map<String, dynamic>? pending,
  List<dynamic> scheduled = const [],
}) =>
    {
      'auto_renewal_available': autoRenewalAvailable,
      'auto_renewal_enabled': autoRenewalEnabled,
      'transition_ends_at': null,
      'packages': [
        {
          'id': 1,
          'name': 'باقة أساسية',
          'description': 'وصف الباقة الأولى',
          'package_price': 100,
          'product_limit': 5,
          'duration_unit': 'days',
          'duration_value': 30,
        },
        {
          'id': 2,
          'name': 'باقة متقدمة',
          'description': '',
          'package_price': 200,
          'product_limit': 10,
          'duration_unit': 'months',
          'duration_value': 2,
        },
        {
          'id': 3,
          'name': 'باقة اقتصادية',
          'description': '',
          'package_price': 60,
          'product_limit': 3,
          'duration_unit': 'lifetime',
          'duration_value': 0,
        },
      ],
      'subscription': {
        'can_purchase': true,
        'pending_review': pendingReview,
        'active': active,
        'pending': pending,
        'scheduled': scheduled,
      },
    };

class PackageFixture extends FinanceApiFixture {
  PackageFixture(super.prefs);
  Map<String, dynamic> payload = _packagePayload();
  final List<String> gets = [];
  int failuresRemaining = 0;
  String failureMessage = 'تعذر تحميل الباقات';

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    gets.add(uri);
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw DioException(
          requestOptions: RequestOptions(path: uri),
          response: Response(
              requestOptions: RequestOptions(path: uri),
              statusCode: 422,
              data: {'message': failureMessage}));
    }
    if (uri == '/api/v3/seller/packages') {
      return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: payload);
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
    submissions.add(Map<String, dynamic>.from(data as Map));
    if (uri == '/api/v3/seller/packages/auto-renewal') {
      payload = {...payload, 'auto_renewal_enabled': true};
    }
    return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: {'message': 'ok'});
  }
}

Future<PackageFixture> _registerFixture() async {
  SharedPreferences.setMockInitialValues({});
  final fixture = PackageFixture(await SharedPreferences.getInstance());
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
  testWidgets('package screen shows active cycle, extras, notices and actions',
      (tester) async {
    final client = await _registerFixture();
    client.payload = _packagePayload(
        autoRenewalAvailable: true,
        pending: {'package_id': 2, 'package_name': 'باقة قيد الانتظار'},
        scheduled: [
          {'package_name': 'باقة مجدولة', 'starts_at': '2027-01-01'}
        ]);
    await _pumpScreen(tester, const SellerPackageScreen());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('الباقات'), findsOneWidget);
    expect(find.text('الباقة النشطة'), findsOneWidget);
    expect(find.textContaining('تنتهي'), findsOneWidget);
    expect(find.text('الإعلانات المتبقية'), findsOneWidget);
    expect(find.text('غير محدودة'), findsOneWidget);
    expect(find.text('الإضافية'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('بانتظار إتمام الدفع'), findsOneWidget);
    expect(find.text('باقة قيد الانتظار'), findsOneWidget);
    expect(find.text('الدورة القادمة مدفوعة'), findsOneWidget);
    expect(find.textContaining('باقة مجدولة'), findsOneWidget);
    expect(find.text('التجديد التلقائي'), findsOneWidget);
    expect(find.text('شراء مساحة إضافية'), findsOneWidget);
    expect(find.text('الباقات المتاحة'), findsOneWidget);
    expect(find.byType(SellerPackagePlanCard), findsNWidgets(3));
    expect(find.text('تجديد الباقة'), findsOneWidget);
    expect(find.text('ترقية الباقة'), findsOneWidget);
    expect(find.text('اشتراك'), findsOneWidget);
    expect(find.text('الحالية'), findsOneWidget);
    expect(find.text('وصف الباقة الأولى'), findsOneWidget);
    expect(find.textContaining('100.00'), findsWidgets);
    final autoRenewSwitch =
        tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(autoRenewSwitch.value, isFalse);
    expect(autoRenewSwitch.onChanged, isNotNull);
    expect(autoRenewSwitch.subtitle, isNull);
  });

  testWidgets('auto renewal asks for approval and posts the approved price',
      (tester) async {
    final client = await _registerFixture();
    client.payload = _packagePayload(autoRenewalAvailable: true);
    await _pumpScreen(tester, const SellerPackageScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('خصم 100.00'), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(client.submissions, isEmpty);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تفعيل'));
    await tester.pumpAndSettle();
    expect(client.submissions, [
      {'subscription_id': 9, 'expected_price': 100.0}
    ]);
    expect(client.gets.where((uri) => uri == '/api/v3/seller/packages').length,
        2);
    expect(find.text('التجديد التلقائي'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('auto renewal is disabled when unavailable', (tester) async {
    final client = await _registerFixture();
    client.payload = _packagePayload();
    await _pumpScreen(tester, const SellerPackageScreen());
    await tester.pumpAndSettle();
    final autoRenewSwitch =
        tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(autoRenewSwitch.onChanged, isNull);
    expect(autoRenewSwitch.subtitle, isNotNull);
    expect(find.text('غير متاح حاليًا'), findsOneWidget);
  });

  testWidgets('auto renewal is disabled when the active plan price is unknown',
      (tester) async {
    final client = await _registerFixture();
    client.payload = _packagePayload(
        autoRenewalAvailable: true,
        active: const {
          'id': 9,
          'package_id': 99,
          'package_name': 'باقة قديمة',
          'paid_package_price': '150.00',
          'expires_at': '2026-12-31T00:00:00Z',
        });
    await _pumpScreen(tester, const SellerPackageScreen());
    await tester.pumpAndSettle();
    final autoRenewSwitch =
        tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(autoRenewSwitch.onChanged, isNull);
    expect(autoRenewSwitch.subtitle, isNull);
    expect(find.text('غير متاح حاليًا'), findsNothing);
    expect(find.text('اشتراك'), findsNWidgets(2));
    expect(find.text('ترقية الباقة'), findsOneWidget);
  });

  testWidgets('pending review disables plan subscriptions and marks selection',
      (tester) async {
    final client = await _registerFixture();
    client.payload = _packagePayload(
        pendingReview: true,
        active: null,
        pending: {
          'package_id': 2,
          'package_name': 'باقة معلقة',
          'status': 'pending_review'
        });
    await _pumpScreen(tester, const SellerPackageScreen());
    await tester.pumpAndSettle();
    expect(find.text('باقتك'), findsOneWidget);
    expect(find.text('غير مشترك'), findsOneWidget);
    expect(find.text('المعاملة قيد المراجعة'), findsOneWidget);
    expect(find.text('باقة معلقة'), findsOneWidget);
    expect(find.text('التجديد التلقائي'), findsNothing);
    expect(find.text('شراء مساحة إضافية'), findsNothing);
    expect(find.text('المختارة'), findsOneWidget);
    expect(find.text('اشترك الآن'), findsNWidgets(3));
    final disabledButtons = find.byWidgetPredicate(
        (widget) => widget is FilledButton && widget.onPressed == null);
    expect(disabledButtons, findsNWidgets(3));
  });

  testWidgets('load failure shows the server message and retry reloads',
      (tester) async {
    final client = await _registerFixture();
    client.failuresRemaining = 1;
    await _pumpScreen(tester, const SellerPackageScreen());
    await tester.pumpAndSettle();
    expect(find.text('تعذر تحميل الباقات'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.byType(SellerPackagePlanCard), findsNothing);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('تعذر تحميل الباقات'), findsNothing);
    expect(find.text('باقة أساسية'), findsOneWidget);
    expect(find.byType(SellerPackagePlanCard), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('buy extra space opens the extra ads screen and reloads on return',
      (tester) async {
    final client = await _registerFixture();
    client.payload = _packagePayload();
    await _pumpScreen(tester, const SellerPackageScreen());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('شراء مساحة إضافية'));
    await tester.tap(find.text('شراء مساحة إضافية'));
    await tester.pumpAndSettle();
    expect(find.byType(SellerExtraAdsScreen), findsOneWidget);
    expect(client.gets, contains('/api/v3/seller/packages/extra-ads'));
    Navigator.of(tester.element(find.byType(SellerExtraAdsScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(SellerExtraAdsScreen), findsNothing);
    expect(client.gets.where((uri) => uri == '/api/v3/seller/packages').length,
        2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('package plan card switches action labels, durations and locale',
      (tester) async {
    var subscribed = 0;
    SellerPackagePlan plan(String unit, {int value = 30}) =>
        SellerPackagePlan.fromJson({
          'id': 4,
          'name': 'خطة',
          'description': 'شرح الخطة',
          'package_price': 250,
          'product_limit': 8,
          'duration_unit': unit,
          'duration_value': value,
        });
    Future<void> pumpCard(Widget card, {String code = 'ar'}) =>
        _pumpScreen(tester, Scaffold(body: card), code: code);
    await pumpCard(SellerPackagePlanCard(
        plan: plan('days'),
        current: true,
        color: const Color(0xFF0288D1),
        icon: Icons.star_outline_rounded,
        onSubscribe: () => subscribed++));
    await tester.pump();
    expect(find.text('خطة'), findsOneWidget);
    expect(find.text('الحالية'), findsOneWidget);
    expect(find.text('30 يوم'), findsOneWidget);
    expect(find.text('8 إعلانات'), findsOneWidget);
    expect(find.text('شرح الخطة'), findsOneWidget);
    expect(find.text('تجديد الباقة'), findsOneWidget);
    await tester.tap(find.text('تجديد الباقة'));
    expect(subscribed, 1);

    await pumpCard(SellerPackagePlanCard(
        plan: plan('months', value: 2), activePrice: 500));
    await tester.pump();
    expect(find.text('2 شهر'), findsOneWidget);
    expect(find.text('اشتراك'), findsOneWidget);

    await pumpCard(SellerPackagePlanCard(
        plan: plan('years', value: 1),
        selected: true,
        activePrice: 100));
    await tester.pump();
    expect(find.text('1 سنة'), findsOneWidget);
    expect(find.text('المختارة'), findsOneWidget);
    expect(find.text('ترقية الباقة'), findsOneWidget);

    await pumpCard(SellerPackagePlanCard(
        plan: plan('lifetime', value: 0), activePrice: null));
    await tester.pump();
    expect(find.text('مدى الحياة'), findsOneWidget);
    expect(find.text('اشترك الآن'), findsOneWidget);

    await pumpCard(
        SellerPackagePlanCard(
            plan: plan('days'),
            current: true,
            onSubscribe: null),
        code: 'en');
    await tester.pump();
    expect(find.text('Renew'), findsOneWidget);
    expect(find.text('Current'), findsOneWidget);
    expect(find.text('30 days'), findsOneWidget);
    expect(find.text('8 ads'), findsOneWidget);
    final disabled = find.byWidgetPredicate(
        (widget) => widget is FilledButton && widget.onPressed == null);
    expect(disabled, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
