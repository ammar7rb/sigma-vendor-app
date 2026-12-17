import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/vacation_model.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/withdrawal_method_model.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/services/shop_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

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

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final int _statusCode;
  final List<List<int>> _chunks;
  _FakeHttpClientResponse(this._statusCode, [this._chunks = const []]);

  @override
  int get statusCode => _statusCode;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable(_chunks).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeShopService implements ShopServiceInterface {
  ApiResponse? shopResponse;
  ApiResponse? withdrawalListResponse;
  ApiResponse? addPaymentResponse;
  ApiResponse? paymentInfoListResponse;
  HttpClientResponse? downloadResponse;
  WithdrawAddModel? lastAddedModel;
  bool? lastIsUpdate;
  int paymentListCalls = 0;

  @override
  Future<ApiResponse> getShop() async =>
      shopResponse ??
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/shop'),
        statusCode: 200,
        data: {
          'id': 7,
          'name': 'Sigma Med',
          'address': 'Cairo',
          'contact': '+201012345678',
          'rating': 4.5,
          'rating_count': 12,
          'temporary_close': false,
          'vacation_status': false,
          'vacation_duration_type': 'one_day',
          'vacation_start_date': null,
          'vacation_end_date': null,
          'stock_limit': 5,
        },
      ));

  @override
  Future<dynamic> updateShop(
    ShopModel userInfoModel,
    File? file,
    XFile? shopBanner,
    XFile? secondaryBanner,
    XFile? offerBanner, {
    String? minimumOrderAmount,
    String? freeDeliveryStatus,
    String? freeDeliveryOverAmount,
    String? taxIdentificationNumber,
    String? tinExpireDate,
    String? stockLimit,
    XFile? tinCertificate,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<ApiResponse> vacation(VacationModel vacationModel) async =>
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/vacation'),
        statusCode: 200,
        data: {},
      ));

  @override
  Future<ApiResponse> temporaryClose(int status) async =>
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/temp-close'),
        statusCode: 200,
        data: {},
      ));

  @override
  Future<ApiResponse> getPaymentWithdrawalMethodList() async =>
      withdrawalListResponse ??
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/withdraw-methods'),
        statusCode: 200,
        data: {
          'total_size': 1,
          'limit': 10,
          'offset': 1,
          'data': [
            {
              'id': 3,
              'method_name': 'Instapay',
              'method_fields': [
                {
                  'input_type': 'string',
                  'input_name': 'account_handle',
                  'placeholder': 'user@instapay',
                  'is_required': 1,
                },
                {
                  'input_type': 'phone',
                  'input_name': 'wallet_phone',
                  'placeholder': '010...',
                  'is_required': 1,
                },
              ],
            },
          ],
        },
      ));

  @override
  Future<ApiResponse> addPaymentInfo(
    WithdrawAddModel withdrawAddModel,
    bool isUpdate,
  ) async {
    lastAddedModel = withdrawAddModel;
    lastIsUpdate = isUpdate;
    return addPaymentResponse ??
        ApiResponse.withSuccess(Response(
          requestOptions: RequestOptions(path: '/payment-add'),
          statusCode: 200,
          data: {'message': 'ok'},
        ));
  }

  @override
  Future<ApiResponse> getPaymentInfoList(int? offset) async {
    paymentListCalls++;
    return paymentInfoListResponse ??
        ApiResponse.withSuccess(Response(
          requestOptions: RequestOptions(path: '/payment-list'),
          statusCode: 200,
          data: {
            'total_size': 0,
            'limit': 10,
            'offset': offset ?? 1,
            'data': [],
          },
        ));
  }

  @override
  Future<ApiResponse> updateConfigStatus(bool status, int id) async =>
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/status'),
        statusCode: 200,
        data: {},
      ));

  @override
  Future<ApiResponse> deletePaymentMethod(int id) async =>
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/delete'),
        statusCode: 200,
        data: {},
      ));

  @override
  Future<ApiResponse> setDefaultPaymentMethod(int id) async =>
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/default'),
        statusCode: 200,
        data: {},
      ));

  @override
  Future<ApiResponse> updateSetupGuideApp(String key, int value) async =>
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/guide'),
        statusCode: 200,
        data: {},
      ));

  @override
  Future<HttpClientResponse> downloadTinCertificate(String url) async =>
      downloadResponse ?? _FakeHttpClientResponse(404);
}

