import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_body.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_info.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/services/profice_service_interface.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_account_screen.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

Map<String, dynamic> _accountFixture() => {
      'f_name': 'Ali',
      'l_name': 'Hassan',
      'store_name': 'Sigma Store',
      'email': 'ali@example.com',
      'account_id': 'V-100',
      'commercial_registration': 'CR-1',
      'tax_card': 'TX-42',
      'phone_numbers': ['01000000000', '01100000000'],
      'store_addresses': ['Cairo, Street 1'],
      'image': null,
      'commercial_document_uploaded': true,
      'tax_document_uploaded': false,
    };

class _AccountApi extends DioClient {
  _AccountApi(SharedPreferences prefs, this.account)
      : super('https://fixture.invalid', Dio(),
            loggingInterceptor: LoggingInterceptor(), sharedPreferences: prefs);
  Map<String, dynamic> account;
  final List<String> calls = [];
  final List<Object?> bodies = [];
  Options? lastOptions;
  bool failLoad = false;
  Map<String, Object?>? saveErrors;
  bool failSave = false;
  Map<String, Object?>? closureErrors;
  String? closureMessage;
  String? passwordErrorText;
  Completer<Response>? saveGate;
  Completer<Response>? activeGate;

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    calls.add('GET $uri');
    if (uri == '/api/v3/seller/account') {
      if (failLoad) {
        throw DioException(requestOptions: RequestOptions(path: uri));
      }
      return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: Map<String, dynamic>.from(account));
    }
    if (uri.startsWith('/api/v3/seller/account/document/')) {
      return Response(
          requestOptions: RequestOptions(path: uri),
          statusCode: 200,
          data: [1, 2, 3]);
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
    lastOptions = options;
    if (uri == '/api/v3/seller/account' && saveGate != null) {
      activeGate = saveGate;
      saveGate = null;
      return activeGate!.future;
    }
    if (uri == '/api/v3/seller/account' && failSave) {
      throw DioException(requestOptions: RequestOptions(path: uri));
    }
    if (uri == '/api/v3/seller/account' && saveErrors != null) {
      throw DioException(
          requestOptions: RequestOptions(path: uri),
          response: Response(
              requestOptions: RequestOptions(path: uri),
              statusCode: 422,
              data: {'errors': saveErrors}));
    }
    if (uri == '/api/v3/seller/account/password' && passwordErrorText != null) {
      throw DioException(
          requestOptions: RequestOptions(path: uri),
          response: Response(
              requestOptions: RequestOptions(path: uri),
              statusCode: 422,
              data: {
                'errors': {
                  'password': [passwordErrorText]
                }
              }));
    }
    if (uri == '/api/v3/seller/account/closure-request') {
      if (closureMessage != null || closureErrors != null) {
        throw DioException(
            requestOptions: RequestOptions(path: uri),
            response: Response(
                requestOptions: RequestOptions(path: uri),
                statusCode: 422,
                data: {
                  if (closureMessage != null) 'message': closureMessage,
                  if (closureErrors != null) 'errors': closureErrors,
                }));
      }
    }
    return Response(
        requestOptions: RequestOptions(path: uri), statusCode: 200, data: {});
  }
}

class _NoopProfileService implements ProfileServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Profile extends ProfileController {
  _Profile() : super(profileServiceInterface: _NoopProfileService());
  int infoCalls = 0;

  @override
  Future<ResponseModel> getSellerInfo() async {
    infoCalls++;
    return ResponseModel(true, 'ok');
  }

  @override
  Future<void> updateUserInfo(ProfileInfoModel updateUserModel,
      ProfileBody seller, dynamic file, String token, String password) async {}
}

class _Host {
  late final _AccountApi api;
  late final _Profile profile;
  late final ThemeController theme;

  Future<void> setUp({Map<String, dynamic>? account}) async {
    SharedPreferences.setMockInitialValues({});
    api = _AccountApi(await SharedPreferences.getInstance(),
        account ?? _accountFixture());
    di.sl.registerSingleton<DioClient>(api);
    addTearDown(() => di.sl.unregister<DioClient>());
    addTearDown(VendorWorkspace.instance.stop);
    profile = _Profile();
    theme = ThemeController(sharedPreferences: null);
    addTearDown(profile.dispose);
    addTearDown(theme.dispose);
  }

