import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/screens/seller_finance_screen.dart';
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

class _Adapter implements HttpClientAdapter {
  _Adapter(this.data);
  final Map<String, dynamic> data;
  final List<RequestOptions> requests = [];
  final List<RequestOptions> deletes = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    if (options.method == 'DELETE') {
      deletes.add(options);
      return ResponseBody.fromString('{}', 200, headers: {
        Headers.contentTypeHeader: ['application/json']
      });
    }
    return ResponseBody.fromString(jsonEncode(data), 200, headers: {
      Headers.contentTypeHeader: ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _balanceData({
  Map<String, dynamic>? debt,
  List<Map<String, dynamic>>? transactions,
  int transactionsLastPage = 1,
  List<Map<String, dynamic>>? deposits,
  int depositsLastPage = 1,
  List<Map<String, dynamic>>? withdrawals,
  int withdrawalsLastPage = 1,
}) =>
    {
      'financial_summary': {
        'available': 100,
        'operating': 50,
        'pending_withdraw': 0,
      },
      'withdrawal_methods': [
        {'id': 12, 'method_name': 'Saved bank'}
      ],
      'vendor_debt': debt ?? {'outstanding_debt': '0', 'charges': []},
      'transactions': {
        'data': transactions ?? [],
        'last_page': transactionsLastPage,
      },
      'deposits': {
        'data': deposits ?? [],
        'last_page': depositsLastPage,
      },
      'withdrawals': {
        'data': withdrawals ?? [],
        'last_page': withdrawalsLastPage,
      },
    };

Future<_Adapter> _pump(WidgetTester tester, Widget screen,
    Map<String, dynamic> data) async {
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final adapter = _Adapter(data);
  final dio = Dio()..httpClientAdapter = adapter;
  final client = DioClient('https://fixture.invalid', dio,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: await SharedPreferences.getInstance());
  di.sl.registerSingleton<DioClient>(client);
  addTearDown(() => di.sl.unregister<DioClient>());
  final splash = FinanceSplashFake();
  final theme = ThemeController(sharedPreferences: null);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  final locale = AppLocalization(const Locale('ar'));
  await tester.runAsync(locale.load);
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
      home: screen,
    ),
  ));
  await tester.pumpAndSettle();
  return adapter;
}