void main() {
  test('ShopController loads shop info and withdrawal methods cleanly',
      () async {
    final service = _FakeShopService();
    final controller = ShopController(shopServiceInterface: service);
    addTearDown(controller.dispose);

    final shopRes = await controller.getShopInfo();
    expect(shopRes.isSuccess, isTrue);
    expect(controller.shopModel?.name, 'Sigma Med');
    expect(controller.vacationModel?.vacationDurationType, 'one_day');

    final methodRes = await controller.getPaymentWithdrawalMethodList();
    expect(methodRes.isSuccess, isTrue);
    expect(controller.getPaymentMethodId('Instapay'), 3);

    controller.setSelectedPaymentMethod('Instapay');
    expect(controller.selectedPaymentMethod, 'Instapay');
    expect(controller.paymentMethodFields.length, 2);
    expect(controller.paymentMethodFields.first.textEditingController, isNotNull);

    controller.setPaymentStatus(false);
    expect(controller.selectedPaymentStatus, isFalse);

    controller.resetPaymentInfoData();
    expect(controller.selectedPaymentMethod, '');
    expect(controller.paymentMethodFields, isEmpty);
  });

  testWidgets(
      'ShopController.selectDateTime picks start and end dates, switches 24h to custom, and clears earlier end date',
      (tester) async {
    final service = _FakeShopService();
    final controller = ShopController(shopServiceInterface: service);
    addTearDown(controller.dispose);
    await controller.getShopInfo();

    late BuildContext hostContext;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: const [
          _TestLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: Builder(
            builder: (ctx) {
              hostContext = ctx;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await tester.pump();

    final baseStart = DateTime.now().add(const Duration(days: 2));
    controller.selectDateTime('start', true, hostContext, dateTime: baseStart);
    await tester.pumpAndSettle();

    // Confirm date picker
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Confirm time picker
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(controller.vacationDurationType, 'custom');
    expect(controller.startDateTime, isNotNull);
    expect(controller.startDateTime!.year, baseStart.year);
    expect(controller.startDateTime!.month, baseStart.month);
    expect(controller.startDateTime!.day, baseStart.day);
    expect(controller.vacationModel?.vacationStartDate,
        controller.startDateTime.toString());

    // Now pick an end date after start
    final baseEnd = baseStart.add(const Duration(days: 3));
    controller.selectDateTime('end', false, hostContext, dateTime: baseEnd);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(controller.endDateTime, isNotNull);
    expect(controller.vacationModel?.vacationEndDate,
        controller.endDateTime.toString());

    // Now pick a start date AFTER endDateTime -> endDateTime must be cleared.
    final laterStart = controller.endDateTime!.add(const Duration(days: 2));
    controller.selectDateTime('start', false, hostContext, dateTime: laterStart);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(controller.endDateTime, isNull);
    expect(controller.vacationModel?.vacationEndDate, isNull);
  });

  testWidgets(
      'ShopController.previewDownload handles non-200 failure by stopping loading, showing error snackbar, and popping route',
      (tester) async {
    const permissionChannel =
        MethodChannel('flutter.baseflow.com/permissions/methods');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, (call) async {
      if (call.method == 'checkPermissionStatus') return 1; // granted
      if (call.method == 'requestPermissions') return {15: 1};
      return 1;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, null));

    final service = _FakeShopService()
      ..downloadResponse = _FakeHttpClientResponse(404);
    final controller = ShopController(shopServiceInterface: service);
    addTearDown(controller.dispose);

    var poppedSecondPage = false;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        localizationsDelegates: const [
          _TestLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Navigator.of(context)
                    .push(MaterialPageRoute(
                        builder: (_) => const Scaffold(body: Text('TinPage'))))
                    .then((_) => poppedSecondPage = true);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('TinPage'), findsOneWidget);

    controller.previewDownload(
      url: 'https://example.test/tin.pdf',
      fileName: 'tin.pdf',
    );
    await tester.pumpAndSettle();

    expect(controller.isDownloadLoading, isFalse);
    expect(poppedSecondPage, isTrue);
    expect(find.text('file_download_failed'), findsOneWidget);
  });

  test('ShopController.previewDownload response stream helper check via fake bytes', () {
    // Sanity check that fake HttpClientResponse streams bytes as expected.
    final res = _FakeHttpClientResponse(200, [utf8.encode('pdf-bytes')]);
    expect(res.statusCode, 200);
  });
}
