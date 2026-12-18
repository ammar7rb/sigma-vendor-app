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
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_inbox_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/widgets/vendor_navigation_actions.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _InboxApi extends DioClient {
  _InboxApi(SharedPreferences prefs, this.inbox)
      : super('https://fixture.invalid', Dio(),
            loggingInterceptor: LoggingInterceptor(), sharedPreferences: prefs);
  final Map<String, dynamic> inbox;
  final List<String> posts = [];
  int gets = 0;

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    gets++;
    return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: 200,
        data: Map<String, dynamic>.from(inbox));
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
    return Response(
        requestOptions: RequestOptions(path: uri), statusCode: 200, data: {});
  }
}

Map<String, dynamic> _inbox({
  List<Map<String, dynamic>>? notifications,
  List<Map<String, dynamic>>? threads,
}) =>
    {
      'counts': {
        'orders': 0,
        'notifications': 0,
        'order_notifications': 0,
        'messages': 0,
      },
      'threads': threads ?? [],
      'notifications': notifications ?? [],
    };

Future<_InboxApi> _register(Map<String, dynamic> inbox) async {
  SharedPreferences.setMockInitialValues({});
  final api = _InboxApi(await SharedPreferences.getInstance(), inbox);
  di.sl.registerSingleton<DioClient>(api);
  addTearDown(() => di.sl.unregister<DioClient>());
  addTearDown(VendorWorkspace.instance.stop);
  return api;
}

Future<void> _pump(WidgetTester tester, Widget home) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final locale = AppLocalization(const Locale('ar'));
  await tester.runAsync(locale.load);
  final theme = ThemeController(sharedPreferences: null);
  addTearDown(theme.dispose);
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
      home: home,
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ordersOnly filters to order alerts, keeps new badge and never reads them',
      (tester) async {
    final api = await _register(_inbox(notifications: [
      {
        'kind': 'order_alert',
        'id': 7,
        'title': 'طلب جديد',
        'body': 'تم إنشاء الطلب',
        'order_reference': 'ORD-7',
        'created_at': '2026-12-11T01:45:47+02:00',
        'unread': true,
        'attachments': [],
      },
      {
        'kind': 'notification',
        'id': 8,
        'title': 'إشعار آخر',
        'body': 'نص',
        'created_at': '2026-12-11T01:45:47+02:00',
        'unread': true,
        'attachments': [],
      },
    ]));
    await _pump(tester, const VendorInboxScreen(ordersOnly: true));
    expect(tester.takeException(), isNull);
    expect(find.text('إشعارات الطلبات'), findsOneWidget);
    expect(find.text('طلب جديد'), findsOneWidget);
    expect(find.text('تم إنشاء الطلب'), findsOneWidget);
    expect(find.text('معرف الطلب: ORD-7'), findsOneWidget);
    expect(find.text('عرض الطلب'), findsOneWidget);
    expect(find.text('جديد'), findsOneWidget);
    expect(find.text('إشعار آخر'), findsNothing);
    expect(api.posts, isEmpty);
    expect(api.gets, greaterThanOrEqualTo(1));
  });

  testWidgets('notification shows attachment buttons without order action',
      (tester) async {
    final api = await _register(_inbox(notifications: [
      {
        'kind': 'notification',
        'id': 9,
        'title': 'مستند',
        'body': 'ملف مرفق',
        'created_at': '2026-12-11T01:45:47+02:00',
        'unread': false,
        'attachments': [
          {'name': 'report.pdf', 'url': 'https://example.com/report.pdf'}
        ],
      },
    ]));
    await _pump(tester, const VendorInboxScreen());
    expect(tester.takeException(), isNull);
    expect(find.text('مستند'), findsOneWidget);
    expect(find.text('report.pdf'), findsOneWidget);
    expect(find.text('عرض الطلب'), findsNothing);
    expect(find.text('جديد'), findsNothing);
    expect(api.posts, isEmpty);
  });

  testWidgets('message threads show unread badge or chevron without reading',
      (tester) async {
    final api = await _register(_inbox(threads: [
      {'id': 5, 'title': 'Thread A', 'body': 'Body A', 'unread_count': 2},
      {'id': 6, 'title': 'Thread B', 'body': 'Body B', 'unread_count': 0},
    ]));
    await _pump(tester, const VendorInboxScreen(messages: true));
    expect(tester.takeException(), isNull);
    expect(find.text('Thread A'), findsOneWidget);
    expect(find.text('Body A'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Thread B'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(api.posts, isEmpty);
  });

  testWidgets('empty inbox shows the empty message and embedded hides its app bar',
      (tester) async {
    await _register(_inbox());
    await _pump(tester, const VendorInboxScreen(embedded: true));
    expect(tester.takeException(), isNull);
    expect(find.text('لا توجد عناصر حتى الآن'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('suspended vendors lose the add-product action in the inbox header',
      (tester) async {
    await _register(_inbox());
    await _pump(tester, const VendorInboxScreen(suspended: true));
    expect(tester.takeException(), isNull);
    expect(find.text('الإشعارات'), findsOneWidget);
    expect(find.byType(VendorAddProductButton), findsNothing);
  });

  testWidgets('regular inbox keeps the add-product action', (tester) async {
    await _register(_inbox());
    await _pump(tester, const VendorInboxScreen());
    expect(tester.takeException(), isNull);
    expect(find.byType(VendorAddProductButton), findsOneWidget);
  });
}
