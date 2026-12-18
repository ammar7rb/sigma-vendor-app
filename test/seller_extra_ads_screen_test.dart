import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/seller_package/domain/models/seller_package_overview_model.dart';
import 'package:sixvalley_vendor_app/features/seller_package/screens/seller_extra_ads_screen.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';
import 'seller_order_phase3_widget_test.dart' show FinanceSplashFake, LoadedLocale;
import 'vendor_finance_widget_test.dart' show FinanceApiFixture;

Map<String, dynamic> _purchase({
  required String reference,
  String status = 'pending_review',
  String expiresAt = '2026-11-14',
  String? reviewNote,
  int quantity = 1,
  String total = '200.00',
}) =>
    {
      'admin_reference': reference,
      'quantity': quantity,
      'unit_price': '200.00',
      'total_price': total,
      'status': status,
      'expires_at': expiresAt,
      'review_note': reviewNote,
    };

class ExtraAdsFixture extends FinanceApiFixture {
  ExtraAdsFixture(super.prefs);
  final List<String> gets = [];
  final List<String> postUris = [];
  final List<dynamic> posts = [];
  int failuresRemaining = 0;
  String failureMessage = 'تعذر تحميل الإضافات';
  Map<String, dynamic> settings = {
    'enabled': true,
    'unit_price': '200.00',
    'max_slots': 5
  };
  Map<String, dynamic> firstPage = {
    'data': [
      _purchase(
          reference: 'VAD-PAID', status: 'paid', expiresAt: '2099-01-01'),
      _purchase(
          reference: 'VAD-EXPIRED', status: 'paid', expiresAt: '2020-01-01'),
      _purchase(
          reference: 'VAD-MANUAL',
          status: 'manual_settlement',
          reviewNote: 'تسوية يدوية مطلوبة',
          quantity: 2,
          total: '400.00'),
      _purchase(reference: 'VAD-REJECTED', status: 'payment_rejected'),
      _purchase(reference: 'VAD-PENDING'),
    ],
    'next_page_url': null,
  };
  Map<String, dynamic> secondPage = {
    'data': [
      _purchase(
          reference: 'VAD-PAGE-2', status: 'paid', expiresAt: '2099-01-01'),
    ],
    'next_page_url': null,
  };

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
    if (uri == '/api/v3/seller/packages/extra-ads') {
      return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {'settings': settings, 'purchases': firstPage});
    }
    if (uri == '/api/v3/seller/packages/extra-ads?page=2') {
      return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {'settings': settings, 'purchases': secondPage});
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
    posts.add(data);
    return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: {
          'purchase': {'status': 'paid'}
        });
  }
}

Future<ExtraAdsFixture> _registerFixture() async {
  SharedPreferences.setMockInitialValues({});
  final fixture = ExtraAdsFixture(await SharedPreferences.getInstance());
  di.sl.registerSingleton<DioClient>(fixture);
  addTearDown(() => di.sl.unregister<DioClient>());
  return fixture;
}

Future<void> _pumpExtraAds(
    WidgetTester tester, ExtraAdsFixture? _,
    {Map<String, dynamic>? subscription = const {
      'id': 1,
      'expires_at': '2026-11-14'
    },
    List<Map<String, dynamic>> offlineMethods = const []}) async {
  final locale = AppLocalization(const Locale('ar'));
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
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: [
            LoadedLocale(locale),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: SellerExtraAdsScreen(
              subscription: subscription,
              overview: SellerPackageOverviewModel.fromJson({
                'packages': [],
                'subscription': {},
                'offline_payment_methods': offlineMethods,
              })))));
}

