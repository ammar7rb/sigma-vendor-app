import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_bid_list_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auctionAi/auction_ai_info_model.dart';

void main() {
  test('auction flags and commission survive sparse responses', () {
    final bid = AuctionBid.fromJson({'is_my_bid': 1, 'is_lead_bid': true, 'is_withdraw_bid': '0'});
    expect(bid.isMyBid, isTrue);
    expect(bid.isLeadBid, isTrue);
    expect(bid.isWithdrawBid, isFalse);
    final product = AuctionProduct.fromJson({'admin_commission_given': true});
    expect(product.thumbnailFullUrl, isNull);
    expect(product.adminCommissionGiven, isTrue);
    final info = AuctionInfoData.fromJson({});
    expect(info.taxNames, isEmpty);
    expect(info.taxIds, isEmpty);
  });
}
