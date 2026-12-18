import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_app_bar_widget.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/brand_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/category_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_details_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/add_auction_product_tab_view.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/auction_details_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/bidding_details_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_button_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_details_shimmer_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_duration_card_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_product_card_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_product_details_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_status_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_tab_bar_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_timeline_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/note_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/product_seo_meta_data_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/product_video_card_widget.dart';
import 'package:sixvalley_vendor_app/helper/date_converter.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';

import 'auction_test_support.dart';

Map<String, dynamic> _detailsJson({
  int id = 9,
  String? auctionStatus = 'live',
  String? approvalStatus,
  String? deliveryStatus,
  String? status = '1',
  Map<String, dynamic>? extra,
}) =>
    {
      'product': {
        'id': id,
        'name': 'Auction Product',
        if (auctionStatus != null) 'auction_status': auctionStatus,
        if (approvalStatus != null) 'approval_status': approvalStatus,
        if (deliveryStatus != null) 'delivery_status': deliveryStatus,
        if (status != null) 'status': status,
        'thumbnail_full_url': {
          'key': 'k',
          'path': 'http://img/thumb.png',
          'status': 200,
        },
        ...?extra,
      }
    };

Future<void> _clearSnackBars(WidgetTester tester) async {
  final messenger = tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first);
  messenger.clearSnackBars();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('loads auction details on init and clears active id on dispose',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.detailsResponse = ok(_detailsJson());
    await host.pump(
      tester,
      AuctionDetailsScreen(
        auctionId: 9,
        auctionProduct: AuctionProduct(id: 9, auctionStatus: 'live'),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(AuctionDetailsScreen.activeAuctionId, 9);
    expect(host.auctionService.detailsCalls, [
      {'id': 9, 'auctionStatus': 'live'}
    ]);
    expect(host.auctionController.isDetailsLoading, isFalse);
    expect(find.text('auction_details'), findsOneWidget);
    expect(find.byType(ProductDetailsTab), findsOneWidget);
    expect(find.byType(AuctionTabBarWidget), findsOneWidget);
    final status = tester.widget<AuctionStatusWidget>(
        find.byType(AuctionStatusWidget));
    expect(status.auctionId, '9');
    expect(status.status, AuctionStatus.live);

    await tester.pumpWidget(const SizedBox());
    expect(AuctionDetailsScreen.activeAuctionId, isNull);
  });

  testWidgets('shows shimmer while loading then switches to bidding tab',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.detailsCompleter = Completer<ApiResponse>();
    host.auctionService.bidResponse = ok({
      'total_size': 2,
      'offset': 1,
      'limit': 10,
      'bids': [],
    });
    await host.pump(
      tester,
      const AuctionDetailsScreen(auctionId: 21),
    );
    await tester.pump();
    await tester.pump();
    expect(host.auctionController.isDetailsLoading, isTrue);
    expect(find.byType(AuctionDetailsProductShimmer), findsOneWidget);
    expect(find.byType(ProductDetailsTab), findsNothing);

    host.auctionService.detailsCompleter!.complete(ok(_detailsJson(id: 21)));
    await tester.pump();
    await tester.pump();
    expect(host.auctionController.isDetailsLoading, isFalse);
    expect(find.byType(AuctionDetailsProductShimmer), findsNothing);
    expect(find.byType(ProductDetailsTab), findsOneWidget);
    expect(find.byType(AuctionTabBarWidget), findsOneWidget);

    await tester.tap(find.text('bidding_details'));
    await tester.pumpAndSettle();
    expect(find.byType(BiddingDetailsScreen), findsOneWidget);
    expect(find.text('auction_id #21'), findsOneWidget);
    expect(host.auctionService.bidCalls.any((c) => c['id'] == 21), isTrue);
  });

  testWidgets('upcoming auction toggles status after confirmation',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.detailsResponse =
        ok(_detailsJson(auctionStatus: 'upcoming', status: '0'));
    await host.pump(
      tester,
      AuctionDetailsScreen(
        auctionId: 9,
        auctionProduct: AuctionProduct(id: 9, auctionStatus: 'upcoming'),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(FlutterSwitch), findsOneWidget);
    final appBar = tester.widget<CustomAppBarWidget>(
        find.byType(CustomAppBarWidget));
    expect(appBar.isAction, isTrue);
    expect(appBar.isFilter, isTrue);
    expect(appBar.widget, isNotNull);
    expect(find.byType(AuctionTabBarWidget), findsNothing);
    final editAction = tester.widget<ActionButtonWidget>(
        find.byType(ActionButtonWidget));
    expect(editAction.showDelete, isFalse);
    expect(editAction.editLabel, 'edit');

    await tester.tap(find.byType(FlutterSwitch));
    await tester.pumpAndSettle();
    expect(find.text('auction_turn_on_title'), findsOneWidget);
    await tester.tap(find.text('auction_turn_on_cancel'));
    await tester.pumpAndSettle();
    expect(host.auctionService.toggleCalls, isEmpty);
    expect(host.auctionService.detailsCalls.length, 1);

    await tester.tap(find.byType(FlutterSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('auction_turn_on_confirm'));
    await tester.pumpAndSettle();
    expect(host.auctionService.toggleCalls, [9]);
    expect(host.auctionService.detailsCalls.length, 2);
    expect(host.auctionService.detailsCalls.last,
        {'id': 9, 'auctionStatus': 'upcoming'});
  });

  testWidgets('purchase complete auction downloads invoice from action',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.detailsResponse =
        ok(_detailsJson(auctionStatus: 'purchase_complete'));
    await host.pump(tester, const AuctionDetailsScreen(auctionId: 9));
    await tester.pump();
    await tester.pump();

    expect(find.byType(AuctionTabBarWidget), findsOneWidget);
    final appBar = tester.widget<CustomAppBarWidget>(
        find.byType(CustomAppBarWidget));
    expect(appBar.isAction, isTrue);
    expect(appBar.isFilter, isTrue);
    final detector = appBar.widget as GestureDetector?;
    expect(detector?.onTap, isNotNull);
    detector!.onTap!();
    await tester.pump();
    await tester.pump();
    expect(host.auctionService.invoiceCalls, [9]);
    expect(host.auctionController.isInvoiceLoading, isFalse);
  });

  testWidgets('pending approval shows edit action that opens edit tab view',
      (tester) async {
    final host = AuctionHost(
      categories: [CategoryModel(id: 5, name: 'Cat')],
      brands: [BrandModel(id: 7, name: 'Brand')],
    );
    addTearDown(host.dispose);
    host.auctionService.detailsResponse = ok(_detailsJson(
      auctionStatus: 'pending',
      approvalStatus: 'pending',
      status: '0',
    ));
    final product = AuctionProduct(
      id: 9,
      name: 'P',
      details: 'D',
      shippingFee: 1,
      returnPolicy: 'R',
      productType: 'physical',
      itemCondition: 'NEW',
      category: Category(id: 5, name: 'Cat'),
      brand: Brand(id: 7, name: 'Brand'),
      thumbnail: 't.png',
      thumbnailFullUrl: ImageFullUrl(path: 'http://t', status: 200),
      additionalImageFullUrls: [ImageFullUrl(path: 'http://i', status: 200)],
    );
    await host.pump(
      tester,
      AuctionDetailsScreen(auctionId: 9, auctionProduct: product),
    );
    await tester.pump();
    await tester.pump();

    final action = tester.widget<ActionButtonWidget>(
        find.byType(ActionButtonWidget));
    expect(action.showDelete, isFalse);
    expect(action.editLabel, 'edit');
    expect(action.isDeleting, isFalse);
    expect(action.onEdit, isNotNull);
    expect(action.onDelete, isNotNull);
    expect(find.text('edit'), findsWidgets);

    await tester.tap(find.text('edit'));
    await tester.pumpAndSettle();
    expect(find.byType(AddAuctionProductTabView), findsOneWidget);
  });

  testWidgets('rejected auction delete confirms, shows loading and pops',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.detailsResponse = ok(_detailsJson(
      auctionStatus: 'live',
      approvalStatus: 'rejected',
    ));
    host.auctionService.deleteCompleter = Completer<ApiResponse>();
    bool? popResult;
    await host.pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                popResult = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute<bool>(
                    builder: (_) => const AuctionDetailsScreen(auctionId: 9),
                  ),
                );
              },
              child: const Text('open-details'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-details'));
    await tester.pumpAndSettle();

    final action = tester.widget<ActionButtonWidget>(
        find.byType(ActionButtonWidget));
    expect(action.showDelete, isTrue);
    expect(action.editLabel, isNull);
    expect(action.onDelete, isNotNull);
    expect(action.onEdit, isNotNull);

    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    expect(find.text('confirm_delete'), findsOneWidget);
    expect(find.text('are_you_sure_you_want_to_delete'), findsOneWidget);
    await tester.tap(find.text('yes'));
    await tester.pump();

    expect(host.auctionService.deleteCalls, [9]);
    expect(host.auctionController.isDeleting, isTrue);
    final deletingAction = tester.widget<ActionButtonWidget>(
        find.byType(ActionButtonWidget));
    expect(deletingAction.isDeleting, isTrue);

    host.auctionService.deleteCompleter!.complete(ok({'status': 200}));
    await tester.pumpAndSettle();
    expect(popResult, isTrue);
    expect(find.byType(AuctionDetailsScreen), findsNothing);
    expect(find.text('auction_deleted_successfully'), findsOneWidget);
    expect(host.auctionService.listCalls, isNotEmpty);
    expect(host.auctionService.listCalls.last['offset'], 1);
    expect(host.auctionService.listCalls.last['auctionStatus'], 'all');
    expect(host.auctionService.listCalls.last['search'], '');
    await _clearSnackBars(tester);
  });

  testWidgets('failed delete keeps the screen and shows error snackbar',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.detailsResponse = ok(_detailsJson(
      auctionStatus: 'canceled',
      approvalStatus: 'approved',
    ));
    host.auctionService.deleteResponse = ApiResponse.withError(null);
    await host.pump(tester, const AuctionDetailsScreen(auctionId: 9));
    await tester.pump();
    await tester.pump();

    final action = tester.widget<ActionButtonWidget>(
        find.byType(ActionButtonWidget));
    expect(action.showDelete, isTrue);
    expect(action.editLabel, 'edit');
    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('yes'));
    await tester.pumpAndSettle();
    expect(host.auctionService.deleteCalls, [9]);
    expect(host.auctionController.isDeleting, isFalse);
    expect(find.byType(AuctionDetailsScreen), findsOneWidget);
    expect(find.text('failed_t_delete_auction'), findsOneWidget);
    await _clearSnackBars(tester);
  });

  testWidgets('ProductDetailsTab renders product info, seo, video and timeline',
      (tester) async {
    final host = AuctionHost(
      config: testConfig(auctionEntryFeeAmount: 2.5),
    );
    addTearDown(host.dispose);
    final startIso = DateTime(2026, 1, 1, 10).toIso8601String();
    final endIso = DateTime.now().add(const Duration(days: 2)).toIso8601String();
    final createdIso = '2026-01-02T10:00:00.000';
    final approvedIso = '2026-01-03T11:30:00.000';
    final updatedIso = '2026-01-04T12:15:00.000';
    final details = AuctionDetailsProduct(
      id: 9,
      name: 'Widget',
      details: 'Long desc',
      auctionStatus: 'live',
      startingPrice: 100,
      minimumIncrementAmount: null,
      maximumDecrementAmount: 12.5,
      shippingFee: null,
      returnPolicy: null,
      brand: null,
      category: null,
      itemCondition: 'LIKE NEW',
      thumbnailFullUrl:
          ImageFullUrl(key: 't', path: 'http://thumb', status: 200),
      imagesFullUrl: [
        ImageFullUrl(path: 'http://img1', status: 200),
        ImageFullUrl(path: '', status: 200),
        ImageFullUrl(path: 'http://img2', status: 200),
      ],
      taxVats: [
        AuctionTaxVatInfo(tax: AuctionTaxInfo(name: 'VAT', taxRate: 15)),
        AuctionTaxVatInfo(tax: null),
        AuctionTaxVatInfo(tax: AuctionTaxInfo(name: null, taxRate: null)),
      ],
      rejectedNote: 'Fix it',
      auctionDetails: AuctionDetailsInfo(
        startTime: startIso,
        endTime: endIso,
      ),
      metaImageFullUrl:
          ImageFullUrl(path: 'http://seo.png', status: 200),
      seoInfo: AuctionSeoInfo(title: 'Seo Title', description: 'Seo Desc'),
      videoUrl: 'http://video',
      createdAt: createdIso,
      approvedAt: approvedIso,
      updatedAt: updatedIso,
    );
    await host.pump(tester, ProductDetailsTab(detailsProduct: details));
    await tester.pump();

    final status = tester.widget<AuctionStatusWidget>(
        find.byType(AuctionStatusWidget));
    expect(status.auctionId, '9');
    expect(status.status, AuctionStatus.live);

    final card = tester.widget<AuctionProductCardWidget>(
        find.byType(AuctionProductCardWidget));
    expect(card.title, 'Widget');
    expect(card.startingPrice, 100);
    expect(card.entryFee, 2.5);
    expect(card.imageUrls, ['http://thumb', 'http://img1', 'http://img2']);

    final productDetails = tester.widget<AuctionProductDetailsWidget>(
        find.byType(AuctionProductDetailsWidget));
    expect(productDetails.title, 'Widget');
    expect(productDetails.description, 'Long desc');

    expect(find.text('brand'), findsOneWidget);
    expect(find.text('Francisco'), findsWidgets);
    expect(find.text('category'), findsOneWidget);
    expect(find.text("Women's Fashion"), findsOneWidget);
    expect(find.text('item_condition'), findsOneWidget);
    expect(find.text('item_condition_like_new'), findsOneWidget);
    expect(find.text('starting_price'), findsOneWidget);
    expect(find.text('\$100.00'), findsOneWidget);
    expect(find.text('\$5.00'), findsOneWidget);
    expect(find.text('\$12.50'), findsOneWidget);
    expect(find.text('VAT (15%)'), findsOneWidget);
    expect(find.text(' (0%)'), findsOneWidget);
    expect(find.text('Return accepted for 7 Days'), findsOneWidget);
    expect(find.text('shipping_charge_return_policy'), findsOneWidget);

    final note = tester.widget<NoteWidget>(find.byType(NoteWidget));
    expect(note.note, 'Fix it');
    final duration = tester.widget<AuctionDurationCardWidget>(
        find.byType(AuctionDurationCardWidget));
    expect(duration.startDate, DateTime.parse(startIso).toLocal());
    expect(duration.endDate, DateTime.parse(endIso).toLocal());

    final seo = tester.widget<ProductSeoMetaDataWidget>(
        find.byType(ProductSeoMetaDataWidget));
    expect(seo.seoTitle, 'Seo Title');
    expect(seo.metaDescription, 'Seo Desc');
    expect(seo.imageUrl, 'http://seo.png');

    final video = tester.widget<ProductVideoCardWidget>(
        find.byType(ProductVideoCardWidget));
    expect(video.linkLabel, 'youtube_video_link');
    expect(video.videoUrl, 'http://video');

    final timeline = tester.widget<AuctionTimelineWidget>(
        find.byType(AuctionTimelineWidget));
    expect(timeline.entries.map((e) => e.label).toList(), [
      'auction_created_at',
      'auction_approved_at',
      'auction_modified_at',
    ]);
    expect(
        timeline.entries.map((e) => e.dateTime).toList(),
        [
          DateConverter.formatDateWithCommaAnd24Hour(
              DateTime.parse(createdIso).toLocal()),
          DateConverter.formatDateWithCommaAnd24Hour(
              DateTime.parse(approvedIso).toLocal()),
          DateConverter.formatDateWithCommaAnd24Hour(
              DateTime.parse(updatedIso).toLocal()),
        ]);
  });

  testWidgets('ProductDetailsTab uses fallbacks and hides optional sections',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    final past = DateTime.now()
        .subtract(const Duration(days: 2))
        .toIso8601String();
    final details = AuctionDetailsProduct(
      id: 4,
      name: null,
      details: null,
      startingPrice: null,
      auctionDetails: AuctionDetailsInfo(startTime: past, endTime: past),
    );
    await host.pump(tester, ProductDetailsTab(detailsProduct: details));
    await tester.pump();

    final card = tester.widget<AuctionProductCardWidget>(
        find.byType(AuctionProductCardWidget));
    expect(card.title, '');
    expect(card.startingPrice, 0);
    expect(card.entryFee, 0);
    expect(card.imageUrls, [Images.aboutUs]);

    final productDetails = tester.widget<AuctionProductDetailsWidget>(
        find.byType(AuctionProductDetailsWidget));
    expect(productDetails.description, 'No description');

    expect(find.text('Francisco'), findsWidgets);
    expect(find.text("Women's Fashion"), findsOneWidget);
    expect(find.text('\$22.00'), findsOneWidget);
    expect(find.text('\$5.00'), findsOneWidget);
    expect(find.text('\$10.00'), findsOneWidget);
    expect(find.text('Return accepted for 7 Days'), findsOneWidget);
    expect(find.text('item_condition'), findsNothing);

    expect(find.byType(NoteWidget), findsNothing);
    expect(find.byType(AuctionDurationCardWidget), findsNothing);
    expect(find.byType(ProductSeoMetaDataWidget), findsNothing);
    expect(find.byType(ProductVideoCardWidget), findsNothing);
    final timeline = tester.widget<AuctionTimelineWidget>(
        find.byType(AuctionTimelineWidget));
    expect(timeline.entries, isEmpty);
    final status = tester.widget<AuctionStatusWidget>(
        find.byType(AuctionStatusWidget));
    expect(status.status, AuctionStatus.pending);
    expect(status.auctionId, '4');
  });
}
