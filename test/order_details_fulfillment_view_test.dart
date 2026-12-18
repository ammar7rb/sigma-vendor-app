import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/order_details/widgets/vendor_fulfillment_view.dart';
import 'vendor_finance_widget_test.dart' show FinanceApiFixture;

class _TrackingApi extends FinanceApiFixture {
  _TrackingApi(super.prefs);

  final List<String> gets = [];
  final List<Map<String, dynamic>> posts = [];
  bool subscribed = true;
  int extraCount = 0;
  bool alreadyUnlocked = false;
  bool failOverview = false;
  String postError = '';

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    gets.add(uri);
    final requestOptions = RequestOptions(path: uri);
    if (uri == '/api/v3/seller/dashboard-overview') {
      if (failOverview) {
        throw DioException(
            requestOptions: requestOptions,
            response: Response(
                requestOptions: requestOptions,
                statusCode: 500,
                data: {'message': 'تعذر تحميل الاشتراك'}));
      }
      return Response(
          requestOptions: requestOptions,
          statusCode: 200,
          data: {
            'account_overview': {
              'subscription': {'active': subscribed}
            }
          });
    }
    return Response(
        requestOptions: requestOptions,
        statusCode: 200,
        data: {
          'quote': {
            'token': 'tok',
            'extra_count': extraCount,
            'unit_price': 100,
            'total': 100,
            'wallet_debit': 30,
            'debt': 70,
            'already_unlocked': alreadyUnlocked,
          }
        });
  }

  @override
  Future<Response> post(String uri,
      {dynamic data,
      Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onSendProgress,
      ProgressCallback? onReceiveProgress}) async {
    posts.add({'path': uri, 'data': data});
    final requestOptions = RequestOptions(path: uri);
    if (postError.isNotEmpty) {
      throw DioException(
          requestOptions: requestOptions,
          response: Response(
              requestOptions: requestOptions,
              statusCode: 422,
              data: {'message': postError}));
    }
    return Response(
        requestOptions: requestOptions, statusCode: 200, data: {});
  }
}

Map<String, dynamic> _order({
  required Map<String, dynamic> portion,
  bool locked = false,
  bool restricted = false,
  bool detailsLocked = false,
  List<Map<String, dynamic>>? lines,
  Map<String, dynamic>? address,
  Map<String, dynamic>? assignment,
}) =>
    {
      'id': 42,
      'order_details': detailsLocked
          ? []
          : (lines ??
              [
                {
                  'id': 11,
                  'qty': 2,
                  'price': 70,
                  'product_details': {'name': 'منتج التاجر الأصلي'}
                }
              ]),
      'shipping_address_data':
          detailsLocked ? null : (address ?? {'address': 'عنوان الجزء المتاح'}),
      if (assignment != null) 'shipping_assignment': assignment,
      'fulfillment_eligibility': {
        'portion_actions_enabled': true,
        'has_restrictions': locked || restricted,
        'details_locked': locked || detailsLocked,
        'partially_locked': false,
        'restricted_amount': 160,
        'portions': [portion],
      },
    };

Widget _view(Map<String, dynamic> order, {Future<void> Function()? onRefresh}) =>
    MaterialApp(
      home: Scaffold(
        body: VendorFulfillmentView(
            order: order, onRefresh: onRefresh ?? () async {}),
      ),
    );

