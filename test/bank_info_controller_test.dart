import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/bank_info/controllers/bank_info_controller.dart';
import 'package:sixvalley_vendor_app/features/bank_info/domain/services/bank_info_service_interface.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_body.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_info.dart';

ApiResponse _ok(dynamic data, [int status = 200]) => ApiResponse.withSuccess(
    Response(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: status,
        data: data));

class _BankService extends Fake implements BankInfoServiceInterface {
  final List<String?> chartFilters = [];
  final List<String?> orderFilters = [];
  final List<ProfileInfoModel> updateModels = [];
  final List<ProfileBody> updateBodies = [];
  final List<String> updateTokens = [];
  ProfileInfoModel? bankList;
  ApiResponse? chartResponse;
  ApiResponse? filterResponse;
  ResponseModel updateResponse = ResponseModel(true, 'ok');

  @override
  Future<dynamic> getBankList() => Future.value(bankList);

  @override
  Future<dynamic> chartFilterData(String? type) {
    chartFilters.add(type);
    return Future.value(chartResponse ??
        _ok({'seller_earn': [], 'commission_earn': []}));
  }

  @override
  Future<dynamic> updateBank(
      ProfileInfoModel userInfoModel, ProfileBody seller, String token) {
    updateModels.add(userInfoModel);
    updateBodies.add(seller);
    updateTokens.add(token);
    return Future.value(updateResponse);
  }

  @override
  String getBankToken() => 'bank-token';

  @override
  Future<dynamic> getOrderFilterData(String? type) {
    orderFilters.add(type);
    return Future.value(filterResponse ?? _ok({}));
  }
}

Future<BuildContext> _pumpContext(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(
    home: Scaffold(body: SizedBox()),
  ));
  return tester.element(find.byType(SizedBox));
}

