import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_withdrawal_methods_screen.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _WithdrawalApi extends DioClient {
  _WithdrawalApi(SharedPreferences prefs)
      : super('https://fixture.invalid', Dio(),
            loggingInterceptor: LoggingInterceptor(), sharedPreferences: prefs);
  final List<String> calls = [];
  final List<Object?> bodies = [];
  Map<String, Object?>? saveErrors;
  String? disableMessage;
  bool failDisable = false;

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    calls.add('GET $uri');
    if (uri == '/api/v3/seller/withdrawal-methods') {
      return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: {
            'methods': [
              {
                'id': 10,
                'method_name': 'My InstaPay',
                'withdraw_method_id': 1,
                'approval_status': 'approved',
                'is_active': true,
                'method_info': {'phone': '0100'},
              },
              {
                'id': 11,
                'method_name': 'Old Bank',
                'withdraw_method_id': 2,
                'approval_status': 'rejected',
                'is_active': false,
                'approval_reason': 'Invalid data',
              },
            ],
            'definitions': [
              {
                'id': 1,
                'method_name': 'InstaPay',
                'method_fields': [
                  {'input_name': 'phone', 'is_required': true},
                  {'input_name': 'note', 'is_required': false},
                ],
              },
              {'id': 2, 'method_name': 'Bank', 'method_fields': []},
            ],
          });
    }
    return Response(
        requestOptions: RequestOptions(path: uri), statusCode: 404, data: {});
  }

  @override
  Future<Response> post(String uri,
      {data,
      Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onSendProgress,
      ProgressCallback? onReceiveProgress}) async {
    calls.add('POST $uri');
    bodies.add(data);
    if (uri == '/api/v3/seller/withdrawal-methods' && saveErrors != null) {
      throw DioException(
          requestOptions: RequestOptions(path: uri),
          response: Response(
              requestOptions: RequestOptions(path: uri),
              statusCode: 422,
              data: {'errors': saveErrors}));
    }
    if (uri.endsWith('/disable') && (failDisable || disableMessage != null)) {
      throw DioException(
          requestOptions: RequestOptions(path: uri),
          response: Response(
              requestOptions: RequestOptions(path: uri),
              statusCode: 422,
              data: {
                if (disableMessage != null) 'message': disableMessage,
              }));
    }
    return Response(
        requestOptions: RequestOptions(path: uri), statusCode: 200, data: {});
  }
}

class _Host {
  late final _WithdrawalApi api;
  late final ThemeController theme;

  Future<void> setUp() async {
    SharedPreferences.setMockInitialValues({});
    api = _WithdrawalApi(await SharedPreferences.getInstance());
    di.sl.registerSingleton<DioClient>(api);
    addTearDown(() => di.sl.unregister<DioClient>());
    addTearDown(VendorWorkspace.instance.stop);
    theme = ThemeController(sharedPreferences: null);
    addTearDown(theme.dispose);
  }

  Future<void> pump(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final locale = AppLocalization(const Locale('ar'));
    await tester.runAsync(locale.load);
    await tester.pumpWidget(ChangeNotifierProvider<ThemeController>.value(
      value: theme,
      child: MaterialApp(
        theme: light,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          LoadedLocale(locale),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const VendorWithdrawalMethodsScreen(),
      ),
    ));
    await tester.pumpAndSettle();
  }
}

Finder _field(String label) => find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label);

String _fieldText(WidgetTester tester, String label) =>
    tester.widget<TextField>(_field(label)).controller!.text;

