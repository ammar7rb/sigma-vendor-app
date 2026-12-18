import 'dart:io';
import 'package:sixvalley_vendor_app/features/order_details/screens/seller_shipping_support_screen.dart';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_details_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_setup_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/repositories/order_details_repository.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart'
    hide CategoryIds;
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

class _RecordingDioClient extends DioClient {
  final List<String> gets = [];
  final List<String> posts = [];
  final List<dynamic> postData = [];
  final List<Options?> getOptions = [];
  final List<Response> getQueue = [];
  final List<Response> postQueue = [];

  _RecordingDioClient(SharedPreferences prefs)
      : super('https://fixture.invalid', Dio(),
            loggingInterceptor: LoggingInterceptor(),
            sharedPreferences: prefs);

  @override
  Future<Response> get(String uri,
      {Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onReceiveProgress}) async {
    gets.add(uri);
    getOptions.add(options);
    final next = getQueue.removeAt(0);
    return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: next.statusCode,
        data: next.data);
  }

  @override
  Future<Response> post(String uri,
      {dynamic data,
      Map<String, dynamic>? queryParameters,
      Options? options,
      CancelToken? cancelToken,
      ProgressCallback? onSendProgress,
      ProgressCallback? onReceiveProgress}) async {
    posts.add(uri);
    postData.add(data);
    final next = postQueue.removeAt(0);
    return Response(
        requestOptions: RequestOptions(path: uri),
        statusCode: next.statusCode,
        data: next.data);
  }
}

Map<String, dynamic> _productDetailsJson() => {
      'id': 77,
      'added_by': 'seller',
      'user_id': 4,
      'name': 'Gloves',
      'product_type': 'physical',
      'category_ids': [
        {'id': 3, 'position': 1}
      ],
      'brand_id': 2,
      'unit': 'box',
      'min_qty': 1,
      'images': ['a.png', 'b.png'],
      'thumbnail': 't.png',
      'colors_formatted': [
        {'name': 'Red', 'code': '#f00'}
      ],
      'choice_options': [
        {
          'name': 'choice_1',
          'title': 'size',
          'options': ['S', 'M']
        }
      ],
      'variation': [
        {'type': 'Red-S', 'price': 12.5, 'sku': 'SKU', 'qty': 5}
      ],
      'unit_price': 15,
      'purchase_price': 10,
      'tax': 2,
      'tax_model': null,
      'tax_type': 'percent',
      'discount': 1,
      'discount_type': 'flat',
      'current_stock': 9,
      'details': 'detail',
      'free_shipping': 1,
      'created_at': 'created',
      'updated_at': 'updated',
      'digital_product_type': 'ready_after_sell',
      'digital_file_ready': 'ready.zip',
      'thumbnail_full_url': {'key': 'k', 'path': 'thumb.png', 'status': 200},
      'digital_variation': [
        {'variant_key': 'v1', 'price': '20', 'file': 'v1.pdf'}
      ],
      'digital_file_ready_full_url': {
        'key': 'k2',
        'path': 'ready.zip',
        'status': 200
      },
      'clearance_sale': {
        'is_active': 1,
        'discount_amount': '2.5',
        'discount_type': 'flat'
      },
      'minimum_order_qty': 2,
    };

