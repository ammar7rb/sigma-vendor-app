import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/wallet/widgets/withdrawal_details_sheet.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';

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

class _ProofAdapter implements HttpClientAdapter {
  Completer<ResponseBody>? pending;
  bool fail = false;
  List<int> bytes = const [];
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    if (fail) {
      throw DioException(requestOptions: options, message: 'offline');
    }
    if (pending != null) return pending!.future;
    return ResponseBody.fromBytes(Uint8List.fromList(bytes), 200, headers: {
      Headers.contentTypeHeader: ['image/png']
    });
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _registerProofClient(_ProofAdapter adapter) async {
  SharedPreferences.setMockInitialValues({});
  final dio = Dio()..httpClientAdapter = adapter;
  final client = DioClient('https://fixture.invalid', dio,
      loggingInterceptor: LoggingInterceptor(),
      sharedPreferences: await SharedPreferences.getInstance());
  di.sl.registerSingleton<DioClient>(client);
  addTearDown(() => di.sl.unregister<DioClient>());
}

Future<void> _openSheet(WidgetTester tester, Map row) async {
  await tester.binding.setSurfaceSize(const Size(640, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showWithdrawalDetailsSheet(
              context,
              row,
              money: (value) => 'MONEY:$value',
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('withdrawalStatusLabel resolves pending, reviewed and final states',
      (tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: const [
          _LabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Builder(builder: (context) {
          captured = context;
          return const SizedBox();
        }),
      ),
    );
    expect(withdrawalStatusLabel(captured, {'approved': 0}),
        'withdrawal_status_0');
    expect(
        withdrawalStatusLabel(
            captured, {'approved': 0, 'reviewed_at': '2026-12-10'}),
        'withdrawal_status_reviewed');
    expect(withdrawalStatusLabel(captured, {'approved': 1}),
        'withdrawal_status_1');
    expect(withdrawalStatusLabel(captured, {'approved': 2}),
        'withdrawal_status_2');
    expect(withdrawalStatusLabel(captured, {'approved': 3}),
        'withdrawal_status_3');
    expect(withdrawalStatusLabel(captured, {'approved': null}),
        'withdrawal_status_null');
  });

  testWidgets('sheet shows status, amount, method, reference and note',
      (tester) async {
    await _openSheet(tester, {
      'id': 9,
      'amount': 120,
      'approved': 1,
      'withdrawal_method_fields': {'method_name': 'InstaPay'},
      'payout_reference': 'REF-1',
      'transaction_note': 'note text',
      'has_payout_proof': false,
    });

    expect(tester.takeException(), isNull);
    expect(find.text('withdrawal_details'), findsOneWidget);
    expect(find.text('withdrawal_amount'), findsOneWidget);
    expect(find.text('MONEY:120'), findsOneWidget);
    expect(find.text('withdrawal_status_label'), findsOneWidget);
    expect(find.text('withdrawal_status_1'), findsOneWidget);
    expect(find.text('withdrawal_method_label'), findsOneWidget);
    expect(find.text('InstaPay'), findsOneWidget);
    expect(find.text('transfer_reference'), findsOneWidget);
    expect(find.text('REF-1'), findsOneWidget);
    expect(find.text('note'), findsOneWidget);
    expect(find.text('note text'), findsOneWidget);
    expect(find.text('view_transfer_proof'), findsNothing);
  });

  testWidgets('sheet omits optional rows when fields are absent',
      (tester) async {
    await _openSheet(tester, {
      'id': 10,
      'amount': 15,
      'approved': 0,
      'has_payout_proof': false,
    });

    expect(tester.takeException(), isNull);
    expect(find.text('MONEY:15'), findsOneWidget);
    expect(find.text('withdrawal_status_0'), findsOneWidget);
    expect(find.text('withdrawal_method_label'), findsNothing);
    expect(find.text('transfer_reference'), findsNothing);
    expect(find.text('note'), findsNothing);
  });

  testWidgets('proof request shows loading then displays image proof',
      (tester) async {
    final adapter = _ProofAdapter()
      ..pending = Completer<ResponseBody>();
    await _registerProofClient(adapter);
    await _openSheet(tester, {
      'id': 9,
      'amount': 120,
      'approved': 1,
      'has_payout_proof': true,
    });

    await tester.tap(find.text('view_transfer_proof'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
        tester
            .widget<OutlinedButton>(find.byType(OutlinedButton))
            .onPressed,
        isNull);

    final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    adapter.pending!.complete(ResponseBody.fromBytes(png, 200, headers: {
      Headers.contentTypeHeader: ['image/png']
    }));
    await tester.pumpAndSettle();

    expect(adapter.requests.single.path,
        '/api/v3/seller/balance/withdrawals/9/proof');
    expect(adapter.requests.single.responseType, ResponseType.bytes);
    expect(find.text('view_transfer_proof'), findsNothing);
    expect(find.text('transfer_proof_unavailable'), findsNothing);
    expect(find.byType(Image), findsWidgets);
  });

  testWidgets('empty proof bytes show the unavailable error', (tester) async {
    final adapter = _ProofAdapter()..bytes = const [];
    await _registerProofClient(adapter);
    await _openSheet(tester, {
      'id': 11,
      'amount': 40,
      'approved': 1,
      'has_payout_proof': true,
    });

    await tester.tap(find.text('view_transfer_proof'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('transfer_proof_unavailable'), findsOneWidget);
    expect(find.text('view_transfer_proof'), findsOneWidget);
    expect(
        tester
            .widget<OutlinedButton>(find.byType(OutlinedButton))
            .onPressed,
        isNotNull);
  });

  testWidgets('failed proof request shows the unavailable error', (tester) async {
    final adapter = _ProofAdapter()..fail = true;
    await _registerProofClient(adapter);
    await _openSheet(tester, {
      'id': 12,
      'amount': 40,
      'approved': 1,
      'has_payout_proof': true,
    });

    await tester.tap(find.text('view_transfer_proof'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('transfer_proof_unavailable'), findsOneWidget);
    expect(find.text('view_transfer_proof'), findsOneWidget);
  });
}
