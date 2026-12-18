import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/brand_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/category_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/tax_vat_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/add_auction_product_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/add_auction_product_seo_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/add_auction_product_tab_view.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/auction_info_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/auction_list_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/auction_request_list_screen.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart'
    show Brand, Category;
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;

import 'auction_test_support.dart';

AuctionProduct _existingProduct({int id = 55, bool withSeo = false}) =>
    AuctionProduct(
      id: id,
      name: 'Existing',
      details: 'Existing details',
      shippingFee: 12,
      returnPolicy: 'Return',
      productType: 'physical',
      itemCondition: 'GOOD',
      startingPrice: 100,
      minimumIncrementAmount: 5,
      maximumDecrementAmount: 10,
      thumbnail: 'thumb.png',
      thumbnailFullUrl:
          ImageFullUrl(key: 't', path: 'http://img/thumb.png', status: 200),
      additionalImageFullUrls: [
        ImageFullUrl(key: 'i', path: 'http://img/extra.png', status: 200),
      ],
      category: Category(id: 5, name: 'Cat'),
      brand: Brand(id: 7, name: 'Brand'),
      seoInfo: withSeo
          ? SeoInfo(
              title: 'Meta T',
              description: 'Meta D',
              index: 'noindex',
              noFollow: 'nofollow',
              noImageIndex: '1',
              noArchive: '0',
              noSnippet: 'true',
              maxSnippet: '1',
              maxSnippetValue: '150',
              maxVideoPreview: '0',
              maxVideoPreviewValue: '20',
              maxImagePreview: '1',
              maxImagePreviewValue: '0',
              imageFullUrl:
                  ImageFullUrl(key: 's', path: 'http://seo.png', status: 200),
            )
          : null,
    );

Future<AuctionHost> _pumpTabView(
  WidgetTester tester, {
  AuctionProduct? product,
  bool isRelaunch = false,
  AddAuctionFromPage? fromPage,
  bool aiEnabled = false,
}) async {
  final host = AuctionHost(
    aiEnabled: aiEnabled,
    categories: [CategoryModel(id: 5, name: 'Cat')],
    brands: [BrandModel(id: 7, name: 'Brand')],
  );
  addTearDown(host.dispose);
  await host.pump(
    tester,
    AddAuctionProductTabView(
      fromPage: fromPage,
      auctionProduct: product,
      isRelaunch: isRelaunch,
    ),
  );
  await tester.pump();
  await tester.pump();
  return host;
}

int _tabIndex(WidgetTester tester) => tester
    .widget<AddProductTitleBar>(find.byType(AddProductTitleBar))
    .tabController
    .index;

Future<void> _tapGeneralNext(WidgetTester tester) async {
  await tester.tap(find.descendant(
      of: find.byType(AddAuctionProductScreen), matching: find.text('next')));
  await tester.pumpAndSettle();
}

Future<void> _tapAuctionNext(WidgetTester tester) async {
  await tester.tap(find.descendant(
      of: find.byType(AuctionInfoScreen), matching: find.text('next')));
  await tester.pumpAndSettle();
}

Future<void> _fillAuctionInfoAndGoToSeo(
  WidgetTester tester, {
  DateTime? start,
  DateTime? end,
}) async {
  await _tapGeneralNext(tester);
  expect(find.byType(AuctionInfoScreen), findsOneWidget);
  final infoState = tester.state<AuctionInfoScreenState>(
      find.byType(AuctionInfoScreen));
  infoState.startPriceController.text = '100';
  infoState.minimumIncrementController.text = '5';
  infoState.maximumDecrementController.text = '10';
  infoState.selectedVatTaxes = [TaxVatModel(id: 3, name: 'VAT', taxRate: 14)];
  infoState.selectedStartTime =
      start ?? DateTime(2027, 1, 10, 10, 0, 0);
  infoState.selectedEndTime = end ?? DateTime(2027, 1, 12, 10, 0, 0);
  await tester.pump();
  await _tapAuctionNext(tester);
  expect(find.byType(AddAuctionProductSeoScreen), findsOneWidget);
}

