import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/seller_package/widgets/saved_advertisement_tile.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';
import 'seller_order_phase3_widget_test.dart' show FinanceSplashFake, LoadedLocale;
import 'vendor_finance_widget_test.dart' show FinanceApiFixture;

class WidgetsFixture extends FinanceApiFixture {
  WidgetsFixture(super.prefs);
  final List<String> gets = [];
  String? detailsMessage;
  Completer<Response>? pendingDetails;

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    gets.add(uri);
    if (pendingDetails != null && uri.startsWith('/api/v3/seller/products/details/')) {
      return pendingDetails!.future;
    }
    if (detailsMessage != null) {
      throw DioException(
          requestOptions: RequestOptions(path: uri),
          response: Response(
              requestOptions: RequestOptions(path: uri),
              statusCode: 422,
              data: {'message': detailsMessage}));
    }
    return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: {
          'id': 5,
          'name': 'إعلان ظاهر',
          'added_by': 'seller',
          'user_id': 7,
          'unit_price': 125.5,
          'purchase_price': 100,
          'discount': 0,
          'thumbnail': null,
          'current_stock': 3,
          'request_status': 1,
          'status': 1,
        });
  }
}

Future<WidgetsFixture> _registerFixture() async {
  SharedPreferences.setMockInitialValues({});
  final fixture = WidgetsFixture(await SharedPreferences.getInstance());
  di.sl.registerSingleton<DioClient>(fixture);
  addTearDown(() => di.sl.unregister<DioClient>());
  return fixture;
}

Future<void> _pumpHome(WidgetTester tester, Widget home,
    {String code = 'ar', bool withSplash = true}) async {
  final locale = AppLocalization(Locale(code));
  await tester.runAsync(() async {
    await locale.load();
  });
  final splash = FinanceSplashFake();
  final theme = ThemeController(sharedPreferences: null);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  final providers = <ChangeNotifierProvider<ChangeNotifier>>[
    ChangeNotifierProvider<ThemeController>.value(value: theme),
    if (withSplash)
      ChangeNotifierProvider<SplashController>.value(value: splash),
  ];
  await tester.pumpWidget(MultiProvider(
      providers: providers,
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
  testWidgets('saved advertisement tile shows visible ad metadata and edit icon',
      (tester) async {
    final client = await _registerFixture();
    client.detailsMessage = 'تعذر فتح المنتج';
    var returned = 0;
    await _pumpHome(
        tester,
        Scaffold(
            body: SavedAdvertisementTile(
                data: {
                  'id': 5,
                  'name': 'إعلان ظاهر',
                  'unit_price': '125.50',
                  'product_view_count': 8,
                  'thumbnail_url': null,
                  'vendor_workspace': {
                    'advertising_visible': true,
                    'legacy_exempt': false
                  },
                },
                onReturn: () => returned++)));
    expect(find.text('إعلان ظاهر'), findsOneWidget);
    expect(find.text('125.50ج.م · 8 مشاهدة'), findsOneWidget);
    expect(find.text('مخفي عن العملاء'), findsNothing);
    expect(find.text('إعلان قديم مستثنى'), findsNothing);
    expect(find.byTooltip('تعديل'), findsOneWidget);
    await tester.tap(find.byTooltip('تعديل'));
    await tester.pumpAndSettle();
    expect(client.gets, ['/api/v3/seller/products/details/5']);
    expect(find.text('تعذر فتح المنتج'), findsOneWidget);
    expect(returned, 0);
    await tester.tap(find.text('إعلان ظاهر'));
    await tester.pumpAndSettle();
    expect(client.gets, [
      '/api/v3/seller/products/details/5',
      '/api/v3/seller/products/details/5'
    ]);
    expect(returned, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved advertisement tile marks hidden and legacy exempt ads',
      (tester) async {
    await _registerFixture();
    await _pumpHome(
        tester,
        Scaffold(
            body: SavedAdvertisementTile(
                data: {
                  'id': 6,
                  'name': 'إعلان مخفي',
                  'unit_price': '40',
                  'product_view_count': null,
                  'thumbnail_url': null,
                  'vendor_workspace': {
                    'advertising_visible': false,
                    'legacy_exempt': true
                  },
                },
                onReturn: () {})));
    expect(find.text('إعلان مخفي'), findsOneWidget);
    expect(find.text('40.00ج.م · 0 مشاهدة'), findsOneWidget);
    expect(find.text('مخفي عن العملاء'), findsOneWidget);
    expect(find.text('إعلان قديم مستثنى'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('openSavedAdvertisement stops when the context is unmounted',
      (tester) async {
    final client = await _registerFixture();
    final pending = Completer<Response>();
    client.pendingDetails = pending;
    BuildContext? captured;
    await _pumpHome(
        tester,
        Builder(builder: (context) {
          captured = context;
          return const SizedBox();
        }));
    final future = openSavedAdvertisement(captured!, {'id': 5});
    await tester.pumpWidget(const SizedBox());
    pending.complete(Response(
        requestOptions: RequestOptions(path: '/api/v3/seller/products/details/5'),
        statusCode: 200,
        data: {
          'id': 5,
          'name': 'إعلان ظاهر',
          'added_by': 'seller',
          'user_id': 7,
          'unit_price': 125.5,
          'purchase_price': 100,
          'discount': 0,
          'current_stock': 3,
        }));
    await future;
    expect(tester.takeException(), isNull);
  });

  testWidgets('vendor product views shows administrative additions only when present',
      (tester) async {
    await _pumpHome(
        tester,
        const Scaffold(
            body: Column(children: [
          VendorProductViews(
              data: {
                'product_view_count': 12,
                'administrative_view_additions': '3'
              }),
          VendorProductViews(data: {'product_view_count': 4}),
        ])));
    expect(find.text('عدد المشاهدات: 12'), findsOneWidget);
    expect(find.text('منها إضافات إدارية: 3'), findsOneWidget);
    expect(find.text('عدد المشاهدات: 4'), findsOneWidget);
    expect(find.textContaining('منها إضافات إدارية'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('vendor product views uses English labels', (tester) async {
    await _pumpHome(
        tester,
        const Scaffold(
            body: VendorProductViews(data: {
          'product_view_count': 7,
          'administrative_view_additions': 2
        })),
        code: 'en');
    expect(find.text('View count: 7'), findsOneWidget);
    expect(find.text('Including administrative additions: 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
