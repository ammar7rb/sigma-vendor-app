import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/auction_product_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/enum/auction_status.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_filter_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/services/auction_product_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

ApiResponse _ok(dynamic data) => ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/fixture'),
      statusCode: 200,
      data: data,
    ));

ApiResponse _status(int code, dynamic data, {dynamic error}) => ApiResponse(
      Response(
        requestOptions: RequestOptions(path: '/fixture'),
        statusCode: code,
        data: data,
      ),
      error,
    );

class _KeyLabels extends AppLocalization {
  _KeyLabels(super.locale);

  @override
  String? translate(String? key) => key;
}

class _KeyLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _KeyLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_KeyLabels(locale));
  @override
  bool shouldReload(_KeyLabelsDelegate oldDelegate) => false;
}

class _AuctionService extends Fake implements AuctionProductServiceInterface {
  @override
  Future<dynamic> getAuctionInvoice(int auctionId) async => throw StateError('offline');

  final List<Map<String, dynamic>> auctionListCalls = [];
  final List<Map<String, dynamic>> requestListCalls = [];
  ApiResponse? auctionListResponse;
  ApiResponse? requestListResponse;
  Completer<ApiResponse>? auctionListCompleter;
  Completer<ApiResponse>? requestListCompleter;

  @override
  Future<dynamic> getAuctionList({
    required int offset,
    String auctionStatus = '',
    String search = '',
    int limit = 10,
    Map<String, dynamic> extraParams = const {},
  }) {
    auctionListCalls.add({
      'offset': offset,
      'auctionStatus': auctionStatus,
      'search': search,
      'limit': limit,
      'extraParams': Map<String, dynamic>.from(extraParams),
    });
    if (auctionListCompleter != null) return auctionListCompleter!.future;
    return Future<dynamic>.value(auctionListResponse);
  }

  @override
  Future<dynamic> getAuctionProductList({
    required int offset,
    required String approvalStatus,
    int limit = 10,
  }) {
    requestListCalls.add({
      'offset': offset,
      'approvalStatus': approvalStatus,
      'limit': limit,
    });
    if (requestListCompleter != null) return requestListCompleter!.future;
    return Future<dynamic>.value(requestListResponse);
  }
}

Map<String, dynamic> _productJson(int id, String name) => {
      'id': id,
      'name': name,
      'thumbnail_full_url': {
        'key': '/img/$id.png',
        'path': '/img/$id.png',
        'status': 200,
      },
    };

Map<String, dynamic> _listJson({
  required int totalSize,
  required int offset,
  required List<Map<String, dynamic>> products,
  Map<String, dynamic>? counts,
}) =>
    {
      'total_size': totalSize,
      'limit': 10,
      'offset': offset,
      'products': products,
      if (counts != null) 'counts': counts,
    };

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(
    navigatorKey: navigatorKey,
    locale: const Locale('en'),
    supportedLocales: const [Locale('en')],
    localizationsDelegates: const [_KeyLabelsDelegate()],
    home: const Scaffold(body: SizedBox()),
  ));
}

Future<void> _clearSnackBar(WidgetTester tester) async {
  final context = navigatorKey.currentContext;
  if (context != null) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
  }
  await tester.pump();
}

