import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_details_model.dart';

Map<String, dynamic> _fullProductJson() => <String, dynamic>{
      'id': '15',
      'name': 'Vintage Watch',
      'details': 'Works well',
      'product_type': 'auction',
      'item_condition': 'used',
      'return_policy': '7 days',
      'status': 'active',
      'approval_status': 'approved',
      'auction_status': 'live',
      'rejected_note': null,
      'video_url': 'https://example.com/v.mp4',
      'start_time': '2026-01-01 10:00:00',
      'end_time': '2026-01-10 10:00:00',
      'created_at': '2025-12-30 10:00:00',
      'updated_at': '2026-01-02 10:00:00',
      'entry_fee': 25,
      'starting_price': '100.5',
      'minimum_increment_amount': 5,
      'maximum_decrement_amount': '2.25',
      'shipping_fee': null,
      'current_highest_bid_amount': '140.75',
      'highest_bid_amount': '150',
      'total_bids': '7',
      'total_participants': 12,
      'total_views': 9.5,
      'auction_details': {
        'start_time': '2026-01-01 10:00:00',
        'end_time': '2026-01-10 10:00:00',
        'highest_bid_amount': '150',
        'total_bids': '7',
        'total_participants': 12,
        'total_views': 80,
        'status': 'live',
      },
      'thumbnail_full_url': {'key': 'thumb.png', 'path': 'https://cdn/thumb.png', 'status': 200},
      'preview_file_full_url': {'key': 'prev.png', 'path': 'https://cdn/prev.png', 'status': 404},
      'meta_image_full_url': {'key': 'meta.png', 'path': 'https://cdn/meta.png', 'status': 200},
      'images_full_url': [
        {'key': 'a.png', 'path': 'https://cdn/a.png', 'status': 200},
        'not-a-map',
        3,
      ],
      'brand': {'id': '4', 'name': 'Rolex'},
      'category': {'id': 9, 'name': 'Watches'},
      'seo_info': {
        'title': 'SEO title',
        'description': 'SEO desc',
        'image_full_url': {'key': 'seo.png', 'path': 'https://cdn/seo.png', 'status': 200},
      },
      'tax_vats': [
        {
          'tax': {'name': 'VAT', 'tax_rate': '14'}
        },
        {'tax': null},
        'skip-me',
      ],
      'approved_at': '2026-01-01 09:00:00',
      'approved_by_admin_id': '3',
      'auction_insights': {
        'total_bids': '7',
        'avg_bid_increase': '4.5',
        'highest_jump': 10,
      },
      'winner': {
        'id': 44,
        'f_name': 'Ahmed',
        'l_name': 'Ali',
        'image': 'https://cdn/user.png',
        'image_full_url': {'key': 'user.png', 'path': 'https://cdn/user.png', 'status': 200},
      },
      'delivery_status': 'ready_to_delivery',
      'payment_status': 'paid',
      'shipping_address_id': '21',
      'shipping_address_info': '{"contact_person_name":"Ali","phone":"0100","city":"Cairo","zip":"11","address":"Street 1","country":"Egypt","email":"a@b.c","latitude":"30.1","longitude":"31.2"}',
      'billing_address_id': 22,
      'billing_address_info': {
        'contact_person_name': 'Mona',
        'phone': '0200',
        'address': 'Street 2',
      },
      'admin_commission_given': 1,
      'transactions': [
        {
          'id': '5',
          'auction_product_id': 15,
          'user_id': '44',
          'bid_id': 88,
          'type': 'bid',
          'amount': '150.0',
          'currency_code': 'EGP',
          'payment_method': 'wallet',
          'payment_info': {'note': 'x'},
          'payment_status': 'paid',
          'transaction_ref': 'REF-1',
          'created_at': '2026-01-02',
          'updated_at': '2026-01-03',
        },
        'not-a-map',
      ],
      'tracking_url': 'https://track/1',
      'billing_same_as_shipping': true,
      'video_provider': 'youtube',
      'youtube_video_url': 'https://youtu.be/x',
      'custom_video_url_full_url': {
        'key': 'custom.mp4',
        'path': 'https://cdn/custom.mp4',
        'status': 200,
      },
    };

