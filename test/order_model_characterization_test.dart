import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/domain/model/top_delivery_man.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';

void main() {
  group('OrderModel.fromJson', () {
    test('parses paging fields and orders list', () {
      final model = OrderModel.fromJson({
        'total_size': '12',
        'limit': '10',
        'offset': 2,
        'orders': [
          {'id': 1, 'order_status': 'pending'},
          {'id': '2', 'order_status': 'delivered'},
        ],
      });
      expect(model.totalSize, 12);
      expect(model.limit, 10);
      expect(model.offset, 2);
      expect(model.orders!.map((o) => o.id), [1, 2]);
      expect(model.orders!.last.orderStatus, 'delivered');
    });

    test('missing or malformed paging values become null and orders stay null',
        () {
      final model = OrderModel.fromJson({'total_size': 'n/a'});
      expect(model.totalSize, isNull);
      expect(model.limit, isNull);
      expect(model.offset, isNull);
      expect(model.orders, isNull);
    });
  });

  group('Order constructor', () {
    test('default constructor leaves every optional field unset', () {
      final order = Order();
      expect(order.id, isNull);
      expect(order.orderStatus, isNull);
      expect(order.customerId, isNull);
      expect(order.orderAmount, isNull);
      expect(order.shipping, isNull);
      expect(order.extraDiscount, isNull);
      expect(order.deliveryMan, isNull);
      expect(order.offlinePayments, isNull);
      expect(order.detailsLocked, isFalse);
      expect(order.fulfillmentEligibility, isNull);
      expect(order.restrictedAccessToken, isNull);
      expect(order.maskedOrderReference, isNull);
      expect(order.commerceFlowStatus, isNull);
    });

    test('assigns id, status and every named parameter to its getter', () {
      final shippingAddress = BillingAddressData(
          id: 4, city: 'Cairo', address: 'Street 1', phone: '010');
      final billingAddress =
          BillingAddressData(id: 5, city: 'Giza', address: 'Street 2');
      final customer = Customer(id: 8, name: 'Buyer', phone: '011');
      final shipping = Shipping(
          id: 6, creatorId: 1, title: 'Fast', cost: 12.5, status: 1);
      final deliveryMan = DeliveryMan(id: 9, fName: 'Ali', isOnline: 1);
      final offline = OfflinePayments(
          id: 3, infoKey: ['k'], infoValue: ['v'], createdAt: 'c');

      final order = Order(
        id: 77,
        customerId: 12,
        customerType: 'customer',
        paymentStatus: 'paid',
        orderStatus: 'processing',
        paymentMethod: 'cash_on_delivery',
        transactionRef: 'TX-1',
        orderAmount: 250.75,
        paidAmount: 100.25,
        shippingAddressData: shippingAddress,
        billingAddressData: billingAddress,
        shippingCost: 20.5,
        createdAt: '2026-01-01',
        updatedAt: '2026-01-02',
        discountAmount: 5.5,
        discountType: 'flat',
        customer: customer,
        deliveryManId: 9,
        orderNote: 'leave at door',
        orderType: 'POS',
        shipping: shipping,
        extraDiscount: 3.25,
        extraDiscountType: 'amount',
        deliveryType: 'seller',
        thirdPartyServiceNam: 'Aramex',
        thirdPartyTrackingId: 'TRK-9',
        deliverymanCharge: 7.5,
        expectedDeliveryDate: '2026-01-05',
        deliveryMan: deliveryMan,
        offlinePayments: offline,
        bringCashAmount: 300,
        referAndEarnDiscount: 1.5,
        bringChangeAmountCurrency: 'EGP',
        isShippingFree: true,
        shippingResponsibility: 'seller',
        editedStatus: 1,
        editDueAmount: 15,
        editReturnAmount: 2.5,
        initOrderAmount: 260,
      );

      expect(order.id, 77);
      expect(order.orderStatus, 'processing');
      expect(order.customerId, 12);
      expect(order.customerType, 'customer');
      expect(order.paymentStatus, 'paid');
      expect(order.paymentMethod, 'cash_on_delivery');
      expect(order.transactionRef, 'TX-1');
      expect(order.orderAmount, 250.75);
      expect(order.paidAmount, 100.25);
      expect(order.shippingAddressData, same(shippingAddress));
      expect(order.billingAddressData, same(billingAddress));
      expect(order.shippingCost, 20.5);
      expect(order.createdAt, '2026-01-01');
      expect(order.updatedAt, '2026-01-02');
      expect(order.discountAmount, 5.5);
      expect(order.discountType, 'flat');
      expect(order.customer, same(customer));
      expect(order.deliveryManId, 9);
      expect(order.orderNote, 'leave at door');
      expect(order.orderType, 'POS');
      expect(order.shipping, same(shipping));
      expect(order.extraDiscount, 3.25);
      expect(order.extraDiscountType, 'amount');
      expect(order.deliveryType, 'seller');
      expect(order.thirdPartyServiceName, 'Aramex');
      expect(order.thirdPartyTrackingId, 'TRK-9');
      expect(order.deliverymanCharge, 7.5);
      expect(order.expectedDeliveryDate, '2026-01-05');
      expect(order.deliveryMan, same(deliveryMan));
      expect(order.offlinePayments, same(offline));
      expect(order.paymentBy, isNull);
      expect(order.paymentNote, isNull);
      expect(order.isGuest, isNull);
      expect(order.verificationCode, isNull);
      expect(order.totalProductPrice, isNull);
      expect(order.totalProductDiscount, isNull);
      expect(order.totalTaxAmount, isNull);
      expect(order.orderDetails, isNull);
      expect(order.tRef, isNull);
      expect(order.bringCashAmount, 300);
      expect(order.referAndEarnDiscount, 1.5);
      expect(order.bringChangeAmountCurrency, 'EGP');
      expect(order.isShippingFree, isTrue);
      expect(order.shippingResponsibility, 'seller');
      expect(order.editedStatus, 1);
      expect(order.editDueAmount, 15);
      expect(order.editReturnAmount, 2.5);
      expect(order.initOrderAmount, 260);
    });

    test('nullable optional references stay null when omitted', () {
      final order = Order(id: 1, shipping: null, deliveryMan: null, offlinePayments: null);
      expect(order.id, 1);
      expect(order.shipping, isNull);
      expect(order.deliveryMan, isNull);
      expect(order.offlinePayments, isNull);
      expect(order.extraDiscount, isNull);
      expect(order.deliveryType, isNull);
    });
  });

  group('Order.fromJson', () {
    Map<String, dynamic> fullJson() => {
          'id': '12',
          'details_locked': true,
          'fulfillment_eligibility': {
            'has_restrictions': true,
            'portions': []
          },
          'restricted_access_token': 'tok-1',
          'order_reference': 'ORD-12',
          'flow_status': 'flow-1',
          'customer_id': '44',
          'customer_type': 'customer',
          'payment_status': 'paid',
          'order_status': 'processing',
          'payment_method': 'cash_on_delivery',
          'transaction_ref': 'TX',
          'payment_by': 'wallet',
          'payment_note': 'note',
          'order_amount': '120.50',
          'paid_amount': 20,
          'shipping_cost': '15.25',
          'shipping_address_data': {
            'id': 1,
            'contact_person_name': 'Buyer',
            'address_type': 'shipping',
            'address': 'Main street',
            'city': 'Cairo',
            'zip': '12345',
            'phone': '01000000000',
            'email': 'a@b.com',
            'created_at': 'c',
            'updated_at': 'u',
            'country': 'Egypt',
            'latitude': '30.1',
            'longitude': '31.2',
            'state': 'Cairo',
            'district': 'Nasr',
            'area': 'Area',
            'street': 'Street',
            'building_number': 7,
            'floor': 2,
            'unit_number': 3,
            'landmark': 'Mosque',
          },
          'billing_address_data': {
            'id': 2,
            'city': 'Giza',
          },
          'created_at': '2026-01-01',
          'updated_at': '2026-01-02',
          'delivery_man_id': 5,
          'discount_amount': '3.5',
          'discount_type': 'flat',
          'customer': {
            'id': 44,
            'name': 'Buyer',
            'f_name': 'Buy',
            'l_name': 'Er',
            'phone': '01000000000',
            'image': 'u.png',
            'email': 'a@b.com',
            'email_verified_at': 'ev',
            'created_at': 'c',
            'updated_at': 'u',
            'street_address': 'Main',
            'country': 'Egypt',
            'city': 'Cairo',
            'zip': '12345',
            'house_no': '7',
            'apartment_no': '3',
            'cm_firebase_token': 'tok',
            'delivery_man': {'id': 9, 'f_name': 'Ali', 'is_online': 1},
            'image_full_url': {'key': 'k', 'path': 'u.png', 'status': 200},
          },
          'order_note': 'note',
          'order_type': 'POS',
          'shipping': {
            'id': 3,
            'creator_id': 1,
            'creator_type': 'admin',
            'title': 'Express',
            'cost': '12.50',
            'duration': '2 days',
            'status': true,
            'created_at': 'c',
            'updated_at': 'u',
          },
          'extra_discount': '1.25',
          'extra_discount_type': 'amount',
          'delivery_type': 'seller',
          'delivery_service_name': 'Aramex',
          'third_party_delivery_tracking_id': 'TRK',
          'deliveryman_charge': '7.5',
          'expected_delivery_date': '2026-01-05',
          'delivery_man': {'id': 9, 'f_name': 'Ali', 'is_online': 1},
          'offline_payments': {
            'id': 4,
            'payment_info': {'wallet': 'W1', 'ref': 'R1'},
            'created_at': 'c',
          },
          'is_guest': 1,
          'verification_code': '1234',
          'total_product_price': '100',
          'total_product_discount': '10',
          'total_tax_amount': '5',
          'order_details': [
            {
              'id': 1,
              'order_id': 12,
              'product_id': 2,
              'seller_id': 3,
              'qty': 2,
              'price': 50,
              'tax': 2,
              'discount': 1,
            }
          ],
          'bring_change_amount': '300.5',
          'bring_change_amount_currency': 'EGP',
          'refer_and_earn_discount': '1.5',
          'is_shipping_free': true,
          'shipping_responsibility': 'seller',
          'edited_status': 1,
          'edit_due_amount': '15.5',
          'edit_return_amount': '2.5',
          'init_order_amount': '120.5',
          'queue_state': {
            'position': 2,
            'priority': 1,
            'is_current': true,
            'sound_enabled': 1,
            'blocked_by': 'admin',
            'block_reason': 'hold',
          },
          'shipment_reference': 'SHP-1',
          'shipping_operational_status': 'ready',
          'shipping_responsible_party': 'seller',
          'shipping_fulfillment_mode': 'split',
          'shipping_price_snapshot': {'cost': 15.25},
          'shipping_assignment': {'status': 'assigned'},
        };

    test('parses a complete order payload', () {
      final order = Order.fromJson(fullJson());
      expect(order.id, 12);
      expect(order.detailsLocked, isTrue);
      expect(order.fulfillmentEligibility!['has_restrictions'], isTrue);
      expect(order.restrictedAccessToken, 'tok-1');
      expect(order.maskedOrderReference, 'ORD-12');
      expect(order.commerceFlowStatus, 'flow-1');
      expect(order.customerId, 44);
      expect(order.customerType, 'customer');
      expect(order.paymentStatus, 'paid');
      expect(order.orderStatus, 'processing');
      expect(order.paymentMethod, 'cash_on_delivery');
      expect(order.transactionRef, 'TX');
      expect(order.paymentBy, 'wallet');
      expect(order.paymentNote, 'note');
      expect(order.orderAmount, 120.50);
      expect(order.paidAmount, 20);
      expect(order.shippingCost, 15.25);
      expect(order.shippingAddressData!.id, 1);
      expect(order.shippingAddressData!.contactPersonName, 'Buyer');
      expect(order.shippingAddressData!.fullAddress,
          'Cairo، Nasr، Area، Street، مبنى 7، دور 2، وحدة 3، بالقرب من Mosque، Main street');
      expect(order.billingAddressData!.id, 2);
      expect(order.billingAddressData!.city, 'Giza');
      expect(order.createdAt, '2026-01-01');
      expect(order.updatedAt, '2026-01-02');
      expect(order.deliveryManId, 5);
      expect(order.discountAmount, 3.5);
      expect(order.discountType, 'flat');
      expect(order.customer!.id, 44);
      expect(order.customer!.name, 'Buyer');
      expect(order.customer!.fName, 'Buy');
      expect(order.customer!.lName, 'Er');
      expect(order.customer!.phone, '01000000000');
      expect(order.customer!.image, 'u.png');
      expect(order.customer!.email, 'a@b.com');
      expect(order.customer!.emailVerifiedAt, 'ev');
      expect(order.customer!.createdAt, 'c');
      expect(order.customer!.updatedAt, 'u');
      expect(order.customer!.streetAddress, 'Main');
      expect(order.customer!.country, 'Egypt');
      expect(order.customer!.city, 'Cairo');
      expect(order.customer!.zip, '12345');
      expect(order.customer!.houseNo, '7');
      expect(order.customer!.apartmentNo, '3');
      expect(order.customer!.cmFirebaseToken, 'tok');
      expect(order.customer!.deliveryMan!.id, 9);
      expect(order.customer!.imageFullPath!.path, 'u.png');
      expect(order.orderNote, 'note');
      expect(order.orderType, 'POS');
      expect(order.shipping!.id, 3);
      expect(order.shipping!.creatorType, 'admin');
      expect(order.shipping!.title, 'Express');
      expect(order.shipping!.cost, 12.5);
      expect(order.shipping!.duration, '2 days');
      expect(order.shipping!.status, 1);
      expect(order.shipping!.createdAt, 'c');
      expect(order.shipping!.updatedAt, 'u');
      expect(order.extraDiscount, 1.25);
      expect(order.extraDiscountType, 'amount');
      expect(order.deliveryType, 'seller');
      expect(order.thirdPartyServiceName, 'Aramex');
      expect(order.thirdPartyTrackingId, 'TRK');
      expect(order.deliverymanCharge, 7.5);
      expect(order.expectedDeliveryDate, '2026-01-05');
      expect(order.deliveryMan!.id, 9);
      expect(order.offlinePayments!.id, 4);
      expect(order.offlinePayments!.infoKey, ['wallet', 'ref']);
      expect(order.offlinePayments!.infoValue, ['W1', 'R1']);
      expect(order.offlinePayments!.createdAt, 'c');
      expect(order.isGuest, isTrue);
      expect(order.verificationCode, '1234');
      expect(order.totalProductPrice, 100);
      expect(order.totalProductDiscount, 10);
      expect(order.totalTaxAmount, 5);
      expect(order.orderDetails!.single.id, 1);
      expect(order.orderDetails!.single.qty, 2);
      expect(order.bringCashAmount, 300.5);
      expect(order.bringChangeAmountCurrency, 'EGP');
      expect(order.referAndEarnDiscount, 1.5);
      expect(order.isShippingFree, isTrue);
      expect(order.shippingResponsibility, 'seller');
      expect(order.editedStatus, 1);
      expect(order.editDueAmount, 15.5);
      expect(order.editReturnAmount, 2.5);
      expect(order.initOrderAmount, 120.5);
      expect(order.queuePosition, 2);
      expect(order.queuePriority, 1);
      expect(order.isCurrentQueueOrder, isTrue);
      expect(order.queueSoundEnabled, isTrue);
      expect(order.operationalBlockedBy, 'admin');
      expect(order.operationalBlockReason, 'hold');
      expect(order.shipmentReference, 'SHP-1');
      expect(order.shippingOperationalStatus, 'ready');
      expect(order.shippingResponsibleParty, 'seller');
      expect(order.shippingFulfillmentMode, 'split');
      expect(order.shippingPriceSnapshot!['cost'], 15.25);
      expect(order.shippingAssignment!['status'], 'assigned');
    });

    test('tolerates missing fields, non-map payloads and alternate keys', () {
      final order = Order.fromJson({
        'id': 'bad',
        'fulfillment_eligibility': 'not-a-map',
        'billing_address_data': 'not-a-map',
        'shipping_address_data': null,
        'order_amount': 'NaN',
        'paid_amount': 'Infinity',
        'shipping_cost': 'bad',
        'discount_amount': null,
        'extra_discount': null,
        'customer': null,
        'shipping': null,
        'delivery_man': null,
        'offline_payments': null,
        'delivery_type': '',
        'delivery_service_name': '',
        'third_party_delivery_tracking_id': '',
        'is_guest': '1',
        'order_details': 'not-a-list',
        'refer_and_earn_discount': 'bad',
        'edit_due_amount': null,
        'edit_return_amount': 'bad',
        'init_order_amount': null,
        'commerce_flow_status': 'flow-2',
        'seller_queue_position': '5',
        'seller_queue_priority': '2',
        'queue_state': {
          'is_current': 1,
          'sound_enabled': false,
        },
        'operational_blocked_by': 'ops',
        'operational_block_reason': 'blocked',
        'shipping_price_snapshot': 'not-a-map',
        'shipping_assignment': [1, 2],
      });
      expect(order.id, isNull);
      expect(order.detailsLocked, isFalse);
      expect(order.fulfillmentEligibility, isNull);
      expect(order.commerceFlowStatus, 'flow-2');
      expect(order.orderAmount, isNull);
      expect(order.paidAmount, isNull);
      expect(order.shippingCost, isNull);
      expect(order.shippingAddressData, isNull);
      expect(order.billingAddressData, isNull);
      expect(order.discountAmount, isNull);
      expect(order.extraDiscount, isNull);
      expect(order.customer, isNull);
      expect(order.shipping, isNull);
      expect(order.deliveryMan, isNull);
      expect(order.offlinePayments, isNull);
      expect(order.deliveryType, isNull);
      expect(order.thirdPartyServiceName, isNull);
      expect(order.thirdPartyTrackingId, isNull);
      expect(order.isGuest, isTrue);
      expect(order.orderDetails, isNull);
      expect(order.referAndEarnDiscount, isNull);
      expect(order.editDueAmount, isNull);
      expect(order.editReturnAmount, isNull);
      expect(order.initOrderAmount, isNull);
      expect(order.queuePosition, 5);
      expect(order.queuePriority, 2);
      expect(order.isCurrentQueueOrder, isTrue);
      expect(order.queueSoundEnabled, isFalse);
      expect(order.operationalBlockedBy, 'ops');
      expect(order.operationalBlockReason, 'blocked');
      expect(order.shippingPriceSnapshot, isNull);
      expect(order.shippingAssignment, isNull);
    });

    test('empty queue state and other guest flag variants', () {
      final emptyQueue = Order.fromJson({'is_guest': false});
      expect(emptyQueue.isGuest, isFalse);
      expect(emptyQueue.queuePosition, isNull);
      expect(emptyQueue.queuePriority, isNull);
      expect(emptyQueue.isCurrentQueueOrder, isFalse);
      expect(emptyQueue.queueSoundEnabled, isNull);
      expect(emptyQueue.operationalBlockedBy, isNull);
      expect(emptyQueue.operationalBlockReason, isNull);

      final guestNumber = Order.fromJson({'is_guest': 1});
      expect(guestNumber.isGuest, isTrue);
      final guestStringZero = Order.fromJson({'is_guest': '0'});
      expect(guestStringZero.isGuest, isFalse);
      final guestNull = Order.fromJson({'is_guest': null});
      expect(guestNull.isGuest, isFalse);
    });

    test('legacy seller queue keys are used when queue_state is absent', () {
      final order = Order.fromJson({
        'seller_queue_position': '8',
        'seller_queue_priority': '3',
        'operational_blocked_by': 'system',
        'operational_block_reason': 'maintenance',
      });
      expect(order.queuePosition, 8);
      expect(order.queuePriority, 3);
      expect(order.isCurrentQueueOrder, isFalse);
      expect(order.queueSoundEnabled, isNull);
      expect(order.operationalBlockedBy, 'system');
      expect(order.operationalBlockReason, 'maintenance');
    });
  });

  group('Customer', () {
    test('constructor and fromJson preserve fields', () {
      final deliveryMan = DeliveryMan(id: 1, fName: 'Ali', isOnline: 1);
      final constructed = Customer(
        id: 5,
        name: 'Name',
        fName: 'First',
        lName: 'Last',
        phone: '010',
        image: 'i.png',
        imageFullPath: ImageFullUrl(key: 'k', path: 'p', status: 200),
        email: 'e@x.com',
        emailVerifiedAt: 'v',
        createdAt: 'c',
        updatedAt: 'u',
        streetAddress: 'street',
        country: 'Egypt',
        city: 'Cairo',
        zip: '1',
        houseNo: '2',
        apartmentNo: '3',
        cmFirebaseToken: 'tok',
        deliveryMan: deliveryMan,
      );
      expect(constructed.id, 5);
      expect(constructed.name, 'Name');
      expect(constructed.fName, 'First');
      expect(constructed.lName, 'Last');
      expect(constructed.phone, '010');
      expect(constructed.image, 'i.png');
      expect(constructed.imageFullPath!.path, 'p');
      expect(constructed.email, 'e@x.com');
      expect(constructed.emailVerifiedAt, 'v');
      expect(constructed.createdAt, 'c');
      expect(constructed.updatedAt, 'u');
      expect(constructed.streetAddress, 'street');
      expect(constructed.country, 'Egypt');
      expect(constructed.city, 'Cairo');
      expect(constructed.zip, '1');
      expect(constructed.houseNo, '2');
      expect(constructed.apartmentNo, '3');
      expect(constructed.cmFirebaseToken, 'tok');
      expect(constructed.deliveryMan, same(deliveryMan));

      final fromJson = Customer.fromJson({
        'id': 6,
        'name': 'Buyer',
        'phone': '011',
      });
      expect(fromJson.id, 6);
      expect(fromJson.name, 'Buyer');
      expect(fromJson.fName, isNull);
      expect(fromJson.lName, isNull);
      expect(fromJson.phone, '011');
      expect(fromJson.deliveryMan, isNull);
      expect(fromJson.imageFullPath, isNull);
    });
  });

  group('BillingAddressData.fullAddress', () {
    test('joins address parts with Arabic separators and prefixes', () {
      final address = BillingAddressData(
        state: 'Cairo',
        city: 'Nasr City',
        district: 'District',
        area: 'Area',
        street: 'Street',
        buildingNumber: '7',
        floor: '2',
        unitNumber: '3',
        landmark: 'Mosque',
        address: 'Main address',
      );
      expect(
          address.fullAddress,
          'Cairo، Nasr City، District، Area، Street، مبنى 7، دور 2، وحدة 3، بالقرب من Mosque، Main address');
    });

    test('trims, skips empty, null and literal null strings and deduplicates',
        () {
      final address = BillingAddressData(
        state: '  Cairo  ',
        city: 'Cairo',
        district: '',
        area: 'null',
        street: null,
        buildingNumber: '  ',
        floor: '3',
        unitNumber: 'null',
        landmark: 'Market',
        address: 'Market',
      );
      expect(address.fullAddress, 'Cairo، دور 3، بالقرب من Market، Market');
      expect(BillingAddressData().fullAddress, isEmpty);

      final prefixed = BillingAddressData(
        buildingNumber: '5',
        landmark: 'Station',
      );
      expect(prefixed.fullAddress, 'مبنى 5، بالقرب من Station');
    });

    test('fromJson reads address rows including scalar string conversion', () {
      final parsed = BillingAddressData.fromJson({
        'id': 4,
        'contact_person_name': 'Buyer',
        'address_type': 'shipping',
        'address': 'Line',
        'city': 'Cairo',
        'zip': '1',
        'phone': '010',
        'email': 'a@b.com',
        'created_at': 'c',
        'updated_at': 'u',
        'country': 'Egypt',
        'latitude': '30',
        'longitude': '31',
        'state': 'State',
        'district': 'District',
        'area': 'Area',
        'street': 'Street',
        'building_number': 9,
        'floor': 2.0,
        'unit_number': null,
        'landmark': 'Near',
      });
      expect(parsed.id, 4);
      expect(parsed.contactPersonName, 'Buyer');
      expect(parsed.addressType, 'shipping');
      expect(parsed.address, 'Line');
      expect(parsed.city, 'Cairo');
      expect(parsed.zip, '1');
      expect(parsed.phone, '010');
      expect(parsed.email, 'a@b.com');
      expect(parsed.createdAt, 'c');
      expect(parsed.updatedAt, 'u');
      expect(parsed.country, 'Egypt');
      expect(parsed.latitude, '30');
      expect(parsed.longitude, '31');
      expect(parsed.state, 'State');
      expect(parsed.district, 'District');
      expect(parsed.area, 'Area');
      expect(parsed.street, 'Street');
      expect(parsed.buildingNumber, '9');
      expect(parsed.floor, '2.0');
      expect(parsed.unitNumber, isNull);
      expect(parsed.landmark, 'Near');
    });
  });

  group('Shipping', () {
    test('constructor only assigns non-null values', () {
      final shipping = Shipping(
        id: 1,
        creatorId: 2,
        creatorType: 'admin',
        title: 'Fast',
        cost: 5.5,
        duration: '1 day',
        status: 1,
        createdAt: 'c',
        updatedAt: 'u',
      );
      expect(shipping.id, 1);
      expect(shipping.creatorId, 2);
      expect(shipping.creatorType, 'admin');
      expect(shipping.title, 'Fast');
      expect(shipping.cost, 5.5);
      expect(shipping.duration, '1 day');
      expect(shipping.status, 1);
      expect(shipping.createdAt, 'c');
      expect(shipping.updatedAt, 'u');

      final empty = Shipping();
      expect(empty.id, isNull);
      expect(empty.creatorType, isNull);
      expect(empty.cost, isNull);
    });

    test('fromJson parses cost and truthy status', () {
      final shipping = Shipping.fromJson({
        'id': 3,
        'creator_id': 9,
        'creator_type': 'seller',
        'title': 'Standard',
        'cost': '12.50',
        'duration': '3 days',
        'status': true,
        'created_at': 'c',
        'updated_at': 'u',
      });
      expect(shipping.id, 3);
      expect(shipping.creatorId, isNull);
      expect(shipping.creatorType, 'seller');
      expect(shipping.title, 'Standard');
      expect(shipping.cost, 12.5);
      expect(shipping.duration, '3 days');
      expect(shipping.status, 1);
      expect(shipping.createdAt, 'c');
      expect(shipping.updatedAt, 'u');

      final disabled = Shipping.fromJson({'cost': 0, 'status': false});
      expect(disabled.cost, 0);
      expect(disabled.status, 0);
    });

    test('fromJson tolerates missing or malformed cost and status', () {
      final missing = Shipping.fromJson({'id': 7, 'title': 'Legacy'});
      expect(missing.id, 7);
      expect(missing.title, 'Legacy');
      expect(missing.cost, isNull);
      expect(missing.status, 0);

      final malformed = Shipping.fromJson({'cost': 'abc', 'status': 1});
      expect(malformed.cost, isNull);
      expect(malformed.status, 1);

      final stringStatus = Shipping.fromJson({'cost': 4.5, 'status': '1'});
      expect(stringStatus.cost, 4.5);
      expect(stringStatus.status, 1);
      expect(Shipping.fromJson({'cost': '3', 'status': 0}).status, 0);
    });
  });

  group('OfflinePayments and PaymentInfo', () {
    test('OfflinePayments.fromJson splits keys and values', () {
      final offline = OfflinePayments.fromJson({
        'id': 4,
        'payment_info': {'a': '1', 'b': '2'},
        'created_at': 'c',
      });
      expect(offline.id, 4);
      expect(offline.infoKey, ['a', 'b']);
      expect(offline.infoValue, ['1', '2']);
      expect(offline.createdAt, 'c');

      final empty = OfflinePayments.fromJson({
        'id': 5,
        'payment_info': {},
      });
      expect(empty.infoKey, isEmpty);
      expect(empty.infoValue, isEmpty);
    });

    test('OfflinePayments.fromJson tolerates missing or non-map payment_info',
        () {
      final missing = OfflinePayments.fromJson({'id': 9});
      expect(missing.id, 9);
      expect(missing.infoKey, isEmpty);
      expect(missing.infoValue, isEmpty);

      final badType =
          OfflinePayments.fromJson({'id': 10, 'payment_info': ['a']});
      expect(badType.infoKey, isEmpty);
      expect(badType.infoValue, isEmpty);
    });

    test('OfflinePaymentsEdit and PaymentInfo parse maps', () {
      final edit = OfflinePaymentsEdit.fromJson({'x': 1, 'y': 'two'});
      expect(edit.infoKey, ['x', 'y']);
      expect(edit.infoValue, [1, 'two']);

      final emptyEdit = OfflinePaymentsEdit.fromJson({});
      expect(emptyEdit.infoKey, isEmpty);
      expect(emptyEdit.infoValue, isEmpty);

      final info = PaymentInfo.fromJson({
        'method_id': 'm1',
        'method_name': 'Wallet',
        'transaction_id': 't1',
        'account_number': '100',
        'account_holder_name': 'Holder',
      });
      expect(info.methodId, 'm1');
      expect(info.methodName, 'Wallet');
      expect(info.transactionId, 't1');
      expect(info.accountNumber, '100');
      expect(info.accountHolderName, 'Holder');
    });
  });
}
