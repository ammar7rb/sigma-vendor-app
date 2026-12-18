import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/vendor_invoices_screen.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show FinanceSplashFake;

class _Labels extends AppLocalization {
  _Labels(super.locale);
  @override
  String? translate(String? key) => key;
}

class _LabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_Labels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _InvoicesApi extends DioClient {
  _InvoicesApi(SharedPreferences prefs)
      : super('https://fixture.invalid', Dio(),
            loggingInterceptor: LoggingInterceptor(), sharedPreferences: prefs);
  Map<String, dynamic> data = const {};
  int failuresRemaining = 0;
  final List<Map<String, dynamic>> calls = [];

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    calls.add({
      'uri': uri,
      if (queryParameters != null) ...queryParameters,
    });
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw DioException(
        requestOptions: RequestOptions(path: uri),
        response: Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 422,
          data: {'message': 'تعذر تحميل الفواتير'},
        ),
      );
    }
    return Response(
      requestOptions: RequestOptions(path: uri),
      statusCode: 200,
      data: data,
    );
  }
}

Map<String, dynamic> _invoicesData({
  Map<String, dynamic>? summary,
  int lastPage = 1,
  List<Map<String, dynamic>>? rows,
}) =>
    {
      'summary': summary ??
          {
            'total_receivables': 160,
            'settled_total': 90,
            'next_due_at': '2027-01-05',
            'next_due_amount': 40,
          },
      'records': {
        'last_page': lastPage,
        'data': rows ?? const [],
      },
    };

Future<_InvoicesApi> _pump(WidgetTester tester, Map<String, dynamic> data,
    {int failuresRemaining = 0}) async {
  await tester.binding.setSurfaceSize(const Size(820, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final api = _InvoicesApi(await SharedPreferences.getInstance())
    ..data = data
    ..failuresRemaining = failuresRemaining;
  di.sl.registerSingleton<DioClient>(api);
  addTearDown(() => di.sl.unregister<DioClient>());
  final splash = FinanceSplashFake();
  final theme = ThemeController(sharedPreferences: null);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
    ],
    child: MaterialApp(
      theme: light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const VendorInvoicesScreen(),
    ),
  ));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('renders summaries, invoice states, rates, locked card and pager',
      (tester) async {
    final api = await _pump(
      tester,
      _invoicesData(lastPage: 2, rows: [
        {
          'invoice_number': 'IV-1',
          'receivable': 100,
          'order_total': 120,
          'company_share': 20,
          'company_rate': 12.5,
          'status': 'released',
          'due_at': '2026-12-20',
          'order_reference': '55',
          'locked': false,
        },
        {
          'invoice_number': 'IV-2',
          'receivable': 65,
          'order_total': 60,
          'company_rate': 'bad',
          'status': 'held',
          'locked': false,
        },
        {
          'locked': true,
          'order_number_suffix': '014',
          'order_amount': 95,
          'order_reference': 'private',
        },
      ]),
    );

    expect(tester.takeException(), isNull);
    expect(api.calls.single, {'uri': '/api/v3/seller/invoices', 'page': 1});
    expect(find.text('vendor_invoices'), findsOneWidget);
    expect(find.text('المستحقات المعلقة'), findsOneWidget);
    expect(find.text('تمت تسويتها'), findsOneWidget);
    expect(find.text('160.00ج.م'), findsOneWidget);
    expect(find.text('90.00ج.م'), findsOneWidget);
    expect(find.textContaining('nearest_entitlement_date'), findsOneWidget);
    expect(find.text('40.00ج.م'), findsOneWidget);

    expect(find.text('فاتورة IV-1'), findsOneWidget);
    expect(find.text('فاتورة IV-2'), findsOneWidget);
    expect(find.text('صافي مستحقك'), findsNWidgets(2));
    expect(find.text('100.00ج.م'), findsOneWidget);
    expect(find.text('65.00ج.م'), findsOneWidget);
    expect(find.text('تمت التسوية'), findsOneWidget);
    expect(find.text('قيد الاستحقاق'), findsOneWidget);
    expect(find.text('حصة الشركة'), findsOneWidget);
    final expectedRate = NumberFormat('0.###%', 'ar').format(12.5 / 100);
    expect(find.text('20.00ج.م · $expectedRate'), findsOneWidget);
    expect(find.text('120.00ج.م'), findsOneWidget);
    expect(find.text('view_order'), findsNWidgets(2));
    expect(find.text('عرض الفاتورة PDF'), findsOneWidget);

    expect(find.textContaining('•••014'), findsOneWidget);
    expect(find.text('vendor_order_waiting_for_administrative_release'),
        findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.text('95.00ج.م'), findsOneWidget);

    expect(find.text('1 / 2'), findsOneWidget);
    expect(
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'previous'))
            .onPressed,
        isNull);
    expect(
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'next'))
            .onPressed,
        isNotNull);

    await tester.tap(find.widgetWithText(TextButton, 'next'));
    await tester.pumpAndSettle();
    expect(api.calls.length, 2);
    expect(api.calls.last, {'uri': '/api/v3/seller/invoices', 'page': 2});
    expect(find.text('2 / 2'), findsOneWidget);
    expect(
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'previous'))
            .onPressed,
        isNotNull);
    expect(
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'next'))
            .onPressed,
        isNull);
  });

  testWidgets('shows empty invoices state without due block', (tester) async {
    await _pump(
      tester,
      _invoicesData(
        summary: {'total_receivables': 0, 'settled_total': 0},
        rows: [],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('مافيش فواتير لسه'), findsOneWidget);
    expect(find.textContaining('nearest_entitlement_date'), findsNothing);
    expect(find.text('عرض الفاتورة PDF'), findsNothing);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('shows server error then recovers on retry', (tester) async {
    final api = await _pump(
      tester,
      _invoicesData(rows: [
        {
          'invoice_number': 'IV-9',
          'receivable': 10,
          'status': 'settled',
          'locked': false,
        },
      ]),
      failuresRemaining: 1,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('تعذر تحميل الفواتير'), findsOneWidget);
    expect(find.text('retry'), findsOneWidget);
    expect(find.text('IV-9'), findsNothing);

    await tester.tap(find.text('retry'));
    await tester.pumpAndSettle();

    expect(api.calls.length, 2);
    expect(find.text('تعذر تحميل الفواتير'), findsNothing);
    expect(find.text('فاتورة IV-9'), findsOneWidget);
    expect(find.text('تمت التسوية'), findsOneWidget);
  });
}
