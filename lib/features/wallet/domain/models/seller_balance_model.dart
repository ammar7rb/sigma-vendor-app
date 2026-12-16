import 'package:sixvalley_vendor_app/features/seller_package/domain/models/seller_package_overview_model.dart';

class SellerBalanceModel {
  final Map<String, dynamic> vendorDebt;
  final Map<String, double> summary;
  final List<SellerFinancialRecord> records;
  final List<SellerBalanceDepositRecord> deposits;
  final Map<String, List<SellerFinancialRecord>> financialTabs;
  final Map<String, dynamic> settlements;
  final bool digitalPaymentAvailable;
  final bool offlinePaymentAvailable;
  final List<SellerPaymentGateway> paymentGateways;
  final List<SellerOfflinePaymentMethod> offlinePaymentMethods;
  final Map<String, dynamic> fundingSettings;

  const SellerBalanceModel({
    this.vendorDebt = const {},
    required this.summary,
    required this.records,
    required this.financialTabs,
    required this.deposits,
    required this.settlements,
    required this.digitalPaymentAvailable,
    required this.offlinePaymentAvailable,
    required this.paymentGateways,
    required this.offlinePaymentMethods,
    required this.fundingSettings,
  });

  factory SellerBalanceModel.fromJson(Map<String, dynamic> json) {
    final deposits = json['deposits'];
    final tabs = _object(json['financial_tabs']);
    return SellerBalanceModel(
      vendorDebt: _object(json['vendor_debt']),
      summary: _summary(json),
      records: _list(json['financial_records'], SellerFinancialRecord.fromJson),
      financialTabs: {
        for (final key in ['balance', 'shipping'])
          if (tabs.containsKey(key))
            key: _list(tabs[key], SellerFinancialRecord.fromJson),
      },
      deposits: _list(deposits is Map ? deposits['data'] : deposits,
          SellerBalanceDepositRecord.fromJson),
      settlements: _object(json['settlements']),
      digitalPaymentAvailable: _bool(json['digital_payment_available']),
      offlinePaymentAvailable: _bool(json['offline_payment_available']),
      paymentGateways: _list(json['payment_gateways'], SellerPaymentGateway.fromJson),
      offlinePaymentMethods: _list(json['offline_payment_methods'],
          SellerOfflinePaymentMethod.fromJson),
      fundingSettings: _object(json['funding_settings']),
    );
  }

  static Map<String, dynamic> _object(dynamic value) {
    if (value == null) return {};
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Expected wallet object');
  }

  static List<T> _list<T>(dynamic value, T Function(Map<String, dynamic>) parse) {
    if (value == null) return [];
    if (value is! List) throw const FormatException('Expected wallet list');
    return value.whereType<Map>().map((item) => parse(_object(item))).toList();
  }

  static Map<String, double> _summary(Map<String, dynamic> json) {
    final values = {
      ..._object(json['summary']),
      ..._object(json['financial_summary']),
    };
    final amounts = <String, double>{};
    for (final key in const [
      'available', 'operating', 'pending', 'pending_from_platform',
      'pending_withdraw', 'withdrawn', 'sales_total', 'shipping_due_total',
    ]) {
      if (!values.containsKey(key)) continue;
      final amount = double.tryParse(values[key].toString());
      if (amount == null || !amount.isFinite) {
        throw FormatException('Invalid wallet amount for $key');
      }
      amounts[key] = amount;
    }
    return amounts;
  }

  static bool _bool(dynamic value) =>
      value == true || value == 1 || value?.toString() == '1';
}

class SellerFinancialRecord {
  final String bucket;
  final String direction;
  final double amount;
  final String eventType;
  final String createdAt;
  final String category;
  final String referenceCode;
  final String shipmentReference;
  final String dueAt;
  final bool shippingResponsible;

  const SellerFinancialRecord(
      {required this.bucket,
      required this.direction,
      required this.amount,
      required this.eventType,
      required this.createdAt,
      required this.category,
      required this.referenceCode,
      required this.shipmentReference,
      required this.dueAt,
      required this.shippingResponsible});

  factory SellerFinancialRecord.fromJson(Map<String, dynamic> json) =>
      SellerFinancialRecord(
        bucket: json['bucket']?.toString() ?? '',
        direction: json['direction']?.toString() ?? '',
        amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0,
        eventType: json['event_type']?.toString() ?? '',
        createdAt: json['created_at']?.toString() ?? '',
        category: json['category']?.toString() ??
            json['reporting_category']?.toString() ??
            'balance',
        referenceCode: json['reference_code']?.toString() ?? '',
        shipmentReference: json['shipment_reference']?.toString() ?? '',
        dueAt: json['due_at']?.toString() ?? '',
        shippingResponsible: json['shipping_responsible'] == true ||
            json['shipping_responsible']?.toString() == '1',
      );
}

class SellerBalanceDepositRecord {
  final double amount;
  final String status;
  final String source;
  final String createdAt;

  const SellerBalanceDepositRecord(
      {required this.amount,
      required this.status,
      required this.source,
      required this.createdAt});

  factory SellerBalanceDepositRecord.fromJson(Map<String, dynamic> json) =>
      SellerBalanceDepositRecord(
        amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0,
        status: json['status']?.toString() ?? '',
        source: json['source']?.toString() ?? '',
        createdAt: json['created_at']?.toString() ?? '',
      );
}
