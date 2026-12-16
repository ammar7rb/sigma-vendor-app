import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_details_model.dart';

void main() {
  test('seller order details parse amounts, proof images and edit history', () {
    final model = OrderDetailsModel.fromJson({
      'id': 5,
      'order_id': 9,
      'product_id': 3,
      'seller_id': 2,
      'qty': 2,
      'price': 21.5,
      'tax': 1.05,
      'discount': 0.5,
      'tax_model': 'include',
      'delivery_status': 'delivered',
      'payment_status': 'paid',
      'variant': 'blue',
      'discount_type': 'flat',
      'refund_request': 1,
      'current_stock': 8,
      'current_price': '22.75',
      'verification_images': [
        {
          'id': 1,
          'order_id': 9,
          'image': 'proof.png',
          'created_at': '2026-01-01',
        }
      ],
      'latest_edit_history': {
        'id': 4,
        'order_id': 9,
        'edit_by': 'seller',
        'order_amount': '100',
        'order_due_amount': '12.5',
        'order_return_amount': '0',
        'order_due_payment_method': 'wallet',
        'order_due_payment_status': 'pending',
        'order_return_payment_status': 'none',
      },
    });
    expect(model.id, 5);
    expect(model.orderId, 9);
    expect(model.productId, 3);
    expect(model.sellerId, 2);
    expect(model.qty, 2);
    expect(model.price, 21.5);
    expect(model.tax, 1.05);
    expect(model.discount, 0.5);
    expect(model.deliveryStatus, 'delivered');
    expect(model.paymentStatus, 'paid');
    expect(model.variant, 'blue');
    expect(model.discountType, 'flat');
    expect(model.refundRequest, 1);
    expect(model.currentProductStock, 8);
    expect(model.currentProductPrice, 22.75);
    expect(model.verificationImages!.single.image, 'proof.png');
    expect(model.latestEditHistory!.orderAmount, 100);
    expect(model.latestEditHistory!.orderDueAmount, 12.5);
    expect(model.latestEditHistory!.orderDuePaymentMethod, 'wallet');
  });

  test('seller order details tolerate omitted optional collections', () {
    final model = OrderDetailsModel.fromJson({
      'id': 6,
      'order_id': 10,
      'product_id': 4,
      'seller_id': 3,
      'qty': 1,
      'price': 10,
      'tax': 0,
      'discount': 0,
    });
    expect(model.id, 6);
    expect(model.verificationImages, isNull);
    expect(model.latestEditHistory, isNull);
    expect(model.orderEditHistory, isNull);
    expect(model.productDetails, isNull);
    expect(model.currentProductPrice, 0);
  });
}
