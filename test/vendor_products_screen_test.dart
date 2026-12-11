import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_tint_block.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/product/screens/vendor_products_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/vendor_invoices_screen.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart'
    show FinanceSplashFake, LoadedLocale;

class _Api extends DioClient {
  final List<String> requests = [];
  bool slotsFail = false;
  _Api(SharedPreferences prefs)
      : super('https://fixture.invalid', Dio(),
            loggingInterceptor: LoggingInterceptor(), sharedPreferences: prefs);

  Response _ok(String uri, Object data) => Response(
      requestOptions: RequestOptions(path: uri), statusCode: 200, data: data);

  Map<String, dynamic> _product(int id, String name) => {
        'id': id,
        'name': name,
        'unit_price': 145,
        'purchase_price': 0,
        'discount': 0,
        // The vendor workspace sends these JSON columns as encoded text.
        'digital_product_file_types': '[]',
        'digital_product_extensions': '[]',
        'current_stock': 15,
        'status': 1,
        'request_status': 1,
        'vendor_workspace': {'private_reference': id},
      };

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    requests.add('GET $uri ${queryParameters?['search'] ?? ''}'.trim());
    if (uri.endsWith('/all-products')) {
      final all = [_product(11, 'منتج في مساحة'), _product(12, 'منتج محفوظ')];
      return _ok(uri, {'total_size': all.length, 'products': all});
    }
    if (uri.endsWith('/packages/slots')) {
      if (slotsFail) throw DioException(requestOptions: RequestOptions());
      return _ok(uri, {
        'slots': [
          {
            'capacity_status': 'occupied',
            'product': {'id': 11}
          },
          {'capacity_status': 'available', 'product': null},
        ]
      });
    }
    if (uri.endsWith('/invoices')) {
      return _ok(uri, {
        'summary': {'total_receivables': 160},
        'records': {
          'last_page': 1,
          'data': [
            {
              'invoice_number': 'IV100013',
              'receivable': 160,
              'order_total': 160,
              'status': 'held',
              'order_reference': '100013',
              'locked': false,
            },
            {
              'locked': true,
              'order_number_suffix': '014',
              'order_amount': 90,
              'order_reference': 'private-order-reference',
            },
          ],
        },
      });
    }
    // The invoice document: fail so the viewer shows its retry state.
    throw DioException(requestOptions: RequestOptions(path: uri));
  }

  @override
  Future<Response> delete(String uri,
      {data,
      Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken}) async {
    requests.add('DELETE $uri');
    return _ok(uri, {});
  }
}

class _Profile extends ChangeNotifier implements ProfileController {
  @override
  int? get userId => 102;
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

Future<_Api> _pump(WidgetTester tester, Widget screen,
    {bool slotsFail = false}) async {
  SharedPreferences.setMockInitialValues({});
  final api = _Api(await SharedPreferences.getInstance())
    ..slotsFail = slotsFail;
  di.sl.registerSingleton<DioClient>(api);
  addTearDown(() => di.sl.unregister<DioClient>());
  final splash = FinanceSplashFake();
  final theme = ThemeController(sharedPreferences: null);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  await tester.binding.setSurfaceSize(const Size(360, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final locale = AppLocalization(const Locale('ar'));
  await tester.runAsync(locale.load);
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
        ChangeNotifierProvider<ProfileController>.value(value: _Profile()),
      ],
      child: MaterialApp(
          theme: light,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: [
            LoadedLocale(locale),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate
          ],
          home: screen)));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('products show their advertising space state, search and delete',
      (tester) async {
    final api = await _pump(tester, const VendorProductsScreen());
    expect(tester.takeException(), isNull);
    expect(find.text('في مساحة'), findsOneWidget);
    expect(find.text('خارج المساحات'), findsOneWidget);
    expect(find.text('AD-11'), findsOneWidget);
    expect(find.text('إضافة منتج'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'محفوظ');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(api.requests,
        contains('GET /api/v3/seller/products/102/all-products محفوظ'));

    await tester.tap(find.byIcon(Icons.more_horiz).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuItem<String>).last);
    await tester.pumpAndSettle();
    final loads = api.requests.where((r) => r.contains('all-products')).length;
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    await tester.pumpAndSettle();
    expect(api.requests, contains('DELETE /api/v3/seller/products/delete/11'));
    expect(api.requests.where((r) => r.contains('all-products')).length,
        loads + 1);
  });

  testWidgets('space state is hidden when spaces cannot be read',
      (tester) async {
    await _pump(tester, const VendorProductsScreen(), slotsFail: true);
    expect(tester.takeException(), isNull);
    expect(find.text('AD-11'), findsOneWidget);
    expect(find.text('في مساحة'), findsNothing);
    expect(find.text('خارج المساحات'), findsNothing);
  });

  testWidgets('only a released invoice offers its PDF', (tester) async {
    final api = await _pump(tester, const VendorInvoicesScreen());
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('عرض الفاتورة PDF'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('عرض الفاتورة PDF'), findsOneWidget);
    await tester.tap(find.text('عرض الفاتورة PDF'));
    await tester.pumpAndSettle();
    expect(api.requests,
        contains('GET /api/v3/seller/invoices/100013/document'));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    Navigator.of(tester.element(find.byType(TextButton).first)).pop();
    await tester.pumpAndSettle();
    // The locked order is listed without a second document button.
    await tester.scrollUntilVisible(find.textContaining('•••014'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(
        find.descendant(
            of: find.ancestor(
                of: find.textContaining('•••014'),
                matching: find.byType(VendorTintCard)),
            matching: find.byIcon(Icons.picture_as_pdf_outlined)),
        findsNothing);
  });
}