void main() {
  testWidgets('renders three tabs and validates before advancing',
      (tester) async {
    await _pumpTabView(tester, product: _existingProduct());
    expect(find.byType(AddAuctionProductTabView), findsOneWidget);
    expect(find.text('add_auction_product'), findsOneWidget);
    expect(find.byType(AddProductTitleBar), findsOneWidget);
    final titleBar = tester
        .widget<AddProductTitleBar>(find.byType(AddProductTitleBar));
    expect(titleBar.tabs.length, 3);
    expect(_tabIndex(tester), 0);

    // Invalid general info keeps the user on tab 0.
    final generalState = tester.state<AddAuctionProductScreenState>(
        find.byType(AddAuctionProductScreen));
    generalState.titleControllerList[0].text = '';
    await tester.pump();
    await _tapGeneralNext(tester);
    expect(_tabIndex(tester), 0);
    expect(find.text('please_enter_product_name'), findsOneWidget);
    final messenger = tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first);
    messenger.clearSnackBars();
    await tester.pumpAndSettle();

    // Restore title, advance to auction info, and verify its validation.
    generalState.titleControllerList[0].text = 'Existing';
    await tester.pump();
    await _tapGeneralNext(tester);
    expect(_tabIndex(tester), 1);
    expect(find.byType(AuctionInfoScreen), findsOneWidget);
    final infoState = tester.state<AuctionInfoScreenState>(
        find.byType(AuctionInfoScreen));
    infoState.startPriceController.text = '';
    await tester.pump();
    await _tapAuctionNext(tester);
    expect(_tabIndex(tester), 1);
    expect(find.text('please_enter_start_price'), findsOneWidget);
  });

  testWidgets('submits existing auction with expected request fields',
      (tester) async {
    final host = await _pumpTabView(tester, product: _existingProduct());
    final start = DateTime(2027, 1, 10, 10, 0, 0);
    final end = DateTime(2027, 1, 12, 10, 0, 0);
    await _fillAuctionInfoAndGoToSeo(tester, start: start, end: end);
    expect(find.text('submit'), findsOneWidget);
    expect(find.text('next'), findsNothing);

    await tester.tap(find.text('submit'));
    await tester.pump();
    await tester.pump();
    expect(host.addService.calls.length, 1);
    final call = host.addService.calls.single;
    final formatter = DateFormat('yyyy-MM-dd HH:mm:ss');
    expect(call, {
      'titleList': ['Existing'],
      'descriptionList': ['Existing details'],
      'languageList': ['en'],
      'videoUrl': null,
      'videoType': 'youtube_link',
      'categoryId': 5,
      'brandId': 7,
      'productType': 'physical',
      'itemCondition': 'Good',
      'entryFee': 0,
      'startingPrice': 100.0,
      'minimumIncrementAmount': 5.0,
      'maximumDecrementAmount': 10.0,
      'startTime': formatter.format(start),
      'endTime': formatter.format(end),
      'duration': 2,
      'status': 1,
      'shippingFee': 12.0,
      'returnPolicy': 'Return',
      'thumbnail': null,
      'images': null,
      'videoTypeArg': 'youtube_link',
      'youtubeVideo': null,
      'taxIds': [3],
      'metaTitle': null,
      'metaDescription': null,
      'metaIndex': null,
      'metaNoFollow': '0',
      'metaNoImageIndex': '0',
      'metaNoArchive': '0',
      'metaNoSnippet': '0',
      'metaMaxSnippet': '0',
      'metaMaxSnippetValue': null,
      'metaMaxVideoPreview': '0',
      'metaMaxVideoPreviewValue': null,
      'metaMaxImagePreview': '0',
      'metaMaxImagePreviewValue': null,
      'metaImage': null,
      'update': true,
      'auctionId': 55,
      'retainedImages': null,
      'currentCurrencyCode': 'EGP',
      'tags': null,
      'isRelaunch': false,
    });

    await tester.pumpAndSettle();
    expect(find.byType(AuctionListScreen), findsOneWidget);
    expect(find.byType(AddAuctionProductTabView), findsNothing);
    expect(host.auctionService.listCalls, isNotEmpty);
  });

  testWidgets('relaunch flag propagates and biddingDetails destination opens requests',
      (tester) async {
    final config = testConfig(
      languages: [
        cfg.Language(code: 'ar', name: 'Arabic'),
        cfg.Language(code: 'en', name: 'English'),
      ],
    )
      ..isAuctionFeatureEnabled = true
      ..activeAuctionForVendor = true;
    final host = AuctionHost(
      config: config,
      categories: [CategoryModel(id: 5, name: 'Cat')],
      brands: [BrandModel(id: 7, name: 'Brand')],
    );
    addTearDown(host.dispose);
    await host.pump(
      tester,
      AddAuctionProductTabView(
        fromPage: AddAuctionFromPage.biddingDetails,
        auctionProduct: _existingProduct(),
        isRelaunch: true,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('relaunch_auction'), findsOneWidget);
    final generalState = tester.state<AddAuctionProductScreenState>(
        find.byType(AddAuctionProductScreen));
    generalState.titleControllerList[0].text = '  AR Name  ';
    generalState.descriptionControllerList[0].text = '  AR Desc  ';
    await tester.pump();
    await _fillAuctionInfoAndGoToSeo(tester);
    await tester.tap(find.text('submit'));
    await tester.pump();
    await tester.pump();
    final call = host.addService.calls.single;
    expect(call['titleList'], ['AR Name', '']);
    expect(call['descriptionList'], ['AR Desc', '']);
    expect(call['languageList'], ['ar', 'en']);
    expect(call['isRelaunch'], true);
    expect(call['update'], true);
    expect(call['auctionId'], 55);
    expect(call['videoType'], 'youtube_link');
    await tester.pumpAndSettle();
    expect(find.byType(AuctionRequestListScreen), findsOneWidget);
    expect(host.auctionService.requestListCalls, isNotEmpty);
  });

  testWidgets('submit validates general and auction fields and switches tabs',
      (tester) async {
    final host = await _pumpTabView(tester, product: _existingProduct());
    await _fillAuctionInfoAndGoToSeo(tester);
    final messenger = tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first);
    expect(host.addService.calls, isEmpty);

    // Clear general title while on SEO tab.
    final generalState = tester.state<AddAuctionProductScreenState>(
        find.byType(AddAuctionProductScreen, skipOffstage: false));
    generalState.titleControllerList[0].text = '';
    await tester.pump();
    await tester.tap(find.text('submit'));
    await tester.pumpAndSettle();
    expect(host.addService.calls, isEmpty);
    expect(_tabIndex(tester), 0);
    expect(find.text('please_enter_product_name'), findsOneWidget);
    messenger.clearSnackBars();
    await tester.pumpAndSettle();

    generalState.titleControllerList[0].text = 'Existing';
    await tester.pump();
    await _tapGeneralNext(tester);
    expect(_tabIndex(tester), 1);

    // Go back to SEO tab with valid auction info then clear start price.
    await _tapAuctionNext(tester);
    expect(_tabIndex(tester), 2);
    final infoState = tester.state<AuctionInfoScreenState>(
        find.byType(AuctionInfoScreen, skipOffstage: false));
    infoState.startPriceController.text = '';
    await tester.pump();
    await tester.tap(find.text('submit'));
    await tester.pumpAndSettle();
    expect(host.addService.calls, isEmpty);
    expect(_tabIndex(tester), 1);
    expect(find.text('please_enter_start_price'), findsOneWidget);
  });

  testWidgets('submit ignores repeated calls while request is in flight',
      (tester) async {
    final host = await _pumpTabView(tester, product: _existingProduct());
    await _fillAuctionInfoAndGoToSeo(tester);
    host.addService.completer = Completer<ApiResponse>();
    await tester.tap(find.text('submit'));
    await tester.pump();
    expect(host.addService.calls.length, 1);
    expect(host.addController.isLoading, isTrue);

    final seo = tester.widget<AddAuctionProductSeoScreen>(
        find.byType(AddAuctionProductSeoScreen));
    seo.onNext!();
    seo.onNext!();
    await tester.pump();
    expect(host.addService.calls.length, 1);

    host.addService.completer!.complete(ok({'status': 200}));
    await tester.pump();
    await tester.pump();
    expect(host.addController.isLoading, isFalse);
  });

  testWidgets('autoFillAuctionInfoPending triggers AI info on auction tab',
      (tester) async {
    final host = await _pumpTabView(tester, product: _existingProduct());
    expect(host.aiService.infoCalls, isEmpty);
    expect(host.aiController.consumeAutoFillCalls, 0);
    host.aiController.autoFillPending = true;
    await _tapGeneralNext(tester);
    await tester.pump();
    expect(host.aiController.consumeAutoFillCalls, 1);
    expect(host.aiService.infoCalls, [
      {'title': 'Existing', 'description': 'Existing details', 'langCode': 'en'}
    ]);
    expect(host.aiController.autoFillPending, isFalse);
  });

  testWidgets('server 200 with validation errors does not navigate away',
      (tester) async {
    final host = await _pumpTabView(tester, product: _existingProduct());
    host.addService.response = ok({
      'errors': [
        {'message': 'Invalid auction data'}
      ]
    });
    await _fillAuctionInfoAndGoToSeo(tester);
    await tester.tap(find.text('submit'));
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(host.addService.calls.length, 1);
    expect(find.byType(AuctionListScreen), findsNothing);
    expect(find.byType(AddAuctionProductTabView), findsOneWidget);
  });

  testWidgets('pending submit completing after screen disposal does not navigate',
      (tester) async {
    final host = AuctionHost(
      categories: [CategoryModel(id: 5, name: 'Cat')],
      brands: [BrandModel(id: 7, name: 'Brand')],
    );
    addTearDown(host.dispose);
    await host.pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => AddAuctionProductTabView(
                    auctionProduct: _existingProduct(),
                  ),
                ),
              ),
              child: const Text('open-tab-view'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-tab-view'));
    await tester.pumpAndSettle();
    await _fillAuctionInfoAndGoToSeo(tester);
    host.addService.completer = Completer<ApiResponse>();
    await tester.tap(find.text('submit'));
    await tester.pump();
    expect(host.addService.calls.length, 1);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.byType(AddAuctionProductTabView), findsNothing);

    host.addService.completer!.complete(ok({'status': 200}));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(AuctionListScreen), findsNothing);
    expect(find.text('open-tab-view'), findsOneWidget);
  });
}
