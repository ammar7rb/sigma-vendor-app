import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_details_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_model.dart'
    hide Winner;
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/add_auction_product_tab_view.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/auction_list_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/bidding_details_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/edit_auction_address_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/address_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_details_shimmer_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_ended_banner.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_winner_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/bid_list_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/billing_info_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/info_section_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/order_status_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/payment_widgets/offline_payment_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/payment_widgets/payment_method_bottom_sheet_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/upload_tracking_url_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/withdrawal_card_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

import 'auction_test_support.dart';

Map<String, dynamic> _bidListJson({
  required List<Map<String, dynamic>> bids,
  int total = 10,
  int offset = 1,
}) =>
    {
      'total_size': total,
      'limit': 10,
      'offset': offset,
      'bids': bids,
    };

AuctionDetailsProduct _deliveredDetails() => AuctionDetailsProduct(
      id: 9,
      auctionStatus: 'delivered',
      deliveryStatus: 'delivered',
      billingSameAsShipping: true,
      shippingAddressInfo: AuctionAddressInfo(
        contactPersonName: 'Buyer',
        phone: '01000000000',
        city: 'Cairo',
        zip: '123',
        address: 'Street',
        country: 'Egypt',
      ),
    );

Map<String, dynamic> _deliveredJson({
  String? withdrawStatus = 'pending',
  String? claimPaymentMethod = 'cash_on_delivery',
  bool includeWithdraw = true,
  bool adminCommissionGiven = false,
}) =>
    {
      'product': {
        'id': 9,
        'name': 'Delivered item',
        'auction_status': 'delivered',
        'delivery_status': 'delivered',
        'billing_same_as_shipping': true,
        'admin_commission_given': adminCommissionGiven,
        'thumbnail_full_url': {'key': 'k', 'path': 'http://img', 'status': 200},
      },
      'delivered_payout': {
        'claim_payment_method': claimPaymentMethod,
        'breakdown': {
          'bid_amount': 200,
          'shipping_fee': 20,
          'tax_amount': 10,
          'total_payable': 230,
          'commission_percentage': 15,
          'commission_amount': 30,
          'vendor_receivable': 170,
        },
      },
      if (includeWithdraw)
        'auction_withdraw': {
          'id': 4,
          'status': withdrawStatus,
          'amount': 170,
          'transaction_note': 'Paid via bank',
          'withdrawal_method_id': 8,
          'withdrawal_method_fields': {'method_name': 'Bank'},
        },
    };

Future<AuctionProductDetailsModel> _loadModel(
    AuctionHost host, Map<String, dynamic> json) async {
  host.auctionService.detailsResponse = ok(json);
  await host.auctionController.getAuctionProductDetails(9);
  return host.auctionController.auctionProductDetailsModel!;
}