void main() {
  testWidgets('failed invoice releases the loading flag', (tester) async {
    await _pumpApp(tester);
    final controller = AuctionProductController(auctionProductServiceInterface: _AuctionService());
    addTearDown(controller.dispose);
    final states = <bool>[];
    controller.addListener(() => states.add(controller.isInvoiceLoading));
    final result = await controller.getAuctionInvoice(1);
    expect(result.response, isNull);
    expect(states, [true, false]);
    await tester.pumpAndSettle();
  });

  testWidgets('getAuctionList reloads first page, sets loading and applies filters',
      (tester) async {
    await _pumpApp(tester);
    final service = _AuctionService();
    final controller =
        AuctionProductController(auctionProductServiceInterface: service);
    addTearDown(controller.dispose);

    service.auctionListResponse = _ok(_listJson(
      totalSize: 3,
      offset: 1,
      products: [_productJson(1, 'First'), _productJson(2, 'Second')],
    ));
    await controller.getAuctionList(tabIndex: 0, offset: 1);
    expect(controller.auctionListModel?.products?.map((p) => p.name).toList(),
        ['First', 'Second']);
    expect(controller.auctionListModel?.totalSize, 3);
    expect(controller.isAuctionListLoading, isFalse);
    expect(service.auctionListCalls.single, {
      'offset': 1,
      'auctionStatus': '',
      'search': '',
      'limit': 10,
      'extraParams': {
        'active_status': ['active'],
      },
    });

    // Reload clears the current model and notifies before the response arrives.
    service.auctionListCompleter = Completer<ApiResponse>();
    var notifications = 0;
    controller.addListener(() => notifications++);
    final future =
        controller.getAuctionList(tabIndex: 0, offset: 1, reload: true);
    expect(controller.isAuctionListLoading, isTrue);
    expect(controller.auctionListModel, isNull);
    expect(notifications, 1);

    service.auctionListCompleter!.complete(_ok(_listJson(
      totalSize: 1,
      offset: 1,
      products: [_productJson(5, 'Reloaded')],
      counts: {'live': 2, 'pending': 1},
    )));
    await future;
    expect(controller.isAuctionListLoading, isFalse);
    expect(controller.auctionListModel?.products?.single.name, 'Reloaded');
    expect(controller.auctionCounts?.live, 2);
    expect(notifications, 2);
    service.auctionListCompleter = null;

    // isUpdate:false skips the initial notification.
    notifications = 0;
    service.auctionListResponse = _ok(_listJson(
      totalSize: 1,
      offset: 1,
      products: [_productJson(7, 'Quiet')],
    ));
    await controller.getAuctionList(tabIndex: 0, offset: 1, isUpdate: false);
    expect(notifications, 1);
    expect(controller.auctionListModel?.products?.single.name, 'Quiet');
    expect(controller.isAuctionListLoading, isFalse);
  });

  testWidgets('getAuctionList appends pages and updates offset and total',
      (tester) async {
    await _pumpApp(tester);
    final service = _AuctionService();
    final controller =
        AuctionProductController(auctionProductServiceInterface: service);
    addTearDown(controller.dispose);
    service.auctionListResponse = _ok(_listJson(
      totalSize: 3,
      offset: 1,
      products: [_productJson(1, 'First'), _productJson(2, 'Second')],
    ));
    await controller.getAuctionList(tabIndex: 0, offset: 1);
    var notifications = 0;
    controller.addListener(() => notifications++);

    service.auctionListCompleter = Completer<ApiResponse>();
    final future = controller.getAuctionList(
      tabIndex: 0,
      offset: 2,
      auctionStatus: 'live',
      search: 'camera',
    );
    expect(controller.isAuctionListLoading, isFalse);
    expect(notifications, 0);
    expect(service.auctionListCalls.last['offset'], 2);
    expect(service.auctionListCalls.last['auctionStatus'], 'live');
    expect(service.auctionListCalls.last['search'], 'camera');
    expect(service.auctionListCalls.last['extraParams'], isEmpty);

    service.auctionListCompleter!.complete(_ok(_listJson(
      totalSize: 3,
      offset: 2,
      products: [_productJson(3, 'Third')],
    )));
    await future;
    expect(controller.auctionListModel?.products?.map((p) => p.name).toList(),
        ['First', 'Second', 'Third']);
    expect(controller.auctionListModel?.offset, 2);
    expect(controller.auctionListModel?.totalSize, 3);
    expect(notifications, 1);
    expect(controller.isAuctionListLoading, isFalse);
  });

  testWidgets('getAuctionList merges filter query params with tab filters',
      (tester) async {
    await _pumpApp(tester);
    final service = _AuctionService();
    final controller =
        AuctionProductController(auctionProductServiceInterface: service);
    addTearDown(controller.dispose);
    service.auctionListResponse = _ok(_listJson(
      totalSize: 0,
      offset: 1,
      products: [],
    ));

    controller.updateFilter(
      0,
      const AuctionFilterParams(
        search: 'ignored',
        sortBy: SortBy.latest,
        selectedBrandIds: {5},
        activeStatuses: {ActiveStatus.active},
      ),
    );
    await controller.getAuctionList(
        tabIndex: 0, offset: 1, auctionStatus: '', search: 'term');
    expect(service.auctionListCalls.last['search'], 'term');
    expect(service.auctionListCalls.last['extraParams'], {
      'sort_by': 'latest',
      'brand_ids': [5],
      'auction_active_status': [1],
      'active_status': ['active'],
    });

    controller.updateFilter(
      1,
      const AuctionFilterParams(
        search: 'ignored',
        selectedAuctionStatuses: {AuctionStatus.live},
      ),
    );
    await controller.getAuctionList(
        tabIndex: 1, offset: 1, auctionStatus: 'live');
    expect(service.auctionListCalls.last['extraParams'], {});

    controller.updateFilter(
      2,
      const AuctionFilterParams(
        selectedAuctionStatuses: {AuctionStatus.upcoming},
        selectedCategoryIds: {9},
      ),
    );
    await controller.getAuctionList(
        tabIndex: 2, offset: 1, auctionStatus: '');
    expect(service.auctionListCalls.last['extraParams'], {
      'auction_status': ['upcoming'],
      'category_ids': [9],
      'active_status': ['active'],
    });
  });

  testWidgets('getAuctionList reports errors and keeps pagination state',
      (tester) async {
    await _pumpApp(tester);
    final service = _AuctionService();
    final controller =
        AuctionProductController(auctionProductServiceInterface: service);
    addTearDown(controller.dispose);
    service.auctionListResponse = _ok(_listJson(
      totalSize: 2,
      offset: 1,
      products: [_productJson(1, 'First')],
    ));
    await controller.getAuctionList(tabIndex: 0, offset: 1);

    service.auctionListResponse = _status(422, {}, error: 'list failed');
    final future = controller.getAuctionList(tabIndex: 0, offset: 2);
    await future;
    await tester.pump();
    expect(controller.isAuctionListLoading, isFalse);
    expect(controller.auctionListModel?.products?.single.name, 'First');
    expect(find.text('list failed'), findsOneWidget);
    await _clearSnackBar(tester);

    service.auctionListResponse = _status(500, {}, error: 'reload failed');
    await controller.getAuctionList(tabIndex: 0, offset: 1, reload: true);
    await tester.pump();
    expect(controller.isAuctionListLoading, isFalse);
    expect(controller.auctionListModel, isNull);
    expect(find.text('reload failed'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  testWidgets('getAuctionProductList loads pending requests and counts',
      (tester) async {
    await _pumpApp(tester);
    final service = _AuctionService();
    final controller =
        AuctionProductController(auctionProductServiceInterface: service);
    addTearDown(controller.dispose);
    service.requestListCompleter = Completer<ApiResponse>();
    var notifications = 0;
    controller.addListener(() => notifications++);

    final future = controller.getAuctionProductList('pending', 1);
    expect(controller.isPendingLoading, isTrue);
    expect(controller.isRejectedLoading, isFalse);
    expect(controller.pendingModel, isNull);
    expect(controller.rejectedModel, isNull);
    expect(notifications, 1);
    expect(service.requestListCalls.single, {
      'offset': 1,
      'approvalStatus': 'pending',
      'limit': 10,
    });

    service.requestListCompleter!.complete(_ok(_listJson(
      totalSize: 3,
      offset: 1,
      products: [_productJson(1, 'Pending one'), _productJson(2, 'Pending two')],
      counts: {'pending': 4, 'rejected': 2, 'live': 1},
    )));
    await future;
    expect(controller.isPendingLoading, isFalse);
    expect(controller.isRejectedLoading, isFalse);
    expect(
      controller.pendingModel?.products?.map((p) => p.name).toList(),
      ['Pending one', 'Pending two'],
    );
    expect(controller.pendingModel?.totalSize, 3);
    expect(controller.auctionRequestCounts?.pending, 4);
    expect(controller.auctionRequestCounts?.rejected, 2);
    expect(notifications, 2);
    service.requestListCompleter = null;

    // Pagination appends to the pending model.
    notifications = 0;
    service.requestListResponse = _ok(_listJson(
      totalSize: 3,
      offset: 2,
      products: [_productJson(3, 'Pending three')],
    ));
    await controller.getAuctionProductList('pending', 2);
    expect(
      controller.pendingModel?.products?.map((p) => p.name).toList(),
      ['Pending one', 'Pending two', 'Pending three'],
    );
    expect(controller.pendingModel?.offset, 2);
    expect(controller.pendingModel?.totalSize, 3);
    expect(controller.pendingModel?.counts?.pending, 4);
    expect(notifications, 1);
    expect(controller.isPendingLoading, isFalse);

    // isUpdate:false skips the initial notification.
    notifications = 0;
    service.requestListResponse = _ok(_listJson(
      totalSize: 1,
      offset: 1,
      products: [_productJson(9, 'Quiet pending')],
    ));
    await controller.getAuctionProductList('pending', 1, isUpdate: false);
    expect(notifications, 1);
    expect(controller.pendingModel?.products?.single.name, 'Quiet pending');
  });

  testWidgets('getAuctionProductList loads rejected requests and paginates',
      (tester) async {
    await _pumpApp(tester);
    final service = _AuctionService();
    final controller =
        AuctionProductController(auctionProductServiceInterface: service);
    addTearDown(controller.dispose);
    service.requestListCompleter = Completer<ApiResponse>();
    var notifications = 0;
    controller.addListener(() => notifications++);

    final future = controller.getAuctionProductList('rejected', 1);
    expect(controller.isRejectedLoading, isTrue);
    expect(controller.isPendingLoading, isFalse);
    expect(controller.rejectedModel, isNull);
    expect(notifications, 1);

    service.requestListCompleter!.complete(_ok(_listJson(
      totalSize: 2,
      offset: 1,
      products: [_productJson(10, 'Rejected one')],
      counts: {'pending': 4, 'rejected': 2},
    )));
    await future;
    expect(controller.isRejectedLoading, isFalse);
    expect(controller.isPendingLoading, isFalse);
    expect(controller.rejectedModel?.products?.single.name, 'Rejected one');
    expect(controller.auctionRequestCounts?.rejected, 2);
    expect(notifications, 2);
    service.requestListCompleter = null;

    notifications = 0;
    service.requestListResponse = _ok(_listJson(
      totalSize: 2,
      offset: 2,
      products: [_productJson(11, 'Rejected two')],
    ));
    await controller.getAuctionProductList('rejected', 2);
    expect(
      controller.rejectedModel?.products?.map((p) => p.name).toList(),
      ['Rejected one', 'Rejected two'],
    );
    expect(controller.rejectedModel?.offset, 2);
    expect(controller.rejectedModel?.totalSize, 2);
    expect(notifications, 1);

    // Any non-pending status goes through the rejected branch.
    service.requestListResponse = _ok(_listJson(
      totalSize: 1,
      offset: 1,
      products: [_productJson(12, 'Approved')],
    ));
    await controller.getAuctionProductList('approved', 1);
    expect(controller.rejectedModel?.products?.single.name, 'Approved');
    expect(controller.isRejectedLoading, isFalse);
  });

  testWidgets('getAuctionProductList reports pending and rejected errors',
      (tester) async {
    await _pumpApp(tester);
    final service = _AuctionService();
    final controller =
        AuctionProductController(auctionProductServiceInterface: service);
    addTearDown(controller.dispose);

    service.requestListResponse = _status(422, {}, error: 'pending failed');
    await controller.getAuctionProductList('pending', 1);
    await tester.pump();
    expect(controller.isPendingLoading, isFalse);
    expect(controller.pendingModel, isNull);
    expect(controller.rejectedModel, isNull);
    expect(find.text('pending failed'), findsOneWidget);
    await _clearSnackBar(tester);

    service.requestListResponse = _ok(_listJson(
      totalSize: 2,
      offset: 1,
      products: [_productJson(20, 'Rejected one')],
    ));
    await controller.getAuctionProductList('rejected', 1);
    service.requestListResponse = _status(500, {}, error: 'rejected failed');
    await controller.getAuctionProductList('rejected', 2);
    await tester.pump();
    expect(controller.isRejectedLoading, isFalse);
    expect(controller.rejectedModel?.products?.single.name, 'Rejected one');
    expect(find.text('rejected failed'), findsOneWidget);
    await _clearSnackBar(tester);
  });

  test('filter helpers cache params per tab and count active filters', () {
    final controller = AuctionProductController(
        auctionProductServiceInterface: _AuctionService());
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    expect(controller.filterParamsForTab(0).activeCountForTab(0), 0);
    expect(controller.activeFilterCountForTab(0), 0);

    controller.updateFilter(
      0,
      const AuctionFilterParams(
        sortBy: SortBy.latest,
        selectedBrandIds: {1, 2},
        selectedAuctionStatuses: {AuctionStatus.live},
      ),
    );
    expect(notifications, 1);
    expect(controller.filterParamsForTab(0).sortBy, SortBy.latest);
    expect(controller.activeFilterCountForTab(0), 3);
    expect(controller.activeFilterCountForTab(3), 0);
    expect(controller.filterParamsForTab(0).activeCountForTab(3), 1);
    expect(controller.filterParamsForTab(4).activeCountForTab(4), 0);

    controller.resetFilter(0);
    expect(notifications, 2);
    expect(controller.filterParamsForTab(0).sortBy, isNull);
    expect(controller.filterParamsForTab(0).selectedBrandIds, isEmpty);
    expect(controller.activeFilterCountForTab(0), 0);
  });
}
