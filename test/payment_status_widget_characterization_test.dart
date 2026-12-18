import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_details_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/payment_status_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';

class _KeyLabels extends AppLocalization {
  _KeyLabels(super.locale);

  @override
  String? translate(String? key) => key;
}

class _KeyLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _KeyLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_KeyLabels(locale));
  @override
  bool shouldReload(_KeyLabelsDelegate oldDelegate) => false;
}

class _SplashFake extends Fake with ChangeNotifier implements SplashController {
  final ConfigModel _config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..currencySymbolPosition = 'right';

  @override
  ConfigModel? get configModel => _config;

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);

  @override
  CurrencyList get usdCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

Widget _wrap(Order? order, OrderDetailsModel? details) {
  final splash = _SplashFake();
  return ChangeNotifierProvider<SplashController>.value(
    value: splash,
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: SingleChildScrollView(
          child: PaymentStatusWidget(
            orderModel: order,
            orderDetailsModel: details,
          ),
        ),
      ),
    ),
  );
}

Order _order(Map<String, dynamic> json) => Order.fromJson(json);

OrderDetailsModel _details(Map<String, dynamic> json) =>
    OrderDetailsModel.fromJson(json);

void main() {
  testWidgets('paid order shows payment method, formatted amount and status',
      (tester) async {
    final order = _order({
      'id': 5,
      'payment_method': 'cash_on_delivery',
      'payment_status': 'paid',
      'init_order_amount': 1234.5,
    });

    await tester.pumpWidget(_wrap(order, null));

    expect(find.text('payment'), findsOneWidget);
    expect(find.text('payment_method : '), findsOneWidget);
    expect(find.text('cash_on_delivery'), findsOneWidget);
    expect(find.text('order_amount : '), findsOneWidget);
    expect(find.text('1,234.50EGP'), findsOneWidget);
    expect(find.text('paid'), findsOneWidget);
    expect(find.text('customer_payment_info'), findsNothing);
    expect(find.text('this_payment_has_not_been_verified_yet'), findsNothing);
    expect(find.text('another_payment_info : '), findsNothing);
  });

  testWidgets('unpaid offline order shows customer payment info and notice',
      (tester) async {
    final order = _order({
      'id': 6,
      'payment_method': 'offline_payment',
      'payment_status': 'unpaid',
      'init_order_amount': '100',
      'offline_payments': {
        'id': 1,
        'payment_info': {
          'bank_name': 'CIB',
          'account_number': '12345',
          'method_id': '7',
        },
      },
    });

    await tester.pumpWidget(_wrap(order, null));

    expect(find.text('offline_payment'), findsOneWidget);
    expect(find.text('100.00EGP'), findsOneWidget);
    expect(find.text('unpaid'), findsOneWidget);
    expect(find.text('customer_payment_info'), findsOneWidget);
    expect(find.text('Bank name  : '), findsOneWidget);
    expect(find.text('CIB'), findsOneWidget);
    expect(find.text('Account number  : '), findsOneWidget);
    expect(find.text('12345'), findsOneWidget);
    expect(find.text('Method id  : '), findsNothing);
    expect(find.text('method id  : '), findsNothing);
    expect(find.text('this_payment_has_not_been_verified_yet'), findsOneWidget);
  });

  testWidgets('paid offline order keeps customer info without the notice',
      (tester) async {
    final order = _order({
      'id': 7,
      'payment_method': 'offline_payment',
      'payment_status': 'paid',
      'init_order_amount': '50',
      'offline_payments': {
        'id': 2,
        'payment_info': {'bank_name': 'NBE'},
      },
    });

    await tester.pumpWidget(_wrap(order, null));

    expect(find.text('customer_payment_info'), findsOneWidget);
    expect(find.text('Bank name  : '), findsOneWidget);
    expect(find.text('NBE'), findsOneWidget);
    expect(find.text('paid'), findsOneWidget);
    expect(find.text('this_payment_has_not_been_verified_yet'), findsNothing);
  });

  testWidgets(
      'non offline order without offline payments hides customer info block',
      (tester) async {
    final order = _order({
      'id': 8,
      'payment_method': 'wallet',
      'payment_status': 'unpaid',
      'init_order_amount': '20',
    });

    await tester.pumpWidget(_wrap(order, null));

    expect(find.text('wallet'), findsOneWidget);
    expect(find.text('unpaid'), findsOneWidget);
    expect(find.text('customer_payment_info'), findsNothing);
    expect(find.text('this_payment_has_not_been_verified_yet'), findsNothing);
  });

  testWidgets('edit payment history renders due, return and account details',
      (tester) async {
    final order = _order({
      'id': 5,
      'payment_method': 'cash_on_delivery',
      'payment_status': 'unpaid',
      'init_order_amount': '30',
    });
    final details = _details({
      'id': 9,
      'order_id': 5,
      'product_id': 1,
      'seller_id': 2,
      'qty': 1,
      'price': 10,
      'tax': 0,
      'discount': 0,
      'edit_order_payment_histories': [
        {
          'id': 1,
          'order_due_amount': '25.5',
          'order_due_payment_method': 'offline_payment',
          'order_due_payment_status': 'unpaid',
          'order_due_payment_info': {
            'bank_name': 'NBE',
            'method_id': '3',
          },
          'order_return_amount': '5',
          'order_return_payment_method': 'wallet',
          'order_return_payment_status': 'returned',
          'order_return_payment_info': {
            'wallet_number': '010',
            'method_id': '4',
          },
        },
        {
          'id': 2,
          'order_due_amount': '10',
          'order_due_payment_method': 'cash',
          'order_due_payment_status': 'paid',
          'order_return_amount': '0',
          'order_return_payment_status': 'pending',
        },
      ],
    });

    await tester.pumpWidget(_wrap(order, details));

    expect(find.text('another_payment_info : '), findsOneWidget);
    expect(find.text('receiving_account_details'), findsOneWidget);
    expect(find.text('Bank name  : '), findsOneWidget);
    expect(find.text('NBE'), findsOneWidget);
    expect(find.text('Method id  : '), findsNothing);
    expect(find.text('sending_account_details'), findsOneWidget);
    expect(find.text('Wallet number  : '), findsOneWidget);
    expect(find.text('010'), findsOneWidget);
    expect(find.text('due '), findsOneWidget);
    expect(find.text('pay_by '), findsNWidgets(2));
    expect(find.text('paid '), findsNothing);
    expect(find.text('(offline_payment) : '), findsOneWidget);
    expect(find.text('(wallet) : '), findsOneWidget);
    expect(find.text('(cash) : '), findsOneWidget);
    expect(find.text('25.50EGP'), findsOneWidget);
    expect(find.text('5.00EGP'), findsOneWidget);
    expect(find.text('10.00EGP'), findsOneWidget);
    expect(find.text('unpaid'), findsNWidgets(2));
    expect(find.text('paid'), findsOneWidget);
    expect(find.text('returned'), findsOneWidget);
    expect(find.text('pending'), findsNothing);
    expect(find.text('this_payment_has_not_been_verified_yet'), findsOneWidget);
    expect(find.text('customer_payment_info'), findsNothing);
  });

  testWidgets('due and return rows hide absent optional values', (tester) async {
    final order = _order({
      'id': 5,
      'payment_method': 'cash_on_delivery',
      'payment_status': 'paid',
      'init_order_amount': '30',
    });
    final details = _details({
      'id': 9,
      'order_id': 5,
      'product_id': 1,
      'seller_id': 2,
      'qty': 1,
      'price': 10,
      'tax': 0,
      'discount': 0,
      'edit_order_payment_histories': [
        {
          'id': 1,
          'order_due_amount': '0',
          'order_due_payment_status': 'paid',
          'order_return_amount': '0',
          'order_return_payment_status': 'pending',
        },
      ],
    });

    await tester.pumpWidget(_wrap(order, details));

    expect(find.text('another_payment_info : '), findsOneWidget);
    expect(find.text('due '), findsNothing);
    expect(find.text('pay_by '), findsNothing);
    expect(find.text('receiving_account_details'), findsNothing);
    expect(find.text('sending_account_details'), findsNothing);
    expect(find.text('this_payment_has_not_been_verified_yet'), findsNothing);
    expect(find.text('customer_payment_info'), findsNothing);
  });
}
