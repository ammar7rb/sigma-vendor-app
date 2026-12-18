import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/withdraw_model.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/transaction/controllers/transaction_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/domain/services/wallet_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show Get, navigatorKey;

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale);
  @override
  String? translate(String? key) => key;
}

class _TestLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _TestLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_TestLabels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

ApiResponse _ok() => ApiResponse.withSuccess(Response(
    requestOptions: RequestOptions(path: '/withdraw'),
    statusCode: 200,
    data: {}));

class _WalletServiceFake implements WalletServiceInterface {
  final withdrawCalls = <({
    List<String?> keys,
    List<String> values,
    int? id,
    String balance,
  })>[];
  final updateCalls = <({
    List<String?> keys,
    List<String> values,
    int? id,
    String balance,
    int requestId,
  })>[];
  Completer<dynamic>? withdrawPending;
  dynamic withdrawResponse;
  dynamic updateResponse;

  @override
  Future<dynamic> withdrawBalance(
      List<String?> typeKey, List<String> typeValue, int? id,
      String balance) {
    withdrawCalls.add((
      keys: List<String?>.of(typeKey),
      values: List<String>.of(typeValue),
      id: id,
      balance: balance,
    ));
    if (withdrawPending != null) return withdrawPending!.future;
    return Future.value(withdrawResponse ?? _ok());
  }