void main() {
  test('shipping support opens, polls and posts to the same order', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid'));
    addTearDown(() => dio.close(force: true));
    final calls = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      calls.add(request);
      handler.resolve(Response(requestOptions: request, statusCode: 200, data: {}));
    }));
    final support = ShippingSupportApi(dio, 42);
    await support.open();
    await support.load();
    await support.send(FormData.fromMap({'message': 'delivery'}));
    const path = '/api/v3/seller/orders/42/shipping-support';
    expect(calls.map((r) => r.method), ['POST', 'GET', 'POST']);
    expect(calls.map((r) => r.path), [path, path, '$path/messages']);
    expect((calls.last.data as FormData).fields.single.value, 'delivery');
  });

  test('order line reads decimal strings and tolerates missing values', () {
    final line = OrderDetailsModel.fromJson({'price': '30.45', 'discount': 'invalid', 'tax': 0});
    expect(line.price, 30.45);
    expect(line.discount, isNull);
    expect(line.tax, 0);
    expect(VerificationImages.fromJson({'order_id': 'bad'}).orderId, isNull);
  });

  test('OrderDetailsModel parses line amounts, variations, proofs and edits',
      () {
    final model = OrderDetailsModel.fromJson({
      'id': 5,
      'order_id': 9,
      'product_id': 3,
      'seller_id': 2,
      'digital_file_after_sell': 'sale.pdf',
      'product_details': _productDetailsJson(),
      'qty': 2,
      'price': 21.5,
      'tax': 1.05,
      'discount': 0.5,
      'tax_model': 'include',
      'delivery_status': 'delivered',
      'payment_status': 'paid',
      'created_at': 'c',
      'updated_at': 'u',
      'shipping_method_id': '4',
      'variant': 'Red-S',
      'modified_variation': [
        {'key': 'size', 'value': 'S'}
      ],
      'order_edit_history': [
        {
          'id': 1,
          'order_id': 9,
          'edit_by': 'seller',
          'order_amount': '100',
          'order_due_amount': '12.5',
          'order_return_amount': '1.5',
          'order_due_payment_info': {'method': 'wallet', 'ref': 'R1'},
          'order_due_payment_status': 'pending',
          'order_return_payment_status': 'none',
        }
      ],
      'discount_type': 'flat',
      'refund_request': 1,
      'verification_images': [
        {
          'id': 1,
          'order_id': 9,
          'image': 'proof.png',
          'image_full_url': {'key': 'k', 'path': 'proof.png', 'status': 200},
          'created_at': '2026-01-01',
        }
      ],
      'digital_file_after_sell_full_url': {
        'key': 'k3',
        'path': 'sale.pdf',
        'status': 200
      },
      'current_stock': 8,
      'current_price': '22.75',
      'latest_edit_history': {
        'id': 4,
        'order_id': 9,
        'order_amount': '120',
        'order_due_amount': 0,
        'order_return_amount': '0',
      },
      'edit_order_payment_histories': [
        {
          'id': 6,
          'order_id': 9,
          'order_amount': 50.5,
          'order_due_amount': 10,
          'order_due_payment_info': {'key': 'value'},
          'order_return_payment_info': {'rkey': 'rvalue'},
        }
      ],
    });

    expect(model.id, 5);
    expect(model.digitalFileAfterSell, 'sale.pdf');
    expect(model.productDetails!.name, 'Gloves');
    expect(model.productDetails!.taxModel, 'exclude');
    expect(model.productDetails!.thumbnailFullUrl!.path, 'thumb.png');
    expect(model.productDetails!.digitalFileReadyFullUrl!.path, 'ready.zip');
    expect(model.productDetails!.digitalVariation!.single.variantKey, 'v1');
    expect(model.productDetails!.digitalVariation!.single.price, 20);
    expect(model.productDetails!.clearanceSale!.discountAmount, 2.5);
    expect(model.productDetails!.minimumOrderQty, 2);
    expect(model.productDetails!.categoryIds!.single.id, '3');
    expect(model.productDetails!.images, ['a.png', 'b.png']);
    expect(model.productDetails!.colors!.single.code, '#f00');
    expect(model.productDetails!.variation!.single.price, 12.5);
    expect(model.qty, 2);
    expect(model.price, 21.5);
    expect(model.variation!.single.key, 'size');
    expect(model.orderEditHistory!.single.orderAmount, 100);
    expect(model.orderEditHistory!.single.orderDuePaymentInfo!.infoKey,
        ['method', 'ref']);
    expect(model.orderEditHistory!.single.orderDuePaymentInfo!.infoValue,
        ['wallet', 'R1']);
    expect(model.verificationImages!.single.orderId, 9);
    expect(model.verificationImages!.single.imageFullUrl!.path, 'proof.png');
    expect(model.digitalFileAfterSellFullUrl!.path, 'sale.pdf');
    expect(model.currentProductStock, 8);
    expect(model.currentProductPrice, 22.75);
    expect(model.latestEditHistory!.orderAmount, 120);
    expect(model.latestEditHistory!.orderDueAmount, 0);
    expect(model.latestEditHistory!.orderReturnAmount, 0);
    expect(model.editOrderPaymentHistory!.single.orderAmount, 50.5);
    expect(model.editOrderPaymentHistory!.single.orderDuePaymentInfo!.infoKey,
        ['key']);
    expect(
        model.editOrderPaymentHistory!.single.orderReturnPaymentInfo!.infoValue,
        ['rvalue']);
  });

  test('OrderDetailsModel tolerates omitted optional fields and defaults',
      () {
    final model = OrderDetailsModel.fromJson({
      'id': 6,
      'order_id': 10,
      'product_id': 4,
      'seller_id': 3,
      'qty': 1,
      'price': 10,
      'tax': 0,
      'discount': 0,
      'product_details': 'plain string is ignored',
    });
    expect(model.productDetails, isNull);
    expect(model.variation, isNull);
    expect(model.orderEditHistory, isNull);
    expect(model.verificationImages, isNull);
    expect(model.digitalFileAfterSellFullUrl, isNull);
    expect(model.latestEditHistory, isNull);
    expect(model.editOrderPaymentHistory, isNull);
    expect(model.currentProductPrice, 0);
    expect(model.currentProductStock, isNull);
    expect(model.productAllStatus, isNull);
  });

  test('ProductDetails constructor and JSON round-trip preserve entity fields',
      () {
    final minimal = ProductDetails();
    expect(minimal.id, isNull);
    expect(minimal.digitalProductType, isNull);
    expect(minimal.digitalFileReady, isNull);
    expect(minimal.digitalVariation, isNull);

    final detail = ProductDetails(
      id: 1,
      addedBy: 'seller',
      userId: 2,
      name: 'Mask',
      productType: 'physical',
      categoryIds: [CategoryIds(id: '5', position: 2)],
      brandId: 3,
      unit: 'pcs',
      minQty: 4,
      images: ['i.png'],
      thumbnail: 't.png',
      thumbnailFullUrl: ImageFullUrl(path: 't.png', status: 200),
      colors: [Colores(name: 'Blue', code: '#00f')],
      choiceOptions: [
        ChoiceOptions(name: 'choice_1', title: 'size', options: ['L'])
      ],
      variation: [Variation(type: 'Blue-L', price: 9.5, sku: 'S1', qty: 2)],
      unitPrice: 11.5,
      purchasePrice: 8,
      tax: 1.5,
      taxModel: 'include',
      taxType: 'percent',
      discount: 2,
      discountType: 'flat',
      currentStock: 7,
      details: 'details',
      createdAt: 'c',
      updatedAt: 'u',
      digitalProductType: 'ready_after_sell',
      digitalFileReady: 'file.zip',
      digitalVariation: [DigitalVariation(variantKey: 'k', price: 3)],
      clearanceSale: ClearanceSale(
          isActive: 1, discountType: 'flat', discountAmount: 1.25),
      minimumOrderQty: 2,
    );
    expect(detail.digitalProductType, 'ready_after_sell');
    expect(detail.digitalFileReady, 'file.zip');
    expect(detail.digitalVariation!.single.variantKey, 'k');
    expect(detail.clearanceSale!.isActive, 1);
    expect(detail.minimumOrderQty, 2);

    final json = detail.toJson();
    expect(json['id'], 1);
    expect(json['added_by'], 'seller');
    expect(json['user_id'], 2);
    expect(json['name'], 'Mask');
    expect(json['product_type'], 'physical');
    expect(json['category_ids'], [
      {'id': '5', 'position': 2}
    ]);
    expect(json['colors_formatted'], [
      {'name': 'Blue', 'code': '#00f'}
    ]);
    expect(json['choice_options'], [
      {
        'name': 'choice_1',
        'title': 'size',
        'options': ['L']
      }
    ]);
    expect(json['variation'], [
      {'type': 'Blue-L', 'price': 9.5, 'sku': 'S1', 'qty': 2}
    ]);
    expect(json['unit_price'], 11.5);
    expect(json['purchase_price'], 8.0);
    expect(json['tax_model'], 'include');
    expect(json['digital_product_type'], 'ready_after_sell');
    expect(json['digital_file_ready'], 'file.zip');
    expect(json['clearance_sale'], isA<Map>());
    expect(json['minimum_order_qty'], 2);

    final parsed = ProductDetails.fromJson(_productDetailsJson());
    expect(parsed.name, 'Gloves');
    expect(parsed.taxModel, 'exclude');
    expect(parsed.digitalProductType, 'ready_after_sell');
    expect(parsed.digitalFileReady, 'ready.zip');
    expect(parsed.digitalVariation!.single.price, 20);
    expect(parsed.thumbnailFullUrl!.path, 'thumb.png');
    expect(parsed.minimumOrderQty, 2);

    final product = parsed.toProduct();
    expect(product.id, 77);
    expect(product.name, 'Gloves');
    expect(product.addedBy, 'seller');
    expect(product.userId, 4);
    expect(product.productType, 'physical');
    expect(product.brandId, 2);
    expect(product.unit, 'box');
    expect(product.minQty, 1);
    expect(product.images, ['a.png', 'b.png']);
    expect(product.thumbnail, 't.png');
    expect(product.thumbnailFullUrl!.path, 'thumb.png');
    expect(product.colors!.single.name, 'Red');
    expect(product.colors!.single.code, '#f00');
    expect(product.choiceOptions!.single.title, 'size');
    expect(product.variation!.single.type, 'Red-S');
    expect(product.unitPrice, 15);
    expect(product.purchasePrice, 10);
    expect(product.tax, isNull);
    expect(product.taxModel, 'exclude');
    expect(product.discount, 1);
    expect(product.currentStock, 9);
    expect(product.details, 'detail');
    expect(product.digitalProductType, 'ready_after_sell');
    expect(product.digitalFileReady, 'ready.zip');
    expect(product.clearanceSale!.discountAmount, 2.5);
    expect(product.digitalFileReadyFullUrl!.path, 'ready.zip');
    expect(product.minimumOrderQty, 2);
    expect(product.digitalVariation!.single.variantKey, 'v1');
  });

  test('OrderEditHistory and EditOrderPaymentHistoryModel parse and serialize',
      () {
    final edit = OrderEditHistory.fromJson({
      'id': 1,
      'u_id': 2,
      'order_id': 3,
      'edit_by': 'seller',
      'edited_user_id': 4,
      'edited_user_name': 'Admin',
      'order_amount': '150.5',
      'order_due_amount': 20,
      'order_due_payment_info': {'a': 'b'},
      'order_due_payment_status': 'pending',
      'order_due_payment_method': 'wallet',
      'order_due_transaction_ref': 'T1',
      'order_due_payment_note': 'note',
      'order_return_amount': '5',
      'order_return_payment_status': 'done',
      'order_return_payment_method': 'cash',
      'order_return_transaction_ref': 'T2',
      'order_return_payment_note': 'note2',
      'created_at': 'c',
      'updated_at': 'u',
    });
    expect(edit.id, 1);
    expect(edit.uId, 2);
    expect(edit.orderId, 3);
    expect(edit.orderAmount, 150.5);
    expect(edit.orderDueAmount, 20);
    expect(edit.orderReturnAmount, 5);
    expect(edit.orderDuePaymentInfo!.infoKey, ['a']);
    expect(edit.orderDueTransactionRef, 'T1');
    expect(edit.orderReturnPaymentMethod, 'cash');
    final editJson = edit.toJson();
    expect(editJson['id'], 1);
    expect(editJson['order_amount'], 150.5);
    expect(editJson['order_return_payment_method'], 'cash');
    expect(editJson['created_at'], 'c');

    final emptyEdit = OrderEditHistory.fromJson({'id': 2});
    expect(emptyEdit.orderAmount, 0);
    expect(emptyEdit.orderDueAmount, 0);
    expect(emptyEdit.orderReturnAmount, 0);
    expect(emptyEdit.orderDuePaymentInfo, isNull);

    final history = EditOrderPaymentHistoryModel.fromJson({
      'id': 7,
      'u_id': 8,
      'order_id': 9,
      'edit_by': 'admin',
      'edited_user_id': 10,
      'edited_user_name': 'Root',
      'order_amount': 50,
      'order_due_amount': 12.5,
      'order_due_payment_status': 'pending',
      'order_due_payment_info': {'k': 'v'},
      'order_due_payment_method': 'cash',
      'order_due_transaction_ref': 'D1',
      'order_due_payment_note': 'dn',
      'order_return_amount': 3,
      'order_return_payment_status': 'done',
      'order_return_payment_method': 'wallet',
      'order_return_payment_info': {'rk': 'rv'},
      'order_return_transaction_ref': 'R1',
      'order_return_payment_note': 'rn',
      'created_at': 'c',
      'updated_at': 'u',
    });
    expect(history.id, 7);
    expect(history.orderAmount, 50);
    expect(history.orderDueAmount, 12.5);
    expect(history.orderDuePaymentInfo!.infoKey, ['k']);
    expect(history.orderReturnAmount, 3);
    expect(history.orderReturnPaymentInfo!.infoValue, ['rv']);
    expect(history.createdAt, 'c');
    final historyJson = history.toJson();
    expect(historyJson['id'], 7);
    expect(historyJson['order_amount'], 50);
    expect(historyJson['order_return_payment_method'], 'wallet');
    expect(historyJson['updated_at'], 'u');
  });

  test('OrderDetailsRepository builds status lists without a network call',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final client = _RecordingDioClient(preferences);
    addTearDown(() => client.dio!.close(force: true));
    final repository = OrderDetailsRepository(dioClient: client);

    final inhouse = await repository.getOrderStatusList('inhouse_shipping');
    final other = await repository.getOrderStatusList('seller');
    expect(inhouse.response?.data, ['pending', 'confirmed', 'processing']);
    expect(other.response?.data, [
      'pending',
      'confirmed',
      'processing',
      'out_for_delivery',
      'delivered',
      'returned',
      'failed',
      'canceled',
    ]);
    expect(client.gets, isEmpty);
  });

  test('OrderDetailsRepository reads eligibility first and skips locked orders',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final client = _RecordingDioClient(preferences);
    addTearDown(() => client.dio!.close(force: true));
    final repository = OrderDetailsRepository(dioClient: client);

    client.getQueue.addAll([
      Response(
          requestOptions: RequestOptions(path: 'eligibility'),
          statusCode: 200,
          data: {
            'fulfillment_request': {
              'fulfillment_eligibility': {'has_restrictions': false}
            }
          }),
      Response(
          requestOptions: RequestOptions(path: 'details'),
          statusCode: 200,
          data: {'order_details': []}),
    ]);
    final normal = await repository.getOrderDetails('42');
    expect(client.gets, [
      '/api/v3/seller/fulfillment-requests/order/42',
      '${AppConstants.orderDetails}42',
    ]);
    expect(normal.response?.data, {'order_details': []});

    client.gets.clear();
    client.getQueue.add(Response(
        requestOptions: RequestOptions(path: 'eligibility'),
        statusCode: 200,
        data: {
          'fulfillment_request': {
            'fulfillment_eligibility': {'portion_actions_enabled': true}
          }
        }));
    final restricted = await repository.getOrderDetails('43');
    expect(client.gets, ['/api/v3/seller/fulfillment-requests/order/43']);
    expect(restricted.response?.data['fulfillment_request'],
        isNotNull);
  });

  test('OrderDetailsRepository sends shipping, proof, setup and invoice requests',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final client = _RecordingDioClient(preferences);
    addTearDown(() => client.dio!.close(force: true));
    final repository = OrderDetailsRepository(dioClient: client);

    client.postQueue.add(Response(
        requestOptions: RequestOptions(path: ''),
        statusCode: 200,
        data: {'ok': true}));
    await repository.respondToShipping('42', 'accept', 'ready');
    expect(client.posts.last, '${AppConstants.orderDetails}42/shipping-response');
    expect(client.postData.last, {'decision': 'accept', 'reason': 'ready'});

    client.getQueue.add(Response(
        requestOptions: RequestOptions(path: ''),
        statusCode: 200,
        data: {'proofs': []}));
    await repository.getShippingProofs('42');
    expect(client.gets.last, '${AppConstants.orderDetails}42/shipping-proofs');

    client.getQueue.add(Response(
        requestOptions: RequestOptions(path: ''),
        statusCode: 200,
        data: [1, 2]));
    await repository.getShippingProofFile('42', 5);
    expect(client.gets.last,
        '${AppConstants.orderDetails}42/shipping-proofs/5/download');
    expect(client.getOptions.last?.responseType, ResponseType.bytes);

    client.postQueue.add(Response(
        requestOptions: RequestOptions(path: ''),
        statusCode: 200,
        data: {'ok': true}));
    final temp = await Directory.systemTemp.createTemp('shipping-proof-');
    addTearDown(() => temp.delete(recursive: true));
    final file = await File('${temp.path}/proof.jpg').writeAsBytes([1, 2, 3]);
    final result = await repository.submitShippingProof('42', 'delivered', file.path, 'received');
    expect(result.response?.statusCode, 200);
    expect(client.posts.last, '/api/v3/seller/orders/42/shipping-proofs');
    final form = client.postData.last as FormData;
    expect(Map.fromEntries(form.fields), {'shipping_status': 'delivered', 'note': 'received'});
    expect(form.files.single.key, 'proof');
    expect(form.files.single.value.filename, 'proof.jpg');
    client.postQueue.add(Response(requestOptions: RequestOptions(path: ''), statusCode: 200, data: {'ok': true}));
    final setup = OrderSetupModel(
        orderId: 42,
        orderStatus: 'processing',
        deliveryType: 'home');
    await repository.setUpOrder(setup);
    expect(client.posts.last, AppConstants.setUpOrder);
    expect(client.postData.last, setup.toJson());

    client.getQueue.add(Response(
        requestOptions: RequestOptions(path: ''),
        statusCode: 200,
        data: [1, 2, 3]));
    await repository.getOrderInvoice('42');
    expect(client.gets.last, '/api/v3/seller/invoices/42/document');
    expect(client.getOptions.last?.responseType, ResponseType.bytes);
  });

  test('uploadAfterSellDigitalProduct posts multipart fields, file and token',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final client = _RecordingDioClient(preferences);
    addTearDown(() => client.dio!.close(force: true));
    final repository = OrderDetailsRepository(dioClient: client);
    final dir = Directory.systemTemp.createTempSync('order_upload_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}${Platform.pathSeparator}sale.pdf')
      ..writeAsStringSync('sale-file-bytes');

    late http.Request captured;
    final result = await http.runWithClient(
      () => repository.uploadAfterSellDigitalProduct(file, 'TOKEN-9', '42'),
      () => MockClient((request) async {
        captured = request;
        return http.Response('{"uploaded":true}', 201);
      }),
    );

    expect(captured.method, 'POST');
    expect(
        captured.url.toString(),
        '${AppConstants.baseUrl}${AppConstants.digitalProductUploadAfterSell}');
    expect(captured.headers['Authorization'], 'Bearer TOKEN-9');
    expect(captured.body, contains('name="order_id"\r\n\r\n42'));
    expect(captured.body, contains('name="_method"\r\n\r\nput'));
    expect(captured.body,
        contains('name="digital_file_after_sell"; filename="sale.pdf"'));
    expect(captured.body, contains('sale-file-bytes'));
    expect(result.response?.statusCode, 201);
    expect(result.response?.data, '{"uploaded":true}');
  });

  test('OrderEditHistory parses a returned-payment map from the server', () {
    final edit = OrderEditHistory.fromJson({
      'id': 11,
      'order_return_payment_info': {'receipt': 'R-1', 'amount': '20'},
    });
    expect(edit.orderReturnPaymentInfo, isNotNull);
    expect(edit.orderReturnPaymentInfo!.infoKey, ['receipt', 'amount']);
    expect(edit.orderReturnPaymentInfo!.infoValue, ['R-1', '20']);
  });

  test('EditOrderPaymentHistoryModel parses string amounts safely', () {
    final history = EditOrderPaymentHistoryModel.fromJson({
      'id': 12,
      'order_amount': '50.25',
      'order_due_amount': '12',
      'order_return_amount': '3.5',
    });
    expect(history.orderAmount, 50.25);
    expect(history.orderDueAmount, 12);
    expect(history.orderReturnAmount, 3.5);
  });

  test('uploadAfterSellDigitalProduct still sends fields when no file is chosen',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final client = _RecordingDioClient(preferences);
    addTearDown(() => client.dio!.close(force: true));
    final repository = OrderDetailsRepository(dioClient: client);

    late http.Request captured;
    final result = await http.runWithClient(
      () => repository.uploadAfterSellDigitalProduct(null, 'TOKEN-10', '77'),
      () => MockClient((request) async {
        captured = request;
        return http.Response('{"error":"missing"}', 422);
      }),
    );

    expect(captured.headers['Authorization'], 'Bearer TOKEN-10');
    expect(captured.body, contains('name="order_id"\r\n\r\n77'));
    expect(captured.body, contains('name="_method"\r\n\r\nput'));
    expect(captured.body, isNot(contains('digital_file_after_sell')));
    expect(result.response?.statusCode, 422);
    expect(result.response?.data, '{"error":"missing"}');
  });
}