void main() {
  testWidgets('withdrawal posts the selected method, amount and request key', (tester) async {
    final adapter = await _pump(tester, const SellerFinanceScreen(), _balanceData());
    await tester.tap(find.byIcon(Icons.outbox_outlined).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved bank').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '25');
    await tester.tap(find.text('submit_withdrawal_request'));
    // The submit spinner runs until the confirmation dialog is dismissed.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final post = adapter.requests.singleWhere((request) => request.method == 'POST');
    expect(post.path, '/api/v3/seller/balance/withdraw');
    expect(post.data['amount'], 25);
    expect(post.data['saved_method_id'], 12);
    expect(post.data['request_key'], isNotEmpty);
    expect(find.text('withdraw_request_submitted'), findsOneWidget);
    await tester.tap(find.text('close'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('debts page renders charges, computed paid amounts and deposit',
      (tester) async {
    final adapter = await _pump(
      tester,
      const SellerFinanceScreen(page: 'debts'),
      _balanceData(
        debt: {
          'outstanding_debt': '120.5',
          'charges': [
            {
              'kind': 'cancellation_penalty',
              'amount': '100',
              'outstanding': '40',
              'reference': 'ORD-1',
              'assessed_at': '2026-12-01',
            },
            {
              'kind': 'extra_ad',
              'amount': '50',
              'outstanding': '0',
              'reference': 'AD-2',
              'assessed_at': '2026-12-02',
            },
          ],
        },
        deposits: [
          {
            'id': 7,
            'transaction_number': 'DEP-7',
            'debt_allocation': {
              'gross_amount': '100',
              'debt_recovered': '60',
              'net_wallet_credit': '40',
              'remaining_debt': '20',
              'references': [
                {'charge_id': 1, 'amount': '60'}
              ],
            },
          },
        ],
      ),
    );

    expect(tester.takeException(), isNull);
    expect(adapter.requests.single.queryParameters, {
      'transactions_page': 1,
      'deposits_page': 1,
      'ledger_bucket': 'available',
      'withdrawals_page': 1,
    });
    expect(find.text('إجمالي المديونيات المستحقة'), findsOneWidget);
    expect(find.text('120.50 ج.م'), findsOneWidget);
    expect(find.text('رسوم إلغاء طلب'), findsOneWidget);
    expect(find.text('مساحة إعلانية إضافية'), findsOneWidget);
    expect(find.text('مستحقة'), findsOneWidget);
    expect(find.text('مسددة'), findsOneWidget);
    expect(find.text('100.00 ج.م'), findsOneWidget);
    expect(find.text('60.00 ج.م'), findsOneWidget);
    expect(find.text('40.00 ج.م'), findsOneWidget);
    expect(find.textContaining('ORD-1'), findsOneWidget);
    expect(find.textContaining('AD-2'), findsOneWidget);
    expect(find.text('سداد من إيداع DEP-7'), findsOneWidget);

    await tester.ensureVisible(find.text('سداد من إيداع DEP-7'));
    await tester.tap(find.text('سداد من إيداع DEP-7'));
    await tester.pumpAndSettle();

    expect(find.text('إجمالي الإيداع: 100.00 ج.م'), findsOneWidget);
    expect(find.text('الدين المسدد: 60.00 ج.م'), findsOneWidget);
    expect(find.text('DEBT-1: 60.00 ج.م'), findsOneWidget);
  });

  testWidgets('debts page shows the empty charges row', (tester) async {
    await _pump(
      tester,
      const SellerFinanceScreen(page: 'debts'),
      _balanceData(debt: {'outstanding_debt': '0', 'charges': []}),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('no_data_found'), findsOneWidget);
    expect(find.text('0.00 ج.م'), findsOneWidget);
  });

  testWidgets('operating page lists activity, paginates and switches deposits',
      (tester) async {
    final adapter = await _pump(
      tester,
      const SellerFinanceScreen(initialSection: 'operating'),
      _balanceData(
        transactions: [
          {
            'id': 1,
            'direction': 'credit',
            'amount': 10,
            'created_at': '2026-12-01',
            'transaction_number': 'T1',
            'bucket': 'available',
          },
          {
            'id': 2,
            'direction': 'debit',
            'amount': 5,
            'created_at': '2026-12-02',
            'transaction_number': 'T2',
            'bucket': 'shipping',
          },
        ],
        transactionsLastPage: 2,
        deposits: [
          {
            'id': 3,
            'amount': '75',
            'status': 'approved',
            'created_at': '2026-12-03',
            'transaction_number': 'DEP-3',
          },
        ],
      ),
    );

    expect(tester.takeException(), isNull);
    expect(adapter.requests.single.queryParameters, {
      'transactions_page': 1,
      'deposits_page': 1,
      'wallet_target': 'operating',
      'withdrawals_page': 1,
    });
    expect(find.text('payments_balance'), findsNWidgets(2));
    expect(find.text('شحن الرصيد'), findsOneWidget);
    expect(find.text('wallet_credit'), findsOneWidget);
    expect(find.text('wallet_debit'), findsOneWidget);
    expect(find.textContaining('T1'), findsOneWidget);
    expect(find.textContaining('T2'), findsOneWidget);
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
    expect(adapter.requests.length, 2);
    expect(adapter.requests.last.queryParameters, {
      'transactions_page': 2,
      'deposits_page': 1,
      'wallet_target': 'operating',
      'withdrawals_page': 1,
    });
    expect(find.text('2 / 2'), findsOneWidget);
    expect(
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'previous'))
            .onPressed,
        isNotNull);
    expect(
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'next'))
            .onPressed,
        isNull);

    await tester.tap(find.text('الإيداعات'));
    await tester.pumpAndSettle();
    expect(find.text('75.00ج.م'), findsOneWidget);
    expect(find.textContaining('DEP-3'), findsOneWidget);
    expect(find.textContaining('funding_status_approved'), findsOneWidget);
    expect(find.textContaining('T1'), findsNothing);
  });

  testWidgets('activity page filters overview transactions and paginates',
      (tester) async {
    final adapter = await _pump(
      tester,
      const SellerFinanceScreen(page: 'activity'),
      _balanceData(
        transactions: [
          {
            'id': 1,
            'direction': 'credit',
            'amount': 10,
            'created_at': '2026-12-01',
            'transaction_number': 'T1',
            'bucket': 'available',
          },
          {
            'id': 2,
            'direction': 'debit',
            'amount': 5,
            'created_at': '2026-12-02',
            'transaction_number': 'T2',
            'bucket': 'shipping',
          },
        ],
        transactionsLastPage: 2,
      ),
    );

    expect(tester.takeException(), isNull);
    expect(adapter.requests.single.queryParameters['ledger_bucket'],
        'available');
    expect(find.textContaining('T1'), findsOneWidget);
    expect(find.textContaining('T2'), findsNothing);
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'next'));
    await tester.pumpAndSettle();
    expect(adapter.requests.length, 2);
    expect(adapter.requests.last.queryParameters['transactions_page'], 2);
    expect(adapter.requests.last.queryParameters['ledger_bucket'],
        'available');
  });

  testWidgets('withdrawals page shows status labels and cancels pending row',
      (tester) async {
    final adapter = await _pump(
      tester,
      const SellerFinanceScreen(page: 'withdrawals'),
      _balanceData(withdrawals: [
        {
          'id': 5,
          'approved': 0,
          'amount': 20,
          'transaction_number': 'MP-5',
        },
        {
          'id': 6,
          'approved': 0,
          'amount': 30,
          'transaction_number': 'MP-6',
          'reviewed_at': '2026-12-10T13:00:00Z',
        },
      ]),
    );

    expect(tester.takeException(), isNull);
    expect(find.textContaining('MP-5'), findsOneWidget);
    expect(find.textContaining('MP-6'), findsOneWidget);
    expect(find.textContaining('withdrawal_status_0'), findsOneWidget);
    expect(find.textContaining('withdrawal_status_reviewed'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'cancel'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'cancel'));
    await tester.pumpAndSettle();

    expect(adapter.deletes.single.path,
        '/api/v3/seller/close-withdraw-request');
    expect(adapter.deletes.single.data, {'id': 5});
    expect(
        adapter.requests.where((r) => r.path == '/api/v3/seller/balance').length,
        2);
  });
}