void main() {
  group('AuctionProductDetailsModel.fromJson', () {
    test('parses all top-level sections', () {
      final model = AuctionProductDetailsModel.fromJson({
        'product': _fullProductJson(),
        'auction_payment': {
          'id': '1',
          'auction_product_id': 15,
          'user_id': '2',
          'bid_id': 3,
          'type': 'payment',
          'amount': '50.5',
          'currency_code': 'USD',
          'payment_method': 'wallet',
          'payment_info': {'k': 'v'},
          'payment_status': 'paid',
          'transaction_ref': 'TX-1',
          'created_at': 'c',
          'updated_at': 'u',
        },
        'delivered_payout': {
          'claim_payment_method': 'wallet',
          'breakdown': {
            'bid_amount': '150',
            'shipping_fee': 10,
            'tax_amount': '5.5',
            'tax_type': 'percent',
            'total_payable': '165.5',
            'commission_percentage': '10',
            'commission_amount': '15',
            'vendor_receivable': '150.5',
          },
        },
        'auction_withdraw': {
          'id': '9',
          'owner_type': 'vendor',
          'owner_id': 2,
          'auction_product_id': 15,
          'amount': '150.5',
          'commission_amount': '15',
          'withdrawal_method_id': '3',
          'withdrawal_method_fields': {'bank': 'CAI'},
          'transaction_note': 'note',
          'request_time': 'req',
          'status': 'approved',
          'created_at': 'c',
          'updated_at': 'u',
          'denied_note': null,
        },
      });

      final product = model.product!;
      expect(product.id, 15);
      expect(product.name, 'Vintage Watch');
      expect(product.details, 'Works well');
      expect(product.productType, 'auction');
      expect(product.itemCondition, 'used');
      expect(product.returnPolicy, '7 days');
      expect(product.status, 'active');
      expect(product.approvalStatus, 'approved');
      expect(product.auctionStatus, 'live');
      expect(product.rejectedNote, isNull);
      expect(product.videoUrl, 'https://example.com/v.mp4');
      expect(product.startTime, '2026-01-01 10:00:00');
      expect(product.endTime, '2026-01-10 10:00:00');
      expect(product.createdAt, '2025-12-30 10:00:00');
      expect(product.updatedAt, '2026-01-02 10:00:00');
      expect(product.entryFee, 25.0);
      expect(product.startingPrice, 100.5);
      expect(product.minimumIncrementAmount, 5.0);
      expect(product.maximumDecrementAmount, 2.25);
      expect(product.shippingFee, isNull);
      expect(product.currentHighestBidAmount, 140.75);
      expect(product.highestBidAmount, 150.0);
      expect(product.totalBids, 7);
      expect(product.totalParticipants, 12);
      expect(product.totalViews, isNull);

      expect(product.auctionDetails!.highestBidAmount, 150.0);
      expect(product.auctionDetails!.totalBids, 7);
      expect(product.auctionDetails!.totalParticipants, 12);
      expect(product.auctionDetails!.totalViews, 80);
      expect(product.auctionDetails!.status, 'live');

      expect(product.thumbnailFullUrl!.path, 'https://cdn/thumb.png');
      expect(product.previewFileFullUrl!.path, '');
      expect(product.metaImageFullUrl!.path, 'https://cdn/meta.png');
      expect(product.imagesFullUrl!.length, 1);
      expect(product.imagesFullUrl!.single.path, 'https://cdn/a.png');

      expect(product.brand!.id, 4);
      expect(product.brand!.name, 'Rolex');
      expect(product.category!.id, 9);
      expect(product.category!.name, 'Watches');
      expect(product.seoInfo!.title, 'SEO title');
      expect(product.seoInfo!.description, 'SEO desc');
      expect(product.seoInfo!.imageFullUrl!.path, 'https://cdn/seo.png');

      expect(product.taxVats!.length, 2);
      expect(product.taxVats![0].tax!.name, 'VAT');
      expect(product.taxVats![0].tax!.taxRate, 14.0);
      expect(product.taxVats![1].tax, isNull);

      expect(product.approvedAt, '2026-01-01 09:00:00');
      expect(product.approvedByAdminId, 3);
      expect(product.auctionInsights!.totalBids, 7);
      expect(product.auctionInsights!.avgBidIncrease, 4.5);
      expect(product.auctionInsights!.highestJump, 10.0);

      expect(product.winner!.id, 44);
      expect(product.winner!.fName, 'Ahmed');
      expect(product.winner!.lName, 'Ali');
      expect(product.winner!.image, 'https://cdn/user.png');
      expect(product.winner!.imageFullUrl!.path, 'https://cdn/user.png');

      expect(product.deliveryStatus, 'ready_to_delivery');
      expect(product.paymentStatus, 'paid');
      expect(product.shippingAddressId, 21);
      expect(product.shippingAddressInfo!.contactPersonName, 'Ali');
      expect(product.shippingAddressInfo!.phone, '0100');
      expect(product.shippingAddressInfo!.city, 'Cairo');
      expect(product.shippingAddressInfo!.zip, '11');
      expect(product.shippingAddressInfo!.address, 'Street 1');
      expect(product.shippingAddressInfo!.country, 'Egypt');
      expect(product.shippingAddressInfo!.email, 'a@b.c');
      expect(product.shippingAddressInfo!.latitude, '30.1');
      expect(product.shippingAddressInfo!.longitude, '31.2');

      expect(product.billingAddressId, 22);
      expect(product.billingAddressInfo!.contactPersonName, 'Mona');
      expect(product.billingAddressInfo!.phone, '0200');
      expect(product.billingAddressInfo!.address, 'Street 2');
      expect(product.billingAddressInfo!.city, isNull);

      expect(product.adminCommissionGiven, isTrue);
      expect(product.transactions!.length, 1);
      final tx = product.transactions!.single;
      expect(tx.id, 5);
      expect(tx.auctionProductId, 15);
      expect(tx.userId, 44);
      expect(tx.bidId, 88);
      expect(tx.type, 'bid');
      expect(tx.amount, 150.0);
      expect(tx.currencyCode, 'EGP');
      expect(tx.paymentMethod, 'wallet');
      expect(tx.paymentInfo, {'note': 'x'});
      expect(tx.paymentStatus, 'paid');
      expect(tx.transactionRef, 'REF-1');
      expect(tx.createdAt, '2026-01-02');
      expect(tx.updatedAt, '2026-01-03');

      expect(product.trackingUrl, 'https://track/1');
      expect(product.billingSameAsShipping, isTrue);
      expect(product.videoProvider, 'youtube');
      expect(product.youtubeVideoUrl, 'https://youtu.be/x');
      expect(product.customVideoUrlFullUrl!.path, 'https://cdn/custom.mp4');

      final payment = model.auctionPayment!;
      expect(payment.id, 1);
      expect(payment.auctionProductId, 15);
      expect(payment.userId, 2);
      expect(payment.bidId, 3);
      expect(payment.type, 'payment');
      expect(payment.amount, 50.5);
      expect(payment.currencyCode, 'USD');
      expect(payment.paymentMethod, 'wallet');
      expect(payment.paymentInfo, {'k': 'v'});
      expect(payment.paymentStatus, 'paid');
      expect(payment.transactionRef, 'TX-1');
      expect(payment.createdAt, 'c');
      expect(payment.updatedAt, 'u');

      final payout = model.deliveredPayout!;
      expect(payout.claimPaymentMethod, 'wallet');
      final breakdown = payout.breakdown!;
      expect(breakdown.bidAmount, 150.0);
      expect(breakdown.shippingFee, 10.0);
      expect(breakdown.taxAmount, 5.5);
      expect(breakdown.taxType, 'percent');
      expect(breakdown.totalPayable, 165.5);
      expect(breakdown.commissionPercentage, 10.0);
      expect(breakdown.commissionAmount, 15.0);
      expect(breakdown.vendorReceivable, 150.5);

      final withdrawInfo = model.auctionWithdrawInfo!;
      expect(withdrawInfo.breakdown, isNull);
      final withdraw = withdrawInfo.withdraw!;
      expect(withdraw.id, 9);
      expect(withdraw.ownerType, 'vendor');
      expect(withdraw.ownerId, 2);
      expect(withdraw.auctionProductId, 15);
      expect(withdraw.amount, 150.5);
      expect(withdraw.commissionAmount, 15.0);
      expect(withdraw.withdrawalMethodId, 3);
      expect(withdraw.withdrawalMethodFields, {'bank': 'CAI'});
      expect(withdraw.transactionNote, 'note');
      expect(withdraw.requestTime, 'req');
      expect(withdraw.status, 'approved');
      expect(withdraw.createdAt, 'c');
      expect(withdraw.updatedAt, 'u');
      expect(withdraw.deniedNote, isNull);
    });

    test('missing keys leave fields null apart from highestBidAmount quirk', () {
      final model = AuctionProductDetailsModel.fromJson({});
      expect(model.product, isNull);
      expect(model.auctionPayment, isNull);
      expect(model.deliveredPayout, isNull);
      expect(model.auctionWithdrawInfo, isNull);

      final product = AuctionDetailsProduct.fromJson({});
      expect(product.id, isNull);
      expect(product.name, isNull);
      expect(product.entryFee, isNull);
      expect(product.highestBidAmount, 0.0);
      expect(product.totalBids, isNull);
      expect(product.auctionDetails, isNull);
      expect(product.thumbnailFullUrl, isNull);
      expect(product.previewFileFullUrl, isNull);
      expect(product.metaImageFullUrl, isNull);
      expect(product.imagesFullUrl, isNull);
      expect(product.brand, isNull);
      expect(product.category, isNull);
      expect(product.seoInfo, isNull);
      expect(product.taxVats, isNull);
      expect(product.approvedByAdminId, isNull);
      expect(product.auctionInsights, isNull);
      expect(product.winner, isNull);
      expect(product.shippingAddressInfo, isNull);
      expect(product.billingAddressInfo, isNull);
      expect(product.adminCommissionGiven, isFalse);
      expect(product.transactions, isNull);
      expect(product.billingSameAsShipping, isFalse);
      expect(product.customVideoUrlFullUrl, isNull);
    });

    test('highestBidAmount falls back to zero for malformed values', () {
      expect(AuctionDetailsProduct.fromJson({'highest_bid_amount': 'bad'}).highestBidAmount, 0.0);
      expect(AuctionDetailsProduct.fromJson({'highest_bid_amount': null}).highestBidAmount, 0.0);
      expect(AuctionDetailsProduct.fromJson({'highest_bid_amount': 75}).highestBidAmount, 75.0);
      expect(AuctionDetailsProduct.fromJson({'highest_bid_amount': '75.25'}).highestBidAmount, 75.25);
    });

    test('numeric and string coercions handle malformed server values', () {
      final product = AuctionDetailsProduct.fromJson({
        'id': 'bad',
        'entry_fee': 'bad',
        'starting_price': true,
        'minimum_increment_amount': 4,
        'maximum_decrement_amount': 4.5,
        'total_bids': 5.0,
        'total_participants': '8',
        'total_views': 'bad',
        'approved_by_admin_id': 'bad',
        'shipping_address_id': 5.5,
      });
      expect(product.id, isNull);
      expect(product.entryFee, isNull);
      expect(product.startingPrice, isNull);
      expect(product.minimumIncrementAmount, 4.0);
      expect(product.maximumDecrementAmount, 4.5);
      expect(product.totalBids, isNull);
      expect(product.totalParticipants, 8);
      expect(product.totalViews, isNull);
      expect(product.approvedByAdminId, isNull);
      expect(product.shippingAddressId, isNull);

      expect(AuctionDetailsProduct.fromJson({'id': 12}).id, 12);
      expect(AuctionDetailsProduct.fromJson({'id': '12'}).id, 12);
    });

    test('list sections ignore non-map entries and non-list values', () {
      final product = AuctionDetailsProduct.fromJson({
        'images_full_url': 'oops',
        'tax_vats': {'tax': 'not-list'},
        'transactions': 7,
      });
      expect(product.imagesFullUrl, isNull);
      expect(product.taxVats, isNull);
      expect(product.transactions, isNull);

      final emptyLists = AuctionDetailsProduct.fromJson({
        'images_full_url': [],
        'tax_vats': [],
        'transactions': [],
      });
      expect(emptyLists.imagesFullUrl, isEmpty);
      expect(emptyLists.taxVats, isEmpty);
      expect(emptyLists.transactions, isEmpty);

      final mixed = AuctionDetailsProduct.fromJson({
        'images_full_url': [1, 'x', <String, dynamic>{'key': 'ok', 'path': 'p', 'status': 200}],
        'tax_vats': [null, 'x', <String, dynamic>{'tax': null}],
        'transactions': [null, <String, dynamic>{'id': '2'}],
      });
      expect(mixed.imagesFullUrl!.single.key, 'ok');
      expect(mixed.taxVats!.single.tax, isNull);
      expect(mixed.transactions!.single.id, 2);
    });

    test('boolean flags accept true and numeric 1 only', () {
      expect(
        AuctionDetailsProduct.fromJson({
          'admin_commission_given': true,
          'billing_same_as_shipping': 1,
        }).adminCommissionGiven,
        isTrue,
      );
      expect(
        AuctionDetailsProduct.fromJson({
          'admin_commission_given': true,
          'billing_same_as_shipping': 1,
        }).billingSameAsShipping,
        isTrue,
      );
      expect(
        AuctionDetailsProduct.fromJson({
          'admin_commission_given': 'true',
          'billing_same_as_shipping': 0,
        }).adminCommissionGiven,
        isFalse,
      );
      expect(
        AuctionDetailsProduct.fromJson({
          'admin_commission_given': 'true',
          'billing_same_as_shipping': 0,
        }).billingSameAsShipping,
        isFalse,
      );
    });

    test('address info accepts maps, JSON strings and rejects other shapes', () {
      final fromString = AuctionDetailsProduct.fromJson({
        'shipping_address_info': '{"contact_person_name":"S","address":"A"}',
      });
      expect(fromString.shippingAddressInfo!.contactPersonName, 'S');
      expect(fromString.shippingAddressInfo!.address, 'A');

      final fromMap = AuctionDetailsProduct.fromJson({
        'shipping_address_info': <String, dynamic>{'contact_person_name': 'M'},
      });
      expect(fromMap.shippingAddressInfo!.contactPersonName, 'M');

      for (final bad in <dynamic>[
        null,
        'not-json',
        '[1,2]',
        '"a string"',
        12,
        ['a'],
      ]) {
        final product = AuctionDetailsProduct.fromJson({'shipping_address_info': bad});
        expect(product.shippingAddressInfo, isNull, reason: 'value=$bad');
      }
    });
  });

  group('serialization and nested model parsing', () {
    test('AuctionPayment toJson emits snake_case keys', () {
      final payment = AuctionPayment.fromJson({
        'id': 1,
        'auction_product_id': 2,
        'user_id': 3,
        'bid_id': 4,
        'type': 't',
        'amount': '12.5',
        'currency_code': 'EGP',
        'payment_method': 'wallet',
        'payment_info': 'info',
        'payment_status': 'paid',
        'transaction_ref': 'ref',
        'created_at': 'c',
        'updated_at': 'u',
      });
      expect(payment.toJson(), {
        'id': 1,
        'auction_product_id': 2,
        'user_id': 3,
        'bid_id': 4,
        'type': 't',
        'amount': 12.5,
        'currency_code': 'EGP',
        'payment_method': 'wallet',
        'payment_info': 'info',
        'payment_status': 'paid',
        'transaction_ref': 'ref',
        'created_at': 'c',
        'updated_at': 'u',
      });
    });

    test('DeliveredPayout, PayoutBreakdown, AuctionWithdrawInfo and Withdraw round-trip', () {
      final payout = DeliveredPayout.fromJson({
        'claim_payment_method': 'wallet',
        'breakdown': {
          'bid_amount': 1,
          'shipping_fee': 2,
          'tax_amount': 3,
          'tax_type': 'fixed',
          'total_payable': 6,
          'commission_percentage': 5,
          'commission_amount': 0.5,
          'vendor_receivable': 5.5,
        },
      });
      expect(payout.toJson()['claim_payment_method'], 'wallet');
      final breakdownMap = payout.toJson()['breakdown'] as Map<String, dynamic>;
      expect(breakdownMap['bid_amount'], 1.0);
      expect(breakdownMap['shipping_fee'], 2.0);
      expect(breakdownMap['tax_amount'], 3.0);
      expect(breakdownMap['tax_type'], 'fixed');
      expect(breakdownMap['total_payable'], 6.0);
      expect(breakdownMap['commission_percentage'], 5.0);
      expect(breakdownMap['commission_amount'], 0.5);
      expect(breakdownMap['vendor_receivable'], 5.5);

      final emptyPayout = DeliveredPayout.fromJson({});
      expect(emptyPayout.claimPaymentMethod, isNull);
      expect(emptyPayout.breakdown, isNull);
      expect(emptyPayout.toJson(), {'claim_payment_method': null, 'breakdown': null});

      final withdrawInfo = AuctionWithdrawInfo.fromJson({
        'withdraw': {
          'id': 7,
          'owner_type': 'vendor',
          'owner_id': 1,
          'auction_product_id': 2,
          'amount': '9.5',
          'commission_amount': '1.5',
          'withdrawal_method_id': 5,
          'withdrawal_method_fields': {'k': 'v'},
          'transaction_note': 'note',
          'request_time': '2026-01-01',
          'status': 'pending',
          'created_at': 'c',
          'updated_at': 'u',
          'denied_note': 'denied',
        },
        'breakdown': {'bid_amount': '9.5'},
      });
      expect(withdrawInfo.withdraw!.deniedNote, 'denied');
      expect(withdrawInfo.breakdown!.bidAmount, 9.5);
      final infoJson = withdrawInfo.toJson();
      expect(infoJson['withdraw']['id'], 7);
      expect(infoJson['withdraw']['withdrawal_method_fields'], {'k': 'v'});
      expect(infoJson['breakdown']['bid_amount'], 9.5);

      final emptyWithdraw = AuctionWithdrawInfo.fromJson({});
      expect(emptyWithdraw.withdraw, isNull);
      expect(emptyWithdraw.breakdown, isNull);
      expect(emptyWithdraw.toJson(), {'withdraw': null, 'breakdown': null});
    });

    test('nested info models parse their fields', () {
      final info = AuctionDetailsInfo.fromJson({});
      expect(info.startTime, isNull);
      expect(info.totalBids, isNull);
      expect(info.status, isNull);

      final bidCustomer = AuctionBidCustomer.fromJson({
        'id': '8',
        'f_name': 'F',
        'l_name': 'L',
        'image': 'img',
        'image_full_url': {'key': 'k', 'path': 'p', 'status': 200},
      });
      expect(bidCustomer.id, 8);
      expect(bidCustomer.fName, 'F');
      expect(bidCustomer.lName, 'L');
      expect(bidCustomer.image, 'img');
      expect(bidCustomer.imageFullUrl!.path, 'p');
      expect(AuctionBidCustomer.fromJson({}).imageFullUrl, isNull);

      final brand = AuctionBrandInfo.fromJson({});
      expect(brand.id, isNull);
      expect(brand.name, isNull);
      final category = AuctionCategoryInfo.fromJson({});
      expect(category.id, isNull);
      expect(category.name, isNull);
      final seo = AuctionSeoInfo.fromJson({});
      expect(seo.title, isNull);
      expect(seo.description, isNull);
      expect(seo.imageFullUrl, isNull);
      final taxVat = AuctionTaxVatInfo.fromJson({});
      expect(taxVat.tax, isNull);
      final tax = AuctionTaxInfo.fromJson({});
      expect(tax.name, isNull);
      expect(tax.taxRate, isNull);
      final insights = AuctionInsights.fromJson({});
      expect(insights.totalBids, isNull);
      expect(insights.avgBidIncrease, isNull);
      expect(insights.highestJump, isNull);
      final tx = AuctionTransaction.fromJson({});
      expect(tx.id, isNull);
      expect(tx.amount, isNull);
    });

    test('AuctionAddressInfo parses every field', () {
      final address = AuctionAddressInfo.fromJson({
        'contact_person_name': 'Name',
        'phone': 'Phone',
        'city': 'City',
        'zip': 'Zip',
        'address': 'Address',
        'country': 'Country',
        'email': 'Email',
        'latitude': 'Lat',
        'longitude': 'Lng',
      });
      expect(address.contactPersonName, 'Name');
      expect(address.phone, 'Phone');
      expect(address.city, 'City');
      expect(address.zip, 'Zip');
      expect(address.address, 'Address');
      expect(address.country, 'Country');
      expect(address.email, 'Email');
      expect(address.latitude, 'Lat');
      expect(address.longitude, 'Lng');
    });

    test('Winner.fromJson reads the winner fields', () {
      final winner = Winner.fromJson({
        'id': 5,
        'f_name': 'First',
        'l_name': 'Last',
        'image': 'img.png',
        'image_full_url': {'key': 'k', 'path': 'p', 'status': 200},
      });
      expect(winner.id, 5);
      expect(winner.fName, 'First');
      expect(winner.lName, 'Last');
      expect(winner.image, 'img.png');
      expect(winner.imageFullUrl!.path, 'p');
    });
  });
}