Future<void> _enter(WidgetTester tester, String label, String value) async {
  await tester.enterText(_field(label), value);
  await tester.pump();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _clearSnackBars(WidgetTester tester) async {
  final scaffolds = find.byType(Scaffold);
  ScaffoldMessenger.of(tester.element(scaffolds.first)).clearSnackBars();
  await tester.pump();
}

Future<void> _selectInstaPay(WidgetTester tester) async {
  await tester.tap(find.byType(DropdownButtonFormField<int>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('إنستا باي').last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('methods load with status, info, reason and action states',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    expect(tester.takeException(), isNull);
    expect(host.api.calls, ['GET /api/v3/seller/withdrawal-methods']);
    expect(find.text('إدارة طرق السحب'), findsOneWidget);
    expect(find.text('إضافة طريقة سحب'), findsOneWidget);
    expect(find.text('طرق السحب المحفوظة'), findsOneWidget);
    expect(find.text('My InstaPay'), findsOneWidget);
    expect(find.text('تمت الموافقة · نشط'), findsOneWidget);
    expect(find.text('هاتف: 0100'), findsOneWidget);
    expect(find.text('Old Bank'), findsOneWidget);
    expect(find.text('مرفوض · معطّلة'), findsOneWidget);
    expect(find.text('Invalid data'), findsOneWidget);
    expect(find.text('إلغاء'), findsNothing);
    final disables = tester
        .widgetList<TextButton>(find.ancestor(
            of: find.text('تعطيل'), matching: find.byType(TextButton)))
        .toList();
    expect(disables, hasLength(2));
    expect(disables.first.onPressed, isNotNull);
    expect(disables.last.onPressed, isNull);

    final refresh =
        tester.widget<RefreshIndicator>(find.byType(RefreshIndicator));
    await refresh.onRefresh();
    expect(host.api.calls.where((c) => c.startsWith('GET')).length, 2);
  });

  testWidgets('adding a method validates required fields and posts its payload',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await _selectInstaPay(tester);
    expect(_field('هاتف'), findsOneWidget);
    expect(_field('ملحوظة'), findsOneWidget);

    await _tapVisible(tester, find.widgetWithText(FilledButton, 'حفظ'));
    await tester.pump();
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(2));
    expect(host.api.bodies, isEmpty);

    await _enter(tester, 'اسم للتمييز بين طرق السحب', 'My New Method');
    await _enter(tester, 'هاتف', '01012345678');
    await _enter(tester, 'ملحوظة', '  hello  ');
    await _tapVisible(tester, find.widgetWithText(FilledButton, 'حفظ'));
    await tester.pumpAndSettle();
    expect(host.api.calls, [
      'GET /api/v3/seller/withdrawal-methods',
      'POST /api/v3/seller/withdrawal-methods',
      'GET /api/v3/seller/withdrawal-methods',
    ]);
    expect(host.api.bodies.last, {
      'withdraw_method_id': 1,
      'method_name': 'My New Method',
      'method_info': {'phone': '01012345678', 'note': 'hello'},
    });
    expect(find.text('تم حفظ الطريقة وإرسالها لاعتماد الإدارة.'), findsOneWidget);
    expect(_field('هاتف'), findsNothing);
    expect(_fieldText(tester, 'اسم للتمييز بين طرق السحب'), '');
    await _clearSnackBars(tester);
  });

  testWidgets('editing prefills fields, supports cancel and sends the id',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    await _tapVisible(tester, find.text('تعديل').first);
    await tester.pumpAndSettle();
    expect(_fieldText(tester, 'اسم للتمييز بين طرق السحب'), 'My InstaPay');
    expect(_fieldText(tester, 'هاتف'), '0100');
    expect(_fieldText(tester, 'ملحوظة'), '');
    expect(find.widgetWithText(TextButton, 'إلغاء'), findsOneWidget);

    await _tapVisible(tester, find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(_fieldText(tester, 'اسم للتمييز بين طرق السحب'), '');
    expect(_field('هاتف'), findsNothing);
    expect(find.widgetWithText(TextButton, 'إلغاء'), findsNothing);

    await _tapVisible(tester, find.text('تعديل').first);
    await tester.pumpAndSettle();
    await _enter(tester, 'هاتف', '01099999999');
    await _tapVisible(tester, find.widgetWithText(FilledButton, 'حفظ'));
    await tester.pumpAndSettle();
    expect(host.api.bodies.last, {
      'id': 10,
      'withdraw_method_id': 1,
      'method_name': 'My InstaPay',
      'method_info': {'phone': '01099999999', 'note': ''},
    });
    await _clearSnackBars(tester);
  });

  testWidgets('disabling asks for confirmation and posts the disable endpoint',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    await _tapVisible(tester, find.text('تعطيل').first);
    await tester.pumpAndSettle();
    expect(find.text('تعطيل طريقة السحب؟'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'إلغاء').last);
    await tester.pumpAndSettle();
    expect(find.text('تعطيل طريقة السحب؟'), findsNothing);
    expect(host.api.bodies, isEmpty);

    await _tapVisible(tester, find.text('تعطيل').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تعطيل'));
    await tester.pumpAndSettle();
    expect(host.api.calls, [
      'GET /api/v3/seller/withdrawal-methods',
      'POST /api/v3/seller/withdrawal-methods/10/disable',
      'GET /api/v3/seller/withdrawal-methods',
    ]);
  });

  testWidgets('save and disable errors surface their server messages',
      (tester) async {
    final host = _Host();
    await host.setUp();
    host.api.saveErrors = {
      'method_name': ['bad name']
    };
    await host.pump(tester);
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await _selectInstaPay(tester);
    await _enter(tester, 'اسم للتمييز بين طرق السحب', 'Name');
    await _enter(tester, 'هاتف', '01012345678');
    await _tapVisible(tester, find.widgetWithText(FilledButton, 'حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('bad name'), findsOneWidget);

    host.api.failDisable = true;
    await _tapVisible(tester, find.text('تعطيل').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تعطيل'));
    await tester.pumpAndSettle();
    expect(find.text('تعذر إكمال العملية. تحقق من الاتصال وحاول مرة أخرى.'),
        findsOneWidget);

    host.api.failDisable = false;
    host.api.disableMessage = 'cannot disable';
    await _tapVisible(tester, find.text('تعطيل').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تعطيل'));
    await tester.pumpAndSettle();
    expect(find.text('cannot disable'), findsOneWidget);
  });
}
