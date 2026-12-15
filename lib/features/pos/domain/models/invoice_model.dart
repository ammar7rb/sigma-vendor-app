// import 'package:sixvalley_vendor_app/features/addProduct/domain/models/edt_product_model.dart';

import '../../../product/domain/models/product_model.dart';

class InvoiceModel {
  double? orderAmount;
  double? paidAmount;
  String? createdAt;
  double? discountAmount;
  double? extraDiscount;
  String? extraDiscountType;
  String? paymentMethod;
  List<Details>? details;
  double? totalTaxAmount;

  InvoiceModel(
    {
      this.orderAmount,
      this.paidAmount,
      this.createdAt,
      this.extraDiscount,
      this.extraDiscountType,
      this.paymentMethod,
      this.details,
      this.totalTaxAmount
    }
  );

  InvoiceModel.fromJson(Map<String, dynamic> json) {
    orderAmount = _money(json['order_amount']);
    paidAmount = _money(json['paid_amount']);
    createdAt = json['created_at']?.toString();
    paymentMethod = json['payment_method']?.toString();
    discountAmount = _money(json['discount_amount']);
    extraDiscount = _money(json['extra_discount']);
    extraDiscountType = json['extra_discount_type']?.toString();
    totalTaxAmount = _money(json['total_tax_amount']);
    final lines = json['details'];
    if (lines is List && lines.every((row) => row is Map<String, dynamic>)) {
      details = lines.cast<Map<String, dynamic>>().map(Details.fromJson).toList();
    }
  }

  double? get change => paidAmount != null && orderAmount != null
      ? paidAmount! - orderAmount!
      : null;

  bool get hasAmounts => orderAmount != null && details?.isNotEmpty == true &&
      details!.every((line) => line.price != null && (line.qty ?? 0) > 0 &&
          line.discount != null);

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['order_amount'] = orderAmount;
    data['paid_amount'] = paidAmount;
    data['created_at'] = createdAt;
    data['discount_amount'] = discountAmount;
    data['extra_discount'] = extraDiscount;
    data['extra_discount_type'] = extraDiscountType;
    data['payment_method'] = paymentMethod;
    data['total_tax_amount'] = totalTaxAmount;
    if (details != null) {
      data['details'] = details!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Details {
  int? id;
  ProductDetails? productDetails;
  int? qty;
  double? price;
  double? tax;
  double? discount;
  String? discountType;
  String? variant;
  String? taxModel;


  Details(
      {this.id,
        this.productDetails,
        this.qty,
        this.price,
        this.tax,
        this.discount,
        this.discountType,
        this.variant,
        this.taxModel
        });

  Details.fromJson(Map<String, dynamic> json) {
    id = int.tryParse(json['id'].toString());
    final product = json['product_details'];
    if (product is Map<String, dynamic>) {
      productDetails = ProductDetails.fromJson(product);
    }
    qty = int.tryParse(json['qty'].toString());
    price = _money(json['price']);
    tax = _money(json['tax']);
    discount = _money(json['discount']);
    discountType = json['discount_type']?.toString();
    variant = json['variant']?.toString();
    taxModel = json['tax_model']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    if (productDetails != null) {
      data['product_details'] = productDetails!.toJson();
    }
    data['qty'] = qty;
    data['price'] = price;
    data['tax'] = tax;
    data['discount'] = discount;
    data['discount_type'] = discountType;
    data['variant'] = variant;
    data['tax_model'] = taxModel;
    return data;
  }
}

class ProductDetails {

  String? name;
  String? taxModel;
  double? discount;
  double? unitPrice;
  String? discountType;
  String? productType;
  List<Variation>? variation;
  List<DigitalVariation>? digitalVariation;
  ClearanceSale? clearanceSale;
  double? tax;

  ProductDetails(
    {
      this.name,
      this.taxModel,
      this.discount,
      this.discountType,
      this.variation,
      this.digitalVariation,
      this.productType,
      this.unitPrice,
      this.clearanceSale,
      this.tax
    });

  ProductDetails.fromJson(Map<String, dynamic> json) {
    name = json['name']?.toString();
    taxModel = json['tax_model']?.toString();
    discount = _money(json['discount']);
    discountType = json['discount_type']?.toString();
    productType = json['product_type']?.toString();
    unitPrice = _money(json['unit_price']);
    final variants = json['variation'];
    if (variants is List) {
      variation = variants.whereType<Map<String, dynamic>>().map(Variation.fromJson).toList();
    }
    final digital = json['digital_variation'];
    if (digital is List) {
      digitalVariation = digital.whereType<Map<String, dynamic>>().map(DigitalVariation.fromJson).toList();
    }
    final sale = json['clearance_sale'];
    if (sale is Map<String, dynamic>) clearanceSale = ClearanceSale.fromJson(sale);
    tax = _money(json['tax']);
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'discount': discount,
    'tax_model': taxModel,
    'discount_type': discountType,
    'unit_price': unitPrice,
    'tax': tax,
    'product_type': productType,
    if (variation != null) 'variation': variation!.map((v) => v.toJson()).toList(),
    if (digitalVariation != null)
      'digital_variation': digitalVariation!.map((v) => v.toJson()).toList(),
    if (clearanceSale != null) 'clearance_sale': clearanceSale!.toJson(),
  };
}

double? _money(Object? input) {
  final value = double.tryParse(input.toString());
  return value != null && value.isFinite ? value : null;
}