void main() {
  testWidgets('loads bid list on init and renders live auction sections',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    final now = DateTime.now();
    String ago(Duration d) => now.subtract(d).toUtc().toIso8601String();
    host.auctionService.bidResponse = ok(_bidListJson(
      total: 12,
      bids: [
        {
          'bid_amount': 150,
          'bid_time': ago(Duration.zero),
          'customer': {
            'f_name': 'Leading',
            'l_name': 'Buyer',
            'image_full_url': {'key': 'k', 'path': 'http://avatar', 'status': 200},
          },
        },
        {
          'bid_amount': 140,
          'bid_time': ago(const Duration(minutes: 10)),
          'customer': {'f_name': '', 'l_name': ''},
          'user_context': {'is_claim_expired': true},
        },
        {
          'bid_amount': 160,
          'bid_time': ago(const Duration(hours: 3)),
          'customer': {'f_name': 'Highest'},
        },
        {
          'bid_amount': 100,
          'bid_time': ago(const Duration(days: 3)),
        },
        {'bid_amount': 100},
      ],
    ));
    final details = AuctionDetailsProduct(
      id: 9,
      name: 'Live item',
      auctionStatus: 'live',
      highestBidAmount: 150,
      totalBids: 4,
      totalViews: 20,
      totalParticipants: 3,
      auctionInsights: AuctionInsights(avgBidIncrease: 12.5, highestJump: 30),
      transactions: [
        AuctionTransaction(
          type: 'auction_payment',
          paymentMethod: 'cash_on_delivery',
          amount: 200,
          paymentStatus: 'paid',
        ),
      ],
      winner: Winner(
        id: 5,
        fName: 'Ali',
        lName: 'Hassan',
        imageFullUrl: ImageFullUrl(path: 'http://winner', status: 200),
      ),
    );
    await host.pump(tester, BiddingDetailsScreen(detailsProduct: details));
    await tester.pump();
    await tester.pump();

    expect(host.auctionService.bidCalls, [
      {'id': 9, 'limit': 10, 'offset': 1}
    ]);
    expect(find.byType(AuctionEndedBanner), findsNothing);
    expect(find.byType(WithdrawalCardWidget), findsNothing);
    expect(find.byType(BillingInfoWidget), findsNothing);
    expect(find.byType(AddressWidget), findsNothing);
    expect(find.byType(UploadTrackingUrlWidget), findsNothing);

    final sections = tester
        .widgetList<InfoSectionWidget>(find.byType(InfoSectionWidget))
        .toList();
    final bidding = sections.firstWhere((s) => s.title == 'bidding_info');
    expect(bidding.items, [
      {'label': 'highest_bid', 'value': '150.00EGP'},
      {'label': 'total_bid', 'value': '4'},
      {'label': 'total_view', 'value': '20'},
      {'label': 'total_participate', 'value': '3'},
    ]);
    final insights =
        sections.firstWhere((s) => s.title == 'auction_insights');
    expect(insights.items, [
      {'label': 'avg_bid_increase', 'value': '12.5'},
      {'label': 'highest_jump', 'value': '30.0'},
    ]);
    final payment = sections.firstWhere((s) => s.title == 'payment_info');
    expect(payment.statusBadge, 'paid');
    expect(payment.items, [
      {'label': 'payment_method', 'value': 'cash_on_delivery'},
      {'label': 'paid_amount', 'value': '200.00EGP'},
    ]);

    final winner = tester.widget<AuctionWinnerWidget>(
        find.byType(AuctionWinnerWidget));
    expect(winner.name, 'Ali Hassan');
    expect(winner.avatarUrl, 'http://winner');
    expect(winner.onMessageTap, isNotNull);

    final bidList =
        tester.widget<BidListWidget>(find.byType(BidListWidget));
    expect(bidList.totalSize, 12);
    expect(bidList.offset, 1);
    expect(bidList.auctionStatus, AuctionStatus.live);
    expect(bidList.bids.length, 5);
    expect(bidList.bids.map((b) => b.rank).toList(), [1, 2, 3, 4, 5]);
    expect(bidList.bids.map((b) => b.name).toList(), [
      'Leading Buyer',
      'Unknown',
      'Highest',
      'Unknown',
      'Unknown',
    ]);
    expect(bidList.bids.map((b) => b.bidAmount).toList(), [
      '150.00EGP',
      '140.00EGP',
      '160.00EGP',
      '100.00EGP',
      '100.00EGP',
    ]);
    expect(bidList.bids.map((b) => b.timeAgo).toList(), [
      'Just now',
      '10m ago',
      '3h ago',
      '3d ago',
      '',
    ]);
    expect(bidList.bids[0].avatarUrl, 'http://avatar');
    expect(bidList.bids[1].isClaimExpired, isTrue);
    expect(bidList.bids.map((b) => b.isBidUp).toList(),
        [true, false, true, true, true]);
    expect(bidList.bids.every((b) => b.isLeading == false), isTrue);

    bidList.onPaginate(2);
    await tester.pump();
    expect(host.auctionService.bidCalls.last, {
      'id': 9,
      'limit': 10,
      'offset': 2,
    });
  });

  testWidgets('shows bid shimmer while loading and hides empty bid list',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.bidCompleter = Completer<ApiResponse>();
    final details = AuctionDetailsProduct(
        id: 9, auctionStatus: 'live', highestBidAmount: 0);
    await host.pump(tester, BiddingDetailsScreen(detailsProduct: details));
    await tester.pump();
    await tester.pump();
    expect(host.auctionController.isBidListLoading, isTrue);
    expect(find.byType(AuctionDetailsBiddingShimmer), findsOneWidget);
    expect(find.byType(BidListWidget), findsNothing);

    host.auctionService.bidCompleter!.complete(ok(_bidListJson(bids: [])));
    await tester.pump();
    await tester.pump();
    expect(host.auctionController.isBidListLoading, isFalse);
    expect(find.byType(AuctionDetailsBiddingShimmer), findsNothing);
    expect(find.byType(BidListWidget), findsNothing);
    expect(find.text('payment_info'), findsNothing);
  });

  testWidgets('null details product does not load bids or crash',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    await host.pump(tester, BiddingDetailsScreen());
    await tester.pump();
    expect(host.auctionService.bidCalls, isEmpty);
    expect(find.byType(AuctionEndedBanner), findsNothing);
    expect(find.byType(WithdrawalCardWidget), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ready to delivery shows billing, addresses, tracking and updates status',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    final shipping = AuctionAddressInfo(
      contactPersonName: 'Buyer',
      phone: '01000000000',
      city: 'Cairo',
      zip: '123',
      address: 'Street',
      country: 'Egypt',
    );
    final details = AuctionDetailsProduct(
      id: 9,
      auctionStatus: 'purchase_complete',
      deliveryStatus: 'ready_to_delivery',
      highestBidAmount: 0,
      shippingAddressInfo: shipping,
      billingAddressInfo: shipping,
      billingSameAsShipping: true,
      trackingUrl: 'https://track/initial',
      transactions: [
        AuctionTransaction(
          type: 'auction_payment',
          paymentMethod: 'cash_on_delivery',
          amount: 50,
          paymentStatus: 'unpaid',
        ),
      ],
    );
    host.auctionService.detailsResponse = ok({
      'product': {
        'id': 9,
        'auction_status': 'purchase_complete',
        'delivery_status': 'ready_to_delivery',
        'billing_same_as_shipping': true,
        'tracking_url': 'https://track/initial',
        'shipping_address_info': {
          'contact_person_name': 'Buyer',
          'phone': '01000000000',
          'city': 'Cairo',
          'zip': '123',
          'address': 'Street',
          'country': 'Egypt',
        },
        'billing_address_info': {
          'contact_person_name': 'Buyer',
          'phone': '01000000000',
          'city': 'Cairo',
          'zip': '123',
          'address': 'Street',
          'country': 'Egypt',
        },
      },
    });
    await host.pump(
      tester,
      BiddingDetailsScreen(
        detailsProduct: details,
        auctionProduct: AuctionProduct(id: 9),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(BillingInfoWidget), findsOneWidget);
    final orderStatus = tester.widget<OrderStatusWidget>(
        find.byType(OrderStatusWidget));
    expect(orderStatus.selectedDeliveryStatus,
        AuctionDeliveryStatus.readyToDelivery);
    expect(orderStatus.isPaid, isFalse);
    expect(orderStatus.isPaymentEditable, isTrue);
    expect(orderStatus.isPaymentStatusUpdating, isFalse);
    expect(orderStatus.isDeliveryStatusUpdating, isFalse);

    orderStatus.onPaymentStatusChanged(true);
    await tester.pump();
    await tester.pump();
    expect(host.auctionService.paymentStatusCalls, [
      {'id': 9, 'paymentStatus': 'paid'}
    ]);
    expect(host.auctionService.detailsCalls.length, 1);

    final updatedStatus = tester.widget<OrderStatusWidget>(
        find.byType(OrderStatusWidget));
    updatedStatus.onDeliveryStatusChanged(AuctionDeliveryStatus.onTheWay);
    await tester.pump();
    await tester.pump();
    expect(host.auctionService.deliveryStatusCalls, [
      {'id': 9, 'deliveryStatus': 'on_the_way'}
    ]);
    expect(host.auctionService.detailsCalls.length, 2);

    final updatedStatus2 = tester.widget<OrderStatusWidget>(
        find.byType(OrderStatusWidget));
    updatedStatus2.onDeliveryStatusChanged(null);
    await tester.pump();
    expect(host.auctionService.deliveryStatusCalls.length, 1);

    final address =
        tester.widget<AddressWidget>(find.byType(AddressWidget));
    expect(address.shippingAddress?.contactPersonName, 'Buyer');
    expect(address.isSameBilling, isTrue);
    expect(address.onShowOnMap, isNotNull);
    expect(address.onEditShipping, isNotNull);
    expect(address.onEditBilling, isNotNull);

    final tracking = tester.widget<UploadTrackingUrlWidget>(
        find.byType(UploadTrackingUrlWidget));
    expect(tracking.initialUrl, 'https://track/initial');
    final saved = await tracking.onSave!('https://track/new');
    expect(saved, isTrue);
    expect(host.auctionService.trackingCalls, [
      {'id': 9, 'trackingUrl': 'https://track/new'}
    ]);

    address.onEditShipping!();
    await tester.pumpAndSettle();
    final edit = tester.widget<EditAuctionAddressScreen>(
        find.byType(EditAuctionAddressScreen));
    expect(edit.auctionProductId, 9);
    expect(edit.addressType, 'shipping');
    expect(edit.currentAddress?.contactPersonName, 'Buyer');
    expect(host.auctionService.detailsCalls.length, 2);

    navigatorKey.currentState!.pop(true);
    await tester.pumpAndSettle();
    expect(find.byType(EditAuctionAddressScreen), findsNothing);
    expect(host.auctionService.detailsCalls.length, 3);
    expect(host.auctionService.detailsCalls.last, {'id': 9, 'auctionStatus': ''});
  });

  testWidgets('unsold bottom bar confirms delete failure and re-create navigation',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.deleteResponse = ApiResponse.withError(null);
    final details = AuctionDetailsProduct(
        id: 9, auctionStatus: 'unsold', highestBidAmount: 0);
    await host.pump(tester, BiddingDetailsScreen(detailsProduct: details));
    await tester.pump();
    await tester.pump();

    expect(find.byType(AuctionEndedBanner), findsOneWidget);
    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
    expect(find.text('re_create'), findsOneWidget);

    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    expect(find.text('confirm_delete'), findsOneWidget);
    await tester.tap(find.text('no'));
    await tester.pumpAndSettle();
    expect(host.auctionService.deleteCalls, isEmpty);

    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('yes'));
    await tester.pumpAndSettle();
    expect(host.auctionService.deleteCalls, [9]);
    expect(host.auctionController.isDeleting, isFalse);
    expect(find.text('failed_t_delete_auction'), findsOneWidget);
    final messenger = tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first);
    messenger.clearSnackBars();
    await tester.pumpAndSettle();

    await tester.tap(find.text('re_create'));
    await tester.pumpAndSettle();
    final tabView = tester.widget<AddAuctionProductTabView>(
        find.byType(AddAuctionProductTabView));
    expect(tabView.fromPage, AddAuctionFromPage.biddingDetails);
    expect(tabView.isRelaunch, isTrue);
    expect(tabView.auctionProduct?.id, 9);
  });

  testWidgets('unsold bottom bar delete success navigates to auction list',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    host.auctionService.deleteResponse = ok({'status': 200});
    final details = AuctionDetailsProduct(
      id: 9,
      auctionStatus: 'unsold',
      highestBidAmount: 0,
    );
    await host.pump(
      tester,
      BiddingDetailsScreen(
        detailsProduct: details,
        auctionProduct: AuctionProduct(id: 9, auctionStatus: 'unsold'),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('yes'));
    await tester.pumpAndSettle();

    expect(host.auctionService.deleteCalls, [9]);
    expect(find.byType(AuctionListScreen), findsOneWidget);
    expect(find.text('auction_deleted_successfully'), findsOneWidget);
    expect(host.auctionService.listCalls, isNotEmpty);
  });

  testWidgets('delivered withdrawal card maps statuses and amounts',
      (tester) async {
    final cases = <({
      String? withdrawStatus,
      String? claim,
      bool includeWithdraw,
      WithdrawState expectedState,
      double expectedAmount,
    })>[
      (
        withdrawStatus: 'pending',
        claim: 'cash_on_delivery',
        includeWithdraw: true,
        expectedState: WithdrawState.requested,
        expectedAmount: 30,
      ),
      (
        withdrawStatus: 'approved',
        claim: 'bank',
        includeWithdraw: true,
        expectedState: WithdrawState.approved,
        expectedAmount: 170,
      ),
      (
        withdrawStatus: 'denied',
        claim: 'bank',
        includeWithdraw: true,
        expectedState: WithdrawState.denied,
        expectedAmount: 170,
      ),
      (
        withdrawStatus: null,
        claim: 'bank',
        includeWithdraw: false,
        expectedState: WithdrawState.pending,
        expectedAmount: 170,
      ),
    ];
    for (final c in cases) {
      final host = AuctionHost();
      addTearDown(host.dispose);
      await _loadModel(
          host,
          _deliveredJson(
            withdrawStatus: c.withdrawStatus,
            claimPaymentMethod: c.claim,
            includeWithdraw: c.includeWithdraw,
          ));
      await host.pump(
        tester,
        BiddingDetailsScreen(detailsProduct: _deliveredDetails()),
      );
      await tester.pump();
      await tester.pump();
      final card = tester.widget<WithdrawalCardWidget>(
          find.byType(WithdrawalCardWidget));
      expect(card.state, c.expectedState, reason: '${c.withdrawStatus}/${c.claim}');
      expect(card.amount, c.expectedAmount);
      expect(card.claimPaymentMethod, c.claim);
      expect(card.adminCommissionGiven, isFalse);
      expect(card.onPayNowPressed, isNotNull);
      expect(card.onWithdrawPressed, isNotNull);
      expect(card.onEditPressed, isNotNull);
      if (c.includeWithdraw) {
        expect(card.withdrawInfo, {'method_name': 'Bank'});
        expect(card.adminNote, 'Paid via bank');
      } else {
        expect(card.withdrawInfo, isNull);
        expect(card.adminNote, isNull);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  Future<({TextEditingController paymentBy, TextEditingController transactionId, TextEditingController paymentNote})>
      openOfflineDialog(WidgetTester tester, AuctionHost host) async {
    expect(find.byType(WithdrawalCardWidget), findsOneWidget);
    await tester.tap(find.text('pay_now'));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentMethodBottomSheetWidget), findsOneWidget);
    await tester.tap(find.text('pay_offline'));
    await tester.pump();
    expect(host.auctionController.isOfflineChecked, isTrue);
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(find.byType(OfflinePaymentDialogWidget), findsOneWidget);
    final dialog = tester.widget<OfflinePaymentDialogWidget>(
        find.byType(OfflinePaymentDialogWidget));
    return (
      paymentBy: dialog.paymentBy!,
      transactionId: dialog.transactionId!,
      paymentNote: dialog.paymentNote!,
    );
  }

  testWidgets('offline payment submits request payload and refreshes details',
      (tester) async {
    final host = AuctionHost(
      offlinePayment: cfg.OfflinePayment(name: 'Offline'),
    );
    addTearDown(host.dispose);
    await _loadModel(host, _deliveredJson());
    host.auctionService.payCommissionResponse = ok({'redirect_link': ''});
    await host.pump(
      tester,
      BiddingDetailsScreen(detailsProduct: _deliveredDetails()),
    );
    await tester.pump();
    await tester.pump();
    final detailsCallsBefore = host.auctionService.detailsCalls.length;

    final controllers = await openOfflineDialog(tester, host);
    controllers.paymentBy.text = 'Admin';
    controllers.transactionId.text = 'TX-123';
    controllers.paymentNote.text = 'Paid offline';
    await tester.pump();
    await tester.tap(find.text('submit').last);
    await tester.pumpAndSettle();

    expect(host.auctionService.payCommissionCalls, [
      {
        'id': 9,
        'data': {
          'payment_method': 'offline_payment',
          'payment_note': 'Paid offline',
          'method_informations': {
            'payment_by': 'Admin',
            'transaction_id': 'TX-123',
          },
        },
      }
    ]);
    expect(find.text('commission_paid_successfully'), findsOneWidget);
    expect(host.auctionService.detailsCalls.length, detailsCallsBefore + 1);
    expect(host.auctionService.detailsCalls.last,
        {'id': 9, 'auctionStatus': ''});
  });

  testWidgets('wallet payment submits wallet method and refreshes details',
      (tester) async {
    final host = AuctionHost(walletStatus: true, loggedIn: true);
    addTearDown(host.dispose);
    await _loadModel(host, _deliveredJson());
    host.auctionService.payCommissionResponse = ok({'redirect_link': ''});
    await host.pump(
      tester,
      BiddingDetailsScreen(detailsProduct: _deliveredDetails()),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('pay_now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('pay_via_wallet'));
    await tester.pump();
    expect(host.auctionController.isWalletChecked, isTrue);
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();

    expect(host.auctionService.payCommissionCalls.single, {
      'id': 9,
      'data': {'payment_method': 'wallet'},
    });
    expect(find.text('commission_paid_successfully'), findsOneWidget);
  });

  testWidgets('failed pay commission keeps screen without success feedback',
      (tester) async {
    final host = AuctionHost(walletStatus: true, loggedIn: true);
    addTearDown(host.dispose);
    await _loadModel(host, _deliveredJson());
    host.auctionService.payCommissionResponse =
        ApiResponse.withError('pay-failed');
    await host.pump(
      tester,
      BiddingDetailsScreen(detailsProduct: _deliveredDetails()),
    );
    await tester.pump();
    await tester.pump();
    final detailsCallsBefore = host.auctionService.detailsCalls.length;

    await tester.tap(find.text('pay_now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('pay_via_wallet'));
    await tester.pump();
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();

    expect(host.auctionService.payCommissionCalls.length, 1);
    expect(find.text('commission_paid_successfully'), findsNothing);
    expect(find.text('pay-failed'), findsOneWidget);
    expect(host.auctionService.detailsCalls.length, detailsCallsBefore);
    expect(find.byType(BiddingDetailsScreen), findsOneWidget);
  });

  testWidgets('offline dialog controllers are disposed after submit',
      (tester) async {
    final host = AuctionHost(
      offlinePayment: cfg.OfflinePayment(name: 'Offline'),
    );
    addTearDown(host.dispose);
    await _loadModel(host, _deliveredJson());
    host.auctionService.payCommissionResponse = ok({'redirect_link': ''});
    await host.pump(
      tester,
      BiddingDetailsScreen(detailsProduct: _deliveredDetails()),
    );
    await tester.pump();
    await tester.pump();
    final controllers = await openOfflineDialog(tester, host);
    navigatorKey.currentState!.pop(true);
    await tester.pumpAndSettle();

    expect(host.auctionService.payCommissionCalls.length, 1);
    expect(() => controllers.paymentBy.addListener(() {}),
        throwsFlutterError);
    expect(() => controllers.transactionId.addListener(() {}),
        throwsFlutterError);
    expect(() => controllers.paymentNote.addListener(() {}),
        throwsFlutterError);
  });

  testWidgets('offline dialog controllers are disposed after cancel',
      (tester) async {
    final host = AuctionHost(
      offlinePayment: cfg.OfflinePayment(name: 'Offline'),
    );
    addTearDown(host.dispose);
    await _loadModel(host, _deliveredJson());
    await host.pump(
      tester,
      BiddingDetailsScreen(detailsProduct: _deliveredDetails()),
    );
    await tester.pump();
    await tester.pump();
    final controllers = await openOfflineDialog(tester, host);
    await tester.tap(find.text('cancel'));
    await tester.pumpAndSettle();

    expect(host.auctionService.payCommissionCalls, isEmpty);
    expect(find.byType(OfflinePaymentDialogWidget), findsNothing);
    expect(() => controllers.paymentBy.addListener(() {}),
        throwsFlutterError);
    expect(() => controllers.transactionId.addListener(() {}),
        throwsFlutterError);
    expect(() => controllers.paymentNote.addListener(() {}),
        throwsFlutterError);
  });

  testWidgets('pop handler pops route when not from notification',
      (tester) async {
    final host = AuctionHost();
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
                  builder: (_) => BiddingDetailsScreen(),
                ),
              ),
              child: const Text('open-bidding'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-bidding'));
    await tester.pumpAndSettle();
    expect(find.byType(BiddingDetailsScreen), findsOneWidget);
    navigatorKey.currentState!.maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(BiddingDetailsScreen), findsNothing);
    expect(find.text('open-bidding'), findsOneWidget);
  });
}