void main() {
  testWidgets('extra ads screen lists statuses and validates and submits wallet purchase',
      (tester) async {
    final client = await _registerFixture();
    await _pumpExtraAds(tester, client);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('المساحات الإضافية'), findsOneWidget);
    expect(find.text('إضافات للدورة الحالية'), findsOneWidget);
    expect(find.textContaining('سعر ثابت ونهائي للمساحة'), findsOneWidget);
    expect(find.text('سعر المساحة: 200.00ج.م'), findsOneWidget);
    expect(find.text('النهاية: 2026-11-14'), findsWidgets);
    expect(find.text('الإجمالي النهائي: 200.00ج.م'), findsOneWidget);
    expect(find.text('طريقة الدفع'), findsOneWidget);
    expect(find.text('رصيد المدفوعات'), findsOneWidget);
    expect(find.text('شراء من رصيد المدفوعات'), findsOneWidget);
    expect(find.text('VAD-PAID'), findsOneWidget);
    expect(find.text('VAD-EXPIRED'), findsOneWidget);
    expect(find.text('VAD-MANUAL'), findsOneWidget);
    expect(find.text('VAD-REJECTED'), findsOneWidget);
    expect(find.text('VAD-PENDING'), findsOneWidget);
    expect(find.text('مدفوعة'), findsOneWidget);
    expect(find.text('منتهية'), findsOneWidget);
    expect(find.text('معلقة لتسوية يدوية'), findsOneWidget);
    expect(find.text('التحويل غير مؤكد'), findsOneWidget);
    expect(find.text('بانتظار تأكيد التحويل'), findsOneWidget);
    expect(find.text('1 × 200.00 EGP — 200.00 EGP'), findsNWidgets(4));
    expect(find.text('2 × 200.00 EGP — 400.00 EGP'), findsOneWidget);
    expect(find.text('تسوية يدوية مطلوبة'), findsOneWidget);

    final quantityField = find.byType(TextFormField).first;
    await tester.enterText(quantityField, '0');
    await tester.pump();
    await tester.ensureVisible(find.text('شراء من رصيد المدفوعات'));
    await tester.tap(find.text('شراء من رصيد المدفوعات'));
    await tester.pump();
    expect(find.text('أدخل عددًا ضمن الحد المسموح.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(client.posts, isEmpty);

    await tester.enterText(quantityField, '6');
    await tester.tap(find.text('شراء من رصيد المدفوعات'));
    await tester.pump();
    expect(find.text('أدخل عددًا ضمن الحد المسموح.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);

    await tester.enterText(quantityField, '3');
    await tester.pump();
    expect(find.text('الإجمالي النهائي: 600.00ج.م'), findsOneWidget);
    await tester.tap(find.text('شراء من رصيد المدفوعات'));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد شراء الإضافات'), findsOneWidget);
    final dialog = find.byType(AlertDialog);
    expect(find.descendant(of: dialog, matching: find.textContaining('العدد: 3')),
        findsOneWidget);
    expect(
        find.descendant(
            of: dialog,
            matching: find.textContaining('الإجمالي النهائي: 600.00ج.م')),
        findsOneWidget);
    expect(
        find.descendant(
            of: dialog,
            matching: find.textContaining('تنتهي مع الاشتراك: 2026-11-14')),
        findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(client.posts, isEmpty);

    await tester.tap(find.text('شراء من رصيد المدفوعات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(client.postUris, ['/api/v3/seller/packages/extra-ads']);
    final submission = client.posts.single as Map;
    expect(submission['subscription_id'], 1);
    expect(submission['quantity'], 3);
    expect(submission['expected_unit_price'], '200.00');
    expect(submission['payment_method'], 'operating_balance');
    expect(
        RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')
            .hasMatch('${submission['request_key']}'),
        isTrue);
    expect(find.text('تم تسجيل طلبك. تابع حالته في السجل.'), findsOneWidget);
    expect(
        client.gets
            .where((uri) => uri == '/api/v3/seller/packages/extra-ads')
            .length,
        2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('extra ads purchases paginate with the authenticated path and query',
      (tester) async {
    final client = await _registerFixture();
    client.firstPage = {...client.firstPage, 'next_page_url': 'https://api.example.com/api/v3/seller/packages/extra-ads?page=2'};
    await _pumpExtraAds(tester, client);
    await tester.pumpAndSettle();
    expect(find.text('VAD-PAGE-2'), findsNothing);
    await tester.ensureVisible(find.text('عرض المزيد'));
    await tester.tap(find.text('عرض المزيد'));
    await tester.pumpAndSettle();
    expect(client.gets.last, '/api/v3/seller/packages/extra-ads?page=2');
    expect(find.text('VAD-PAGE-2'), findsOneWidget);
    expect(find.text('VAD-PAID'), findsOneWidget);
    expect(find.text('عرض المزيد'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('extra ads require an active subscription', (tester) async {
    final client = await _registerFixture();
    client.firstPage = {...client.firstPage, 'data': [], 'next_page_url': null};
    await _pumpExtraAds(tester, client, subscription: null);
    await tester.pumpAndSettle();
    expect(find.text('يلزم اشتراك سارٍ وتفعيل الإدارة لسعر الإضافات.'),
        findsOneWidget);
    expect(find.text('شراء من رصيد المدفوعات'), findsNothing);
    expect(find.text('مشترياتي الإضافية'), findsOneWidget);
    expect(find.text('لا توجد مشتريات إضافية.'), findsOneWidget);
  });

  testWidgets('extra ads show load errors and refresh', (tester) async {
    final client = await _registerFixture();
    client.failuresRemaining = 1;
    await _pumpExtraAds(tester, client);
    await tester.pumpAndSettle();
    expect(find.text('تعذر تحميل الإضافات'), findsOneWidget);
    expect(find.text('تحديث'), findsOneWidget);
    await tester.ensureVisible(find.text('تحديث'));
    await tester.tap(find.text('تحديث'));
    await tester.pumpAndSettle();
    expect(find.text('تعذر تحميل الإضافات'), findsNothing);
    expect(find.text('شراء من رصيد المدفوعات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('choosing an offline method rebuilds fields and rotates request key',
      (tester) async {
    final client = await _registerFixture();
    await _pumpExtraAds(tester, client);
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(SellerExtraAdsScreen));
    final initialKey = state.requestKey as String;
    final method = SellerOfflinePaymentMethod(
      id: 0,
      methodName: 'محفظة',
      paymentChannel: 'wallet',
      methodFields: const [],
      methodInformations: [
        SellerOfflineMethodField(
            inputName: 'payment_screenshot',
            inputData: '',
            placeholder: '',
            isRequired: false),
        SellerOfflineMethodField(
            inputName: 'transfer_reference',
            inputData: '',
            placeholder: '',
            isRequired: false),
        SellerOfflineMethodField(
            inputName: 'transaction_id',
            inputData: '',
            placeholder: '',
            isRequired: true),
        SellerOfflineMethodField(
            inputName: 'wallet_number',
            inputData: '',
            placeholder: 'رقم المحفظة',
            isRequired: true),
        SellerOfflineMethodField(
            inputName: 'customer_note',
            inputData: '',
            placeholder: 'ملاحظة العميل',
            isRequired: false),
      ],
    );
    state.choose(method);
    await tester.pump();
    expect((state.fields as Map).keys.toSet(),
        {'wallet_number', 'customer_note'});
    expect(state.method, same(method));
    expect(state.proof, isNull);
    expect(state.requestKey, isNot(initialKey));
    final controllers = (state.fields as Map)
        .values
        .cast<TextEditingController>()
        .toList();
    final selectedKey = state.requestKey;
    state.choose(null);
    expect(state.fields as Map, isEmpty);
    expect(state.method, isNull);
    expect(state.requestKey, isNot(selectedKey));
    for (final controller in controllers) {
      expect(() => controller.addListener(() {}), throwsFlutterError);
    }
    await tester.pump();
    expect(find.text('إرسال التحويل للمراجعة'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline purchase validates fields and posts the payment proof',
      (tester) async {
    final client = await _registerFixture();
    await _pumpExtraAds(tester, client);
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(SellerExtraAdsScreen));
    final method = SellerOfflinePaymentMethod(
      id: 0,
      methodName: 'محفظة',
      paymentChannel: 'wallet',
      methodFields: [
        SellerOfflineMethodField(
            inputName: 'wallet_number',
            inputData: '01000000000',
            placeholder: '',
            isRequired: false),
      ],
      methodInformations: [
        SellerOfflineMethodField(
            inputName: 'payment_screenshot',
            inputData: '',
            placeholder: '',
            isRequired: false),
        SellerOfflineMethodField(
            inputName: 'transfer_reference',
            inputData: '',
            placeholder: '',
            isRequired: false),
        SellerOfflineMethodField(
            inputName: 'wallet_number',
            inputData: '',
            placeholder: 'رقم المحفظة',
            isRequired: true),
        SellerOfflineMethodField(
            inputName: 'customer_note',
            inputData: '',
            placeholder: 'ملاحظة العميل',
            isRequired: false),
      ],
    );
    state.choose(method);
    await tester.pump();
    expect(find.text('01000000000'), findsOneWidget);
    expect(find.text('إرسال التحويل للمراجعة'), findsOneWidget);
    expect(find.text('إرفاق إثبات التحويل'), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(5));
    await tester.tap(find.text('إرسال التحويل للمراجعة'));
    await tester.pump();
    expect(find.text('أدخل رقم التحويل.'), findsOneWidget);
    expect(find.text('هذا الحقل مطلوب.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(client.posts, isEmpty);

    await tester.enterText(fields.at(0), '2');
    await tester.enterText(fields.at(1), ' TRX-99 ');
    await tester.enterText(fields.at(2), ' 010555 ');
    await tester.enterText(fields.at(3), 'ملاحظة');
    await tester.enterText(fields.at(4), 'note text');
    await tester.pump();
    await tester.ensureVisible(find.text('إرسال التحويل للمراجعة'));
    await tester.tap(find.text('إرسال التحويل للمراجعة'));
    await tester.pump();
    expect(find.text('أرفق إثبات التحويل.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(client.posts, isEmpty);

    state.proof = XFile.fromData(Uint8List.fromList([1, 2, 3]),
        path: 'proof.png', name: 'proof.png');
    state.setState(() {});
    await tester.pump();
    expect(find.text('proof.png'), findsOneWidget);
    await tester.tap(find.text('إرسال التحويل للمراجعة'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    expect(find.descendant(of: dialog, matching: find.textContaining('العدد: 2')),
        findsOneWidget);
    expect(
        find.descendant(
            of: dialog,
            matching: find.textContaining('الإجمالي النهائي: 400.00ج.م')),
        findsOneWidget);
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(client.postUris, ['/api/v3/seller/packages/extra-ads']);
    final body = client.posts.single as FormData;
    final sent = Map.fromEntries(body.fields);
    expect(sent['subscription_id'], '1');
    expect(sent['quantity'], '2');
    expect(sent['expected_unit_price'], '200.00');
    expect(sent['payment_method'], 'offline_payment');
    expect(sent['method_id'], '0');
    expect(sent['transfer_reference'], 'TRX-99');
    expect(sent['payment_note'], 'note text');
    expect(sent['method_information[wallet_number]'], '010555');
    expect(sent['method_information[customer_note]'], 'ملاحظة');
    expect(body.files.single.key, 'payment_proof');
    expect(body.files.single.value.filename, 'proof.png');
    expect(find.text('تم تسجيل طلبك. تابع حالته في السجل.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('extra ads screen disposes dynamic payment field controllers',
      (tester) async {
    final client = await _registerFixture();
    await _pumpExtraAds(tester, client);
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(SellerExtraAdsScreen));
    final method = SellerOfflinePaymentMethod(
      id: 0,
      methodName: 'محفظة',
      paymentChannel: 'wallet',
      methodFields: const [],
      methodInformations: [
        SellerOfflineMethodField(
            inputName: 'wallet_number',
            inputData: '',
            placeholder: '',
            isRequired: true),
        SellerOfflineMethodField(
            inputName: 'customer_note',
            inputData: '',
            placeholder: '',
            isRequired: false),
      ],
    );
    state.choose(method);
    final controllers = (state.fields as Map)
        .values
        .cast<TextEditingController>()
        .toList();
    expect(controllers, hasLength(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    for (final controller in controllers) {
      expect(() => controller.addListener(() {}), throwsFlutterError);
    }
  });
}