  @override
  Future<dynamic> updateWithdrawRequest(List<String?> typeKey,
      List<String> typeValue, int? methodId, String balance,
      int requestId) {
    updateCalls.add((
      keys: List<String?>.of(typeKey),
      values: List<String>.of(typeValue),
      id: methodId,
      balance: balance,
      requestId: requestId,
    ));
    return Future.value(updateResponse ?? _ok());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _ShopFake extends ChangeNotifier implements ShopController {
  @override
  ShopModel? shopModel;
  final List<String> calls = [];
  @override
  void updateTutorialFlow(String key) {
    calls.add('flow:$key');
  }

  @override
  Future<void> updateSetupGuideApp(String key, int value) async {
    calls.add('guide:$key:$value');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _TransactionFake extends ChangeNotifier implements TransactionController {
  final List<String> calls = [];
  @override
  Future<void> getTransactionList(
      BuildContext context, dynamic status, dynamic from, dynamic to) async {
    calls.add('$status|$from|$to');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _ProfileFake extends ChangeNotifier implements ProfileController {
  final List<String> calls = [];
  @override
  Future<ResponseModel> getSellerInfo() async {
    calls.add('getSellerInfo');
    return ResponseModel(true, 'ok');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Host {
  _Host(this.shop, this.transactions, this.profile);
  final _ShopFake shop;
  final _TransactionFake transactions;
  final _ProfileFake profile;
}

Future<_Host> _pump(WidgetTester tester, {ShopModel? shopModel}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final shop = _ShopFake()..shopModel = shopModel;
  final transactions = _TransactionFake();
  final profile = _ProfileFake();
  addTearDown(shop.dispose);
  addTearDown(transactions.dispose);
  addTearDown(profile.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ShopController>.value(value: shop),
        ChangeNotifierProvider<TransactionController>.value(
            value: transactions),
        ChangeNotifierProvider<ProfileController>.value(value: profile),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: const [
          _TestLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const Scaffold(body: Text('Home')),
      ),
    ),
  );
  return _Host(shop, transactions, profile);
}

Future<void> _pushSecondPage(WidgetTester tester) async {
  Navigator.of(navigatorKey.currentContext!).push(
    MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Withdraw'))),
  );
  await tester.pumpAndSettle();
  expect(find.text('Withdraw'), findsOneWidget);
}

List<Map<String, dynamic>> _mockToastChannel() {
  const toastChannel = MethodChannel('PonnamKarthik/fluttertoast');
  final calls = <Map<String, dynamic>>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(toastChannel, (call) async {
    if (call.method == 'showToast') {
      calls.add(Map<String, dynamic>.from(call.arguments as Map));
    }
    return true;
  });
  addTearDown(() => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .setMockMethodCallHandler(toastChannel, null));
  return calls;
}

void main() {
  testWidgets('updateBalance sends saved method info and refreshes wallet',
      (tester) async {
    final service = _WalletServiceFake()..withdrawPending = Completer<dynamic>();
    final host = await _pump(
      tester,
      shopModel: ShopModel(setupGuideApp: {'withdraw_setup': 0}),
    );
    final controller =
        WalletController(walletServiceInterface: service);
    addTearDown(controller.dispose);
    controller.methodSelected = MethodModel(
      id: 7,
      type: 'my_methods',
      methodInfo: {'account_number': '123', 'holder': 'Ali'},
    );
    await _pushSecondPage(tester);
    var notifications = 0;
    controller.addListener(() => notifications++);

    final pending = controller.updateBalance('50', Get.context!);
    expect(controller.isLoading, isTrue);
    expect(notifications, 1);
    service.withdrawPending!.complete(_ok());
    final result = await pending;
    await tester.pumpAndSettle();

    expect(result, isA<ApiResponse>());
    expect(result.error, isNull);
    expect(service.withdrawCalls.single.keys, ['account_number', 'holder']);
    expect(service.withdrawCalls.single.values, ['123', 'Ali']);
    expect(service.withdrawCalls.single.id, 7);
    expect(service.withdrawCalls.single.balance, '50');
    expect(controller.inputValueList, isEmpty);
    expect(controller.inputFieldControllerList, isEmpty);
    expect(controller.isLoading, isFalse);
    expect(host.transactions.calls, ['all||']);
    expect(host.profile.calls, ['getSellerInfo']);
    expect(host.shop.calls,
        ['flow:withdraw_setup', 'guide:withdraw_setup:1']);
    expect(find.text('Withdraw'), findsNothing);
    expect(find.text('withdraw_request_sent_successfully'), findsOneWidget);
    expect(notifications, greaterThanOrEqualTo(3));
  });

  testWidgets('updateBalance collects trimmed other-method fields',
      (tester) async {
    final service = _WalletServiceFake();
    final host = await _pump(
      tester,
      shopModel: ShopModel(setupGuideApp: {'withdraw_setup': 1}),
    );
    final controller =
        WalletController(walletServiceInterface: service);
    addTearDown(controller.dispose);
    controller.methodSelected = MethodModel(id: 8, type: 'other');
    controller.keyList = ['account', 'name'];
    final fields = [
      TextEditingController(text: ' 12345 '),
      TextEditingController(text: ' Ali '),
    ];
    addTearDown(() {
      for (final field in fields) {
        field.dispose();
      }
    });
    controller.inputFieldControllerList = List.of(fields);
    await _pushSecondPage(tester);

    await controller.updateBalance('20', Get.context!);
    await tester.pumpAndSettle();

    expect(service.withdrawCalls.single.keys, ['account', 'name']);
    expect(service.withdrawCalls.single.values, ['12345', 'Ali']);
    expect(service.withdrawCalls.single.id, 8);
    expect(service.withdrawCalls.single.balance, '20');
    expect(controller.inputFieldControllerList, isEmpty);
    expect(host.shop.calls, isEmpty);
    expect(host.transactions.calls, ['all||']);
    expect(host.profile.calls, ['getSellerInfo']);
    expect(find.text('Withdraw'), findsNothing);
  });

  testWidgets('updateBalance error shows toast and keeps the page open',
      (tester) async {
    final toastCalls = _mockToastChannel();
    final service = _WalletServiceFake()
      ..withdrawResponse = ApiResponse.withError('Insufficient balance');
    final host = await _pump(tester);
    final controller =
        WalletController(walletServiceInterface: service);
    addTearDown(controller.dispose);
    controller.methodSelected = MethodModel(
      id: 7,
      type: 'my_methods',
      methodInfo: {'account_number': '123'},
    );
    await _pushSecondPage(tester);

    final result = await controller.updateBalance('50', Get.context!);
    await tester.pump();

    expect(result.error, 'Insufficient balance');
    expect(controller.isLoading, isFalse);
    expect(toastCalls.single['msg'], 'Insufficient balance');
    expect(host.transactions.calls, isEmpty);
    expect(host.profile.calls, isEmpty);
    expect(find.text('Withdraw'), findsOneWidget);
    expect(find.text('withdraw_request_sent_successfully'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets(
      'updateWithdrawRequest sends fields, refreshes wallet and closes page',
      (tester) async {
    final service = _WalletServiceFake();
    final host = await _pump(tester);
    final controller =
        WalletController(walletServiceInterface: service);
    addTearDown(controller.dispose);
    controller.methodSelected = MethodModel(id: 9, type: 'other');
    controller.keyList = ['account'];
    final fields = [TextEditingController(text: ' 777 ')];
    addTearDown(() {
      for (final field in fields) {
        field.dispose();
      }
    });
    controller.inputFieldControllerList = List.of(fields);
    await _pushSecondPage(tester);

    final result = await controller.updateWithdrawRequest('75', 33, Get.context!);
    await tester.pumpAndSettle();

    expect(result.error, isNull);
    expect(service.updateCalls.single.keys, ['account']);
    expect(service.updateCalls.single.values, ['777']);
    expect(service.updateCalls.single.id, 9);
    expect(service.updateCalls.single.balance, '75');
    expect(service.updateCalls.single.requestId, 33);
    expect(service.withdrawCalls, isEmpty);
    expect(controller.inputValueList, isEmpty);
    expect(controller.inputFieldControllerList, isEmpty);
    expect(controller.isLoading, isFalse);
    expect(host.transactions.calls, ['all||']);
    expect(host.profile.calls, ['getSellerInfo']);
    expect(host.shop.calls, isEmpty);
    expect(find.text('Withdraw'), findsNothing);
    expect(find.text('withdraw_request_updated_successfully'), findsOneWidget);
  });

  testWidgets('updateWithdrawRequest error shows toast and resets loading',
      (tester) async {
    final toastCalls = _mockToastChannel();
    final service = _WalletServiceFake()
      ..updateResponse = ApiResponse.withError('Request is locked');
    final host = await _pump(tester);
    final controller =
        WalletController(walletServiceInterface: service);
    addTearDown(controller.dispose);
    controller.methodSelected = MethodModel(
      id: 9,
      type: 'my_methods',
      methodInfo: {'account': '777'},
    );
    await _pushSecondPage(tester);

    final result = await controller.updateWithdrawRequest('75', 33, Get.context!);
    await tester.pump();

    expect(result.error, 'Request is locked');
    expect(controller.isLoading, isFalse);
    expect(toastCalls.single['msg'], 'Request is locked');
    expect(host.transactions.calls, isEmpty);
    expect(host.profile.calls, isEmpty);
    expect(find.text('Withdraw'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });
}