void main() {
  late _BankService service;
  late BankInfoController controller;

  setUp(() {
    service = _BankService();
    controller = BankInfoController(bankInfoServiceInterface: service);
  });

  tearDown(() {
    controller.dispose();
  });

  testWidgets('initial state exposes defaults for all view fields',
      (tester) async {
    expect(controller.bankInfo, isNull);
    expect(controller.userEarnings, isNull);
    expect(controller.userCommissions, isNull);
    expect(controller.analyticsName, '');
    expect(controller.analyticsIndex, 0);
    expect(controller.isLoading, isFalse);
    expect(controller.businessAnalyticsFilterData, isNull);
    expect(controller.revenueFilterTypeIndex, 0);
    expect(controller.revenueFilterType, '');
    expect(controller.showWarning, isTrue);
    expect(controller.earnings, isEmpty);
    expect(controller.commission, isEmpty);
    expect(controller.lim, 0.0);
    expect(controller.getBankToken(), 'bank-token');
  });

  testWidgets('simple setters update state and only notify when requested',
      (tester) async {
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.setWarningValue(false);
    expect(controller.showWarning, isFalse);
    expect(notifications, 0);
    controller.setWarningValue(true, isUpdate: true);
    expect(controller.showWarning, isTrue);
    expect(notifications, 1);

    controller.setRevenueFilterType(2, false);
    expect(controller.revenueFilterTypeIndex, 2);
    expect(notifications, 1);
    controller.setRevenueFilterType(1, true);
    expect(controller.revenueFilterTypeIndex, 1);
    expect(notifications, 2);

    controller.setAnalyticsFilterType(3, false);
    expect(controller.analyticsIndex, 3);
    expect(notifications, 2);
    controller.setAnalyticsFilterType(4, true);
    expect(controller.analyticsIndex, 4);
    expect(notifications, 3);
  });

  testWidgets('setRevenueFilterName maps the period to the chart filter key',
      (tester) async {
    await _pumpContext(tester);

    final values = <String, String?>{
      'this_year': 'yearEarn',
      'this_month': 'MonthEarn',
      'this_week': 'WeekEarn',
      'custom': null,
    };
    for (final entry in values.entries) {
      service.chartFilters.clear();
      controller.setRevenueFilterName(tester.element(find.byType(SizedBox)),
          entry.key, false);
      expect(controller.revenueFilterType, entry.key);
      await tester.pump();
      expect(service.chartFilters, [entry.value], reason: entry.key);
    }
  });

  testWidgets('setRevenueFilterName notifies synchronously only when notify',
      (tester) async {
    await _pumpContext(tester);
    final context = tester.element(find.byType(SizedBox));
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.setRevenueFilterName(context, 'this_month', false);
    expect(notifications, 0);
    await tester.pump();
    expect(notifications, 1);

    controller.setRevenueFilterName(context, 'this_year', true);
    expect(notifications, 2);
    await tester.pump();
    expect(notifications, 3);
  });

  testWidgets('getDashboardRevenueData parses seller and commission earnings',
      (tester) async {
    await _pumpContext(tester);
    final context = tester.element(find.byType(SizedBox));
    service.chartResponse = _ok({
      'seller_earn': [100, '250.5', 50],
      'commission_earn': [10, 20.5],
    });
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getDashboardRevenueData(context, 'MonthEarn');

    expect(service.chartFilters, ['MonthEarn']);
    expect(controller.earnings, [100, '250.5', 50]);
    expect(controller.commission, [10, 20.5]);
    expect(controller.userEarnings, [0, 100.0, 250.5, 50.0]);
    expect(controller.userCommissions, [0, 10.0, 20.5]);
    expect(controller.lim, 250.5);
    expect(notifications, 1);
  });

  testWidgets('getDashboardRevenueData uses commission max as limit when larger',
      (tester) async {
    await _pumpContext(tester);
    final context = tester.element(find.byType(SizedBox));
    service.chartResponse = _ok({
      'seller_earn': [5],
      'commission_earn': [100, 300],
    });

    await controller.getDashboardRevenueData(context, null);

    expect(controller.userEarnings, [0, 5.0]);
    expect(controller.userCommissions, [0, 100.0, 300.0]);
    expect(controller.lim, 300.0);
  });

  testWidgets('getDashboardRevenueData handles empty series and error response',
      (tester) async {
    await _pumpContext(tester);
    final context = tester.element(find.byType(SizedBox));

    await controller.getDashboardRevenueData(context, null);
    expect(controller.userEarnings, [0]);
    expect(controller.userCommissions, [0]);
    expect(controller.lim, 0.0);

    service.chartResponse = _ok({'seller_earn': [9], 'commission_earn': [1]});
    await controller.getDashboardRevenueData(context, null);
    expect(controller.lim, 9.0);

    service.chartResponse = ApiResponse.withError('server failed');
    var notifications = 0;
    controller.addListener(() => notifications++);
    await controller.getDashboardRevenueData(context, null);
    expect(controller.userEarnings, [0, 9.0]);
    expect(controller.userCommissions, [0, 1.0]);
    expect(controller.lim, 9.0);
    expect(notifications, 1);
  });

  testWidgets('getBankInfo toggles loading around the bank request',
      (tester) async {
    await _pumpContext(tester);
    final context = tester.element(find.byType(SizedBox));
    final bank = ProfileInfoModel(
      id: 4,
      bankName: 'NBE',
      branch: 'Dokki',
      holderName: 'Sara',
      accountNo: '123',
    );
    service.bankList = bank;
    final events = <bool>[];
    controller.addListener(() => events.add(controller.isLoading));

    final future = controller.getBankInfo(context);
    expect(controller.isLoading, isTrue);
    await future;
    expect(controller.isLoading, isFalse);
    expect(controller.bankInfo, same(bank));
    expect(events, [true, false]);
  });

  testWidgets('updateBankInfo forwards arguments and toggles loading',
      (tester) async {
    await _pumpContext(tester);
    final context = tester.element(find.byType(SizedBox));
    final model = ProfileInfoModel(bankName: 'Old');
    final body = ProfileBody(
      sMethod: '_put',
      fName: 'Sara',
      lName: 'Ali',
      bankName: 'New',
    );
    service.updateResponse = ResponseModel(false, 'failed');
    final events = <bool>[];
    controller.addListener(() => events.add(controller.isLoading));

    final response =
        await controller.updateBankInfo(context, model, body, 'token-1');

    expect(service.updateModels.single, same(model));
    expect(service.updateBodies.single, same(body));
    expect(service.updateTokens, ['token-1']);
    expect(response, same(service.updateResponse));
    expect(response?.isSuccess, isFalse);
    expect(response?.message, 'failed');
    expect(events, [true, false]);
  });

  testWidgets('getAnalyticsFilterData parses counts and resets on filter type',
      (tester) async {
    await _pumpContext(tester);
    final context = tester.element(find.byType(SizedBox));
    service.filterResponse = _ok({
      'pending': 1,
      'confirmed': 2,
      'processing': 3,
      'out_for_delivery': 4,
      'delivered': 5,
      'canceled': 6,
      'returned': 7,
      'failed': 8,
    });
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getAnalyticsFilterData(context, 'weekly');

    expect(service.orderFilters, ['weekly']);
    expect(controller.isLoading, isFalse);
    expect(notifications, 1);
    final data = controller.businessAnalyticsFilterData!;
    expect(data.pending, 1);
    expect(data.confirmed, 2);
    expect(data.processing, 3);
    expect(data.outForDelivery, 4);
    expect(data.delivered, 5);
    expect(data.canceled, 6);
    expect(data.returned, 7);
    expect(data.failed, 8);

    controller.setAnalyticsFilterType(2, false);
    expect(controller.analyticsIndex, 2);
    expect(controller.businessAnalyticsFilterData, same(data));
    expect(notifications, 1);

    controller.setAnalyticsFilterType(5, true);
    expect(controller.analyticsIndex, 5);
    expect(controller.businessAnalyticsFilterData, isNull);
    expect(notifications, 2);
  });

  testWidgets('getAnalyticsFilterData keeps previous data on error response',
      (tester) async {
    await _pumpContext(tester);
    final context = tester.element(find.byType(SizedBox));
    service.filterResponse = _ok({'pending': 4});
    await controller.getAnalyticsFilterData(context, 'daily');
    final previous = controller.businessAnalyticsFilterData;

    service.filterResponse = ApiResponse.withError('server failed');
    var notifications = 0;
    controller.addListener(() => notifications++);
    await controller.getAnalyticsFilterData(context, 'monthly');

    expect(controller.isLoading, isFalse);
    expect(controller.businessAnalyticsFilterData, same(previous));
    expect(controller.businessAnalyticsFilterData?.pending, 4);
    expect(service.orderFilters, ['daily', 'monthly']);
    expect(notifications, 1);
  });

  testWidgets('setAnalyticsFilterName stores name and requests filter data',
      (tester) async {
    await _pumpContext(tester);
    final context = tester.element(find.byType(SizedBox));
    service.filterResponse = _ok({'processing': 7});
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.setAnalyticsFilterName(context, 'this_week', false);
    expect(controller.analyticsName, 'this_week');
    expect(notifications, 0);
    await tester.pump();
    expect(service.orderFilters, ['this_week']);
    expect(controller.businessAnalyticsFilterData?.processing, 7);
    expect(notifications, 1);
  });
}