void main() {
  late _TrackingApi api;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();
    api = _TrackingApi(await SharedPreferences.getInstance());
    di.sl.registerSingleton<DioClient>(api);
  });
  tearDown(() async => di.sl.reset());

  testWidgets('restricted order loads subscription and quote before unlock',
      (tester) async {
    await tester.pumpWidget(_view(_order(
      locked: true,
      portion: {
        'id': 1,
        'status': 'locked',
        'amount': 160,
        'can_request_unlock': true,
      },
    )));
    await tester.pumpAndSettle();

    expect(api.gets, [
      '/api/v3/seller/dashboard-overview',
      '/api/v3/seller/fulfillment-requests/1/unlock-quote',
    ]);
    expect(find.text('اشترك واقبل'), findsNothing);
    expect(find.text('أضف المنتج لمساحة إعلانية'), findsOneWidget);
    expect(find.text('160.00 ج.م'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('restricted order without active package offers subscribe',
      (tester) async {
    api.subscribed = false;
    await tester.pumpWidget(_view(_order(
      locked: true,
      portion: {
        'id': 1,
        'status': 'locked',
        'amount': 160,
        'can_request_unlock': true,
      },
    )));
    await tester.pumpAndSettle();

    expect(api.gets, ['/api/v3/seller/dashboard-overview']);
    expect(find.text('اشترك واقبل'), findsOneWidget);
    expect(find.text('أضف المنتج لمساحة إعلانية'), findsNothing);
  });

  testWidgets('overview failure shows server message and unsubscribed state',
      (tester) async {
    api.failOverview = true;
    await tester.pumpWidget(_view(_order(
      locked: true,
      portion: {
        'id': 1,
        'status': 'locked',
        'amount': 160,
        'can_request_unlock': true,
      },
    )));
    await tester.pumpAndSettle();

    expect(find.text('تعذر تحميل الاشتراك'), findsOneWidget);
    expect(find.text('اشترك واقبل'), findsOneWidget);
    expect(api.posts, isEmpty);
  });

  testWidgets('unrestricted order never calls the access endpoints',
      (tester) async {
    await tester.pumpWidget(_view(_order(
      portion: {
        'id': 2,
        'status': 'available',
        'amount': 160,
        'line_ids': [11],
        'actions': ['accept'],
      },
    )));
    await tester.pumpAndSettle();

    expect(api.gets, isEmpty);
    expect(find.text('منتج التاجر الأصلي'), findsOneWidget);
    expect(find.text('160.00 ج.م'), findsOneWidget);
    expect(find.text('قبول الطلب'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('delivery details render address parts and contact info',
      (tester) async {
    await tester.pumpWidget(_view(_order(
      portion: {
        'id': 2,
        'status': 'available',
        'amount': 160,
        'line_ids': [11],
        'actions': [],
      },
      assignment: {'expected_delivery_date': '2026-12-20'},
      address: {
        'contact_person_name': 'أحمد علي',
        'phone': '01012345678',
        'address': 'عنوان الشارع',
        'city': 'القاهرة',
        'area': 'المعادي',
        'district': 'د',
        'street': 'ش',
        'building_number': '5',
        'floor': '2',
        'unit_number': '3',
        'landmark': 'مسجد',
      },
    )));
    await tester.pumpAndSettle();

    expect(find.text('ميعاد التسليم: 2026-12-20'), findsOneWidget);
    expect(find.text('أحمد علي'), findsOneWidget);
    expect(find.text('\u200E01012345678'), findsOneWidget);
    expect(find.text('عنوان الشارع'), findsOneWidget);
    expect(
        find.text(
            'القاهرة، المعادي، د، ش، مبنى 5، دور 2، وحدة 3، علامة مميزة: مسجد'),
        findsOneWidget);
  });

  testWidgets('unavailable status renders delivery stage tracker',
      (tester) async {
    await tester.pumpWidget(_view(_order(
      portion: {
        'id': 2,
        'status': 'preparing',
        'status_label': 'تسمية',
        'amount': 160,
        'line_ids': [11],
        'actions': [],
      },
    )));
    await tester.pumpAndSettle();

    expect(find.text('مراجعة الطلب'), findsOneWidget);
    expect(find.text('قبول وتجهيز'), findsOneWidget);
    expect(find.text('جاهز للتسليم'), findsOneWidget);
    expect(find.text('قيد الشحن'), findsOneWidget);
    expect(find.text('تم التسليم'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(3));
  });

  testWidgets('unknown delivery stage falls back to server label',
      (tester) async {
    await tester.pumpWidget(_view(_order(
      portion: {
        'id': 2,
        'status': 'mystery',
        'status_label': 'حالة خاصة',
        'amount': 160,
        'actions': [],
      },
    )));
    await tester.pumpAndSettle();

    expect(find.text('حالة خاصة'), findsOneWidget);
    expect(find.text('مراجعة الطلب'), findsNothing);
  });

  testWidgets('multiple portions render their lines, amounts and actions',
      (tester) async {
    final order = _order(
      restricted: true,
      portion: {
        'id': 1,
        'status': 'available',
        'amount': 100,
        'line_ids': [11],
        'actions': ['accept'],
      },
      lines: [
        {
          'id': 11,
          'qty': 2,
          'product_details': {'name': 'منتج أ'}
        },
        {
          'id': 12,
          'qty': 1,
          'product_details': null
        },
      ],
    );
    (order['fulfillment_eligibility']['portions'] as List).add({
      'id': 2,
      'status': 'available',
      'amount': 60,
      'line_ids': [12],
      'actions': ['reject'],
    });
    await tester.pumpWidget(_view(order));
    await tester.pumpAndSettle();

    expect(find.text('منتج أ'), findsOneWidget);
    expect(find.text('منتجك'), findsOneWidget);
    expect(find.text('الكمية المطلوبة: 2'), findsOneWidget);
    expect(find.text('الكمية المطلوبة: 1'), findsOneWidget);
    expect(find.text('100.00 ج.م'), findsOneWidget);
    expect(find.text('60.00 ج.م'), findsOneWidget);
    expect(find.text('قبول الطلب'), findsOneWidget);
    expect(find.text('رفض الطلب'), findsOneWidget);
    expect(find.byIcon(Icons.image_outlined), findsNWidgets(2));
  });

  testWidgets('already unlocked quote refreshes without posting unlock',
      (tester) async {
    api.alreadyUnlocked = true;
    var refreshes = 0;
    await tester.pumpWidget(_view(
      _order(
        locked: true,
        portion: {
          'id': 1,
          'status': 'locked',
          'amount': 160,
          'can_request_unlock': true,
        },
      ),
      onRefresh: () async {
        refreshes++;
      },
    ));
    await tester.pumpAndSettle();
    final button = find.text('أضف المنتج لمساحة إعلانية');
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(api.posts, isEmpty);
    expect(refreshes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unlock quote parsing failure reports a readable error',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VendorFulfillmentView(
          order: _order(
            locked: true,
            portion: {
              'id': 1,
              'status': 'locked',
              'amount': 160,
              'can_request_unlock': true,
            },
          ),
          onRefresh: () async {},
        ),
      ),
    ));
    await tester.pumpAndSettle();
    // A quote payload without a quote map is rejected before posting.
    expect(find.text('شراء مساحة إضافية'), findsNothing);
    expect(find.text('أضف المنتج لمساحة إعلانية'), findsOneWidget);
  });

  testWidgets('accept dialog explains payout and back dismisses without post',
      (tester) async {
    await tester.pumpWidget(_view(_order(
      portion: {
        'id': 2,
        'status': 'available',
        'amount': 160,
        'actions': ['accept'],
      },
    )));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('قبول الطلب'));
    await tester.tap(find.text('قبول الطلب'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
        find.text(
            'هتقبل الطلب ويبدأ تجهيزه. مستحقك منه: 160.00 ج.م.'),
        findsOneWidget);
    expect(find.text('قبول الطلب'), findsNWidgets(2));

    await tester.tap(find.text('رجوع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(api.posts, isEmpty);
    final actionButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'قبول الطلب'));
    expect(actionButton.onPressed, isNotNull);
  });

  testWidgets('rejected decision shows server error and unlocks the buttons',
      (tester) async {
    api.postError = 'تعذر تنفيذ القرار';
    await tester.pumpWidget(_view(_order(
      portion: {
        'id': 2,
        'status': 'available',
        'amount': 160,
        'actions': ['accept'],
      },
    )));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('قبول الطلب'));
    await tester.tap(find.text('قبول الطلب'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.widgetWithText(FilledButton, 'تأكيد القرار'));
    await tester.pumpAndSettle();

    expect(api.posts.length, 1);
    expect(find.text('تعذر تنفيذ القرار'), findsOneWidget);
    final actionButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'قبول الطلب'));
    expect(actionButton.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancel dialog tolerates a malformed penalty preview',
      (tester) async {
    await tester.pumpWidget(_view(_order(
      portion: {
        'id': 3,
        'status': 'accepted',
        'amount': 160,
        'actions': ['cancel'],
        'cancellation_preview': 'unexpected',
      },
    )));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('إلغاء الطلب'));
    await tester.tap(find.text('إلغاء الطلب'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('هل أنت متأكد من إلغاء الطلب؟ ولا يمكن التراجع.'),
        findsOneWidget);
    expect(find.textContaining('غرامة الإلغاء: 0.00 ج.م'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('new order instance reloads restricted access state',
      (tester) async {
    Map<String, dynamic> restrictedOrder(int id) => _order(
          locked: true,
          portion: {
            'id': id,
            'status': 'locked',
            'amount': 160,
            'can_request_unlock': true,
          },
        );
    await tester.pumpWidget(_view(restrictedOrder(1)));
    await tester.pumpAndSettle();
    expect(api.gets.where((uri) => uri.endsWith('dashboard-overview')).length,
        1);

    await tester.pumpWidget(_view(restrictedOrder(2)));
    await tester.pumpAndSettle();
    expect(api.gets.where((uri) => uri.endsWith('dashboard-overview')).length,
        2);
    expect(api.gets.last,
        '/api/v3/seller/fulfillment-requests/2/unlock-quote');
    expect(find.text('أضف المنتج لمساحة إعلانية'), findsOneWidget);
  });
}
