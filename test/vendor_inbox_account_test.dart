import 'package:dio/dio.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/auth/screens/suspended_account_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_inbox_screen.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _Inbox extends DioClient {
  final List<String> posts = [];
  bool read = false;
  _Inbox(SharedPreferences prefs)
      : super('https://fixture.invalid', Dio(),
            loggingInterceptor: LoggingInterceptor(), sharedPreferences: prefs);

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    final unread = !read;
    return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: {
          'counts': {
            'orders': 0,
            'notifications': unread ? 1 : 0,
            'order_notifications': 0,
            'messages': 0
          },
          'threads': [],
          'notifications': [
            {
              'kind': 'notification',
              'id': 51,
              'title': 'تحديث تسوية الطلب',
              'body': 'تفاصيل التسوية',
              'created_at': '2026-12-11T01:45:47+02:00',
              'unread': unread,
            },
          ],
        });
  }

  @override
  Future<Response> post(String uri,
      {data,
      Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onSendProgress,
      ProgressCallback? onReceiveProgress}) async {
    posts.add('$uri ${data['kind']} ${data['id']}');
    read = true;
    return Response(
        requestOptions: RequestOptions(path: uri), statusCode: 200, data: {});
  }
}

Future<void> _pump(WidgetTester tester, Widget home) async {
  final locale = AppLocalization(const Locale('ar'));
  await tester.runAsync(locale.load);
  final theme = ThemeController(sharedPreferences: null);
  addTearDown(theme.dispose);
  await tester.pumpWidget(ChangeNotifierProvider<ThemeController>.value(
      value: theme,
      child: MaterialApp(
        theme: light,
        locale: const Locale('ar'),
        localizationsDelegates: [
          LoadedLocale(locale),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate
        ],
        home: home,
      )));
  await tester.pumpAndSettle();
}

class _Capture implements HttpClientAdapter {
  final List<Map<String, dynamic>> headers = [];
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    headers.add(Map<String, dynamic>.from(options.headers));
    return ResponseBody.fromString('{}', 200, headers: {
      Headers.contentTypeHeader: ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('every request asks the server for the app language', () async {
    SharedPreferences.setMockInitialValues({'language_code': 'ar'});
    final adapter = _Capture();
    final dio = Dio()..httpClientAdapter = adapter;
    final client = DioClient('https://fixture.invalid', dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance());
    await client.get('/one');
    await client.get('/two', options: Options(headers: {'lang': 'en'}));
    expect(adapter.headers[0]['lang'], 'ar');
    expect(adapter.headers[1]['lang'], 'en');
  });

  testWidgets('opening notifications reads them and marks them new for the visit',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final api = _Inbox(await SharedPreferences.getInstance());
    di.sl.registerSingleton<DioClient>(api);
    addTearDown(() => di.sl.unregister<DioClient>());
    addTearDown(VendorWorkspace.instance.stop);
    await _pump(tester, const VendorInboxScreen());
    expect(tester.takeException(), isNull);
    expect(find.text('تحديث تسوية الطلب'), findsOneWidget);
    expect(find.text('جديد'), findsOneWidget);
    expect(find.text('تحديد كمقروء'), findsNothing);
    expect(find.text('+1'), findsNothing);
    expect(api.posts, ['/api/v3/seller/inbox/read notification 51']);
    expect(VendorWorkspace.instance.counts['notifications'], 0);
  });

  testWidgets('a suspended vendor reaches support, notifications and logout',
      (tester) async {
    await _pump(tester, const SuspendedAccountScreen());
    expect(find.text('راسل الإدارة'), findsOneWidget);
    expect(find.text('الإشعارات'), findsOneWidget);
    expect(find.text('تسجيل الخروج'), findsOneWidget);
  });
}