  Future<void> pump(WidgetTester tester, {bool settle = true}) async {
    await tester.binding.setSurfaceSize(const Size(900, 4000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final locale = AppLocalization(const Locale('ar'));
    await tester.runAsync(locale.load);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileController>.value(value: profile),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
      ],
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
        home: const VendorAccountScreen(),
      ),
    ));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }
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

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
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

Map<String, String> _formFields(FormData form) =>
    {for (final entry in form.fields) entry.key: entry.value};

void main() {
  testWidgets('account loads fields, contacts, addresses and document links',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    expect(tester.takeException(), isNull);
    expect(host.api.calls, ['GET /api/v3/seller/account']);
    expect(_fieldText(tester, 'الاسم الأول'), 'Ali');
    expect(_fieldText(tester, 'اسم العائلة'), 'Hassan');
    expect(_fieldText(tester, 'اسم المتجر'), 'Sigma Store');
    expect(_fieldText(tester, 'بريد إلكتروني'), 'ali@example.com');
    expect(_fieldText(tester, 'السجل التجاري'), 'CR-1');
    expect(_fieldText(tester, 'البطاقة الضريبية'), 'TX-42');
    expect(_fieldText(tester, 'أرقام الهاتف 1'), '01000000000');
    expect(_fieldText(tester, 'أرقام الهاتف 2'), '01100000000');
    expect(_fieldText(tester, 'عناوين المتجر 1'), 'Cairo, Street 1');
    final accountId = tester.widget<EditableText>(find.descendant(
        of: _field('معرّف حساب البائع'), matching: find.byType(EditableText)));
    expect(accountId.controller.text, 'V-100');
    expect(find.text('عرض المستند المرفوع'), findsOneWidget);
    expect(find.text('إدارة طرق الدفع'), findsOneWidget);
    expect(find.text('إضافة'), findsNWidgets(2));
    final deletes = tester
        .widgetList<IconButton>(find.ancestor(
            of: find.byIcon(Icons.delete_outline),
            matching: find.byType(IconButton)))
        .toList();
    expect(deletes.where((b) => b.onPressed == null), hasLength(1));
    expect(deletes.where((b) => b.onPressed != null), hasLength(2));

    await tester.tap(find.text('إضافة').first);
    await tester.pump();
    expect(_field('أرقام الهاتف 3'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.delete_outline).at(1));
    await tester.pump();
    expect(_fieldText(tester, 'أرقام الهاتف 1'), '01000000000');
    expect(_fieldText(tester, 'أرقام الهاتف 2'), '');
    expect(_field('أرقام الهاتف 3'), findsNothing);
  });

  testWidgets('changing email reveals and hides the confirmation password',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    const emailPassword = 'كلمة المرور الحالية لتغيير البريد الإلكتروني';
    expect(_field(emailPassword), findsNothing);
    await _enter(tester, 'بريد إلكتروني', 'new@example.com');
    expect(_field(emailPassword), findsOneWidget);
    await _enter(tester, 'بريد إلكتروني', 'ali@example.com');
    expect(_field(emailPassword), findsNothing);
  });

  testWidgets('saving sends trimmed multipart fields and refreshes the profile',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    await _enter(tester, 'الاسم الأول', '  NewName  ');
    await _tapText(tester, 'حفظ');
    await tester.pumpAndSettle();

    expect(host.api.calls,
        ['GET /api/v3/seller/account', 'POST /api/v3/seller/account',
         'GET /api/v3/seller/account']);
    final body = host.api.bodies.last;
    expect(body, isA<FormData>());
    final form = body as FormData;
    expect(_formFields(form), {
      'f_name': 'NewName',
      'l_name': 'Hassan',
      'store_name': 'Sigma Store',
      'email': 'ali@example.com',
      'commercial_registration': 'CR-1',
      'tax_card': 'TX-42',
      'phone_numbers': jsonEncode(['01000000000', '01100000000']),
      'store_addresses': jsonEncode(['Cairo, Street 1']),
    });
    expect(form.files, isEmpty);
    expect(host.api.lastOptions?.contentType, 'multipart/form-data');
    expect(host.profile.infoCalls, 1);
    expect(find.text('تم حفظ التغييرات'), findsOneWidget);
    expect(_fieldText(tester, 'الاسم الأول'), 'Ali');
    await _clearSnackBars(tester);
  });

  testWidgets('email change sends the current password and clears it after save',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    await _enter(tester, 'بريد إلكتروني', 'new@example.com');
    await _enter(tester, 'كلمة المرور الحالية لتغيير البريد الإلكتروني',
        'mailPass1!');
    await _tapText(tester, 'حفظ');
    await tester.pumpAndSettle();
    final form = host.api.bodies.last as FormData;
    final fields = _formFields(form);
    expect(fields['email'], 'new@example.com');
    expect(fields['current_password'], 'mailPass1!');
    await _clearSnackBars(tester);

    await _enter(tester, 'بريد إلكتروني', 'again@example.com');
    expect(
        _fieldText(tester, 'كلمة المرور الحالية لتغيير البريد الإلكتروني'), '');
  });

  testWidgets('server validation errors are joined and displayed',
      (tester) async {
    final host = _Host();
    await host.setUp();
    host.api.saveErrors = {
      'store_name': ['Err1', 'Err2'],
      'email': 'Bad email',
    };
    await host.pump(tester);
    await _tapText(tester, 'حفظ');
    await tester.pumpAndSettle();
    expect(find.text('Err1\nErr2\nBad email'), findsOneWidget);
    expect(host.profile.infoCalls, 0);
    expect(host.api.calls.where((c) => c.startsWith('GET')).length, 1);
    final save = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'حفظ'));
    expect(save.onPressed, isNotNull);
  });

  testWidgets('generic save failure shows the localized error', (tester) async {
    final host = _Host();
    await host.setUp();
    host.api.failSave = true;
    await host.pump(tester);
    await _tapText(tester, 'حفظ');
    await tester.pumpAndSettle();
    expect(find.text('تعذر إكمال العملية. تحقق من الاتصال وحاول مرة أخرى.'),
        findsOneWidget);
  });

  testWidgets('slow save disables inputs and shows the loading label',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    host.api.saveGate = Completer<Response>();
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ'));
    await tester.pump();
    expect(find.text('جارٍ التحميل'), findsOneWidget);
    final busySave = find.ancestor(
        of: find.text('جارٍ التحميل'), matching: find.byType(FilledButton));
    expect(tester.widget<FilledButton>(busySave).onPressed, isNull);
    expect(tester.widget<TextField>(_field('الاسم الأول')).enabled, isFalse);
    expect(host.api.calls.last, 'POST /api/v3/seller/account');
    host.api.activeGate!.complete(Response(
        requestOptions: RequestOptions(path: '/api/v3/seller/account'),
        statusCode: 200,
        data: {}));
    await tester.pumpAndSettle();
    expect(find.text('تم حفظ التغييرات'), findsOneWidget);
    final saved = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'حفظ'));
    expect(saved.onPressed, isNotNull);
    expect(tester.widget<TextField>(_field('الاسم الأول')).enabled, isTrue);
    await _clearSnackBars(tester);
  });

  testWidgets('required fields and phone format block submission',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    await _enter(tester, 'اسم المتجر', '');
    await _tapText(tester, 'حفظ');
    await tester.pump();
    expect(find.text('هذا الحقل مطلوب'), findsOneWidget);
    expect(host.api.bodies, isEmpty);

    await _enter(tester, 'اسم المتجر', 'Sigma Store');
    await _enter(tester, 'أرقام الهاتف 1', '123');
    await _tapText(tester, 'حفظ');
    await tester.pump();
    expect(find.text('رقم الهاتف غير صالح'), findsOneWidget);
    expect(host.api.bodies, isEmpty);
  });

  testWidgets('password change validates strength and confirmation before posting',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    await _tapText(tester, 'تغيير كلمة المرور');
    await tester.pumpAndSettle();
    await _enter(tester, 'كلمة المرور الحالية', 'OldPass1!');
    await _enter(tester, 'كلمة المرور الجديدة', 'weak');
    await _enter(tester, 'تأكيد كلمة المرور', 'weak');
    final submit =
        find.widgetWithText(FilledButton, 'تغيير كلمة المرور');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('ثمانية أحرف على الأقل، تشمل حرفًا كبيرًا وحرفًا صغيرًا ورقمًا ورمزًا.'),
        findsNWidgets(2));
    expect(host.api.bodies, isEmpty);

    await _enter(tester, 'كلمة المرور الجديدة', 'NewPass1!');
    await _enter(tester, 'تأكيد كلمة المرور', 'NewPass2!');
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
    expect(host.api.bodies, isEmpty);

    await _enter(tester, 'تأكيد كلمة المرور', 'NewPass1!');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(host.api.calls.last, 'POST /api/v3/seller/account/password');
    expect(host.api.bodies.last, {
      'current_password': 'OldPass1!',
      'password': 'NewPass1!',
      'password_confirmation': 'NewPass1!',
    });
    expect(_fieldText(tester, 'كلمة المرور الحالية'), '');
    expect(_fieldText(tester, 'كلمة المرور الجديدة'), '');
    expect(_fieldText(tester, 'تأكيد كلمة المرور'), '');
    expect(host.profile.infoCalls, 0);
    expect(find.text('تم حفظ التغييرات'), findsOneWidget);
    await _clearSnackBars(tester);
  });

  testWidgets('password change shows server validation errors', (tester) async {
    final host = _Host();
    await host.setUp();
    host.api.passwordErrorText = 'Wrong current password';
    await host.pump(tester);
    await _tapText(tester, 'تغيير كلمة المرور');
    await tester.pumpAndSettle();
    await _enter(tester, 'كلمة المرور الحالية', 'OldPass1!');
    await _enter(tester, 'كلمة المرور الجديدة', 'NewPass1!');
    await _enter(tester, 'تأكيد كلمة المرور', 'NewPass1!');
    final submit = find.widgetWithText(FilledButton, 'تغيير كلمة المرور');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Wrong current password'), findsOneWidget);
  });

  testWidgets('closure request validates length and confirmation then posts',
      (tester) async {
    final host = _Host();
    await host.setUp();
    await host.pump(tester);
    await _tapText(tester, 'طلب إغلاق الحساب');
    await tester.pumpAndSettle();
    final send = find.widgetWithText(OutlinedButton, 'إرسال طلب الإغلاق');
    await tester.ensureVisible(send);
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pump();
    expect(host.api.bodies, isEmpty);
    expect(find.text('سبب الإغلاق (150 حرف على الأقل)'), findsWidgets);
    expect(find.text('اكتب حذف للتأكيد'), findsWidgets);

    await _enter(tester, 'كلمة المرور الحالية', 'Pass1!');
    final reason = List.filled(150, 'x').join();
    await _enter(tester, 'سبب الإغلاق (150 حرف على الأقل)', '  $reason  ');
    await _enter(tester, 'اكتب حذف للتأكيد', 'DELETE');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(host.api.calls.last, 'POST /api/v3/seller/account/closure-request');
    expect(host.api.bodies.last, {
      'current_password': 'Pass1!',
      'reason': reason,
      'confirmation': 'DELETE',
    });
    expect(find.text('طلبك وصل للإدارة للمراجعة.'), findsOneWidget);
    await _clearSnackBars(tester);

    host.api.closureMessage = 'Cannot close now';
    await _enter(tester, 'كلمة المرور الحالية', 'Pass1!');
    await _enter(tester, 'سبب الإغلاق (150 حرف على الأقل)', reason);
    await _enter(tester, 'اكتب حذف للتأكيد', 'حذف');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Cannot close now'), findsOneWidget);
    await _clearSnackBars(tester);

    host.api.closureMessage = null;
    host.api.closureErrors = {
      'reason': ['Reason rejected']
    };
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('تعذر إكمال العملية. تحقق من الاتصال وحاول مرة أخرى.'),
        findsOneWidget);
  });

  testWidgets('failed load offers retry and reloads the account',
      (tester) async {
    final host = _Host();
    await host.setUp();
    host.api.failLoad = true;
    await host.pump(tester);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    host.api.failLoad = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(_fieldText(tester, 'الاسم الأول'), 'Ali');
    expect(host.api.calls, [
      'GET /api/v3/seller/account',
      'GET /api/v3/seller/account',
    ]);
  });
}
