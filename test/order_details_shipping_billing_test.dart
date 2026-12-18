import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/controllers/order_details_controller.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/shipping_and_biilling_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';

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

class _SplashServiceFake implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashFake extends SplashController {
  _SplashFake({this.mapApiStatus})
      : super(serviceInterface: _SplashServiceFake());

  final int? mapApiStatus;

  @override
  ConfigModel get configModel => ConfigModel(
        mapApiStatus: mapApiStatus,
        currencyModel: 'single_currency',
        decimalPointSettings: 2,
      )..currencySymbolPosition = 'right';

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);
}

class _OrderDetailsServiceFake implements OrderDetailsServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrap(
  Widget child, {
  required SplashController splash,
  required ThemeController theme,
  required OrderDetailsController details,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<OrderDetailsController>.value(value: details),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: SingleChildScrollView(child: child),
      ),
    ),
  );
}

Map<String, dynamic> _address({
  int? id,
  required String name,
  required String phone,
  required String addressType,
  required String country,
  required String city,
  required String zip,
  required String address,
}) =>
    {
      'id': id,
      'contact_person_name': name,
      'phone': phone,
      'address_type': addressType,
      'country': country,
      'city': city,
      'zip': zip,
      'address': address,
      'email': 'mail@test',
    };

Order _order({
  String orderStatus = 'processing',
  String orderType = 'delivery',
  Map<String, dynamic>? shipping,
  Map<String, dynamic>? billing,
}) =>
    Order.fromJson({
      'id': 21,
      'order_status': orderStatus,
      'order_type': orderType,
      'shipping_address_data': shipping,
      'billing_address_data': billing,
    });

Finder _assetImage(String asset) => find.byWidgetPredicate((widget) {
      if (widget is! Image) return false;
      final provider = widget.image;
      return provider is AssetImage && provider.assetName == asset;
    });

void main() {
  late _SplashFake splash;
  late ThemeController theme;
  late OrderDetailsController details;

  setUp(() {
    splash = _SplashFake(mapApiStatus: 1);
    theme = ThemeController(sharedPreferences: null);
    details = OrderDetailsController(
        orderDetailsServiceInterface: _OrderDetailsServiceFake());
  });

  tearDown(() {
    splash.dispose();
    theme.dispose();
    details.dispose();
  });

  Map<String, dynamic> shippingJson({int? id = 1}) => _address(
        id: id,
        name: 'اسم المستلم',
        phone: '01000000001',
        addressType: 'home',
        country: 'مصر',
        city: 'مدينة الشحن',
        zip: '11111',
        address: 'شارع الشحن',
      );

  Map<String, dynamic> billingJson({int? id = 2}) => _address(
        id: id,
        name: 'اسم الفاتورة',
        phone: '01000000002',
        addressType: 'office',
        country: 'الإمارات',
        city: 'مدينة الفاتورة',
        zip: '22222',
        address: 'شارع الفاتورة',
      );

  testWidgets('same billing address renders shipping details and hint',
      (tester) async {
    final order = _order(
      shipping: shippingJson(),
      billing: billingJson(id: 1),
    );
    await tester.pumpWidget(_wrap(
      ShippingAndBillingWidget(
          orderModel: order, onlyDigital: false, orderType: 'delivery'),
      splash: splash,
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Address'), findsOneWidget);
    expect(find.text('shipping_address'), findsOneWidget);
    expect(find.text('اسم المستلم'), findsOneWidget);
    expect(find.text('01000000001'), findsOneWidget);
    expect(find.text('home'), findsOneWidget);
    expect(find.text('مصر'), findsOneWidget);
    expect(find.text('مدينة الشحن'), findsOneWidget);
    expect(find.text('11111'), findsOneWidget);
    expect(find.text('مدينة الشحن، شارع الشحن'), findsOneWidget);
    expect(find.text('شارع الشحن'), findsNothing);
    expect(find.text('billing_address'), findsOneWidget);
    expect(find.text('same_as_shipping_address'), findsOneWidget);
    expect(find.text('اسم الفاتورة'), findsNothing);
    expect(find.text('شارع الفاتورة'), findsNothing);
    expect(find.text('show_on_map'), findsOneWidget);
    expect(_assetImage(Images.edit), findsNWidgets(2));
  });

  testWidgets('different billing address renders full billing details',
      (tester) async {
    final order = _order(
      shipping: shippingJson(),
      billing: billingJson(),
    );
    await tester.pumpWidget(_wrap(
      ShippingAndBillingWidget(
          orderModel: order, onlyDigital: false, orderType: 'delivery'),
      splash: splash,
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(find.text('same_as_shipping_address'), findsNothing);
    expect(find.text('اسم الفاتورة'), findsOneWidget);
    expect(find.text('01000000002'), findsOneWidget);
    expect(find.text('office'), findsOneWidget);
    expect(find.text('الإمارات'), findsOneWidget);
    expect(find.text('مدينة الفاتورة'), findsOneWidget);
    expect(find.text('22222'), findsOneWidget);
    expect(find.text(' شارع الفاتورة'), findsOneWidget);
    expect(_assetImage(Images.edit), findsNWidgets(2));
  });

  for (final status in ['out_for_delivery', 'delivered', 'returned']) {
    testWidgets('edit buttons are hidden for $status orders', (tester) async {
      final order = _order(
        orderStatus: status,
        shipping: shippingJson(),
        billing: billingJson(),
      );
      await tester.pumpWidget(_wrap(
        ShippingAndBillingWidget(
            orderModel: order, onlyDigital: false, orderType: 'delivery'),
        splash: splash,
        theme: theme,
        details: details,
      ));
      await tester.pump();

      expect(find.text('shipping_address'), findsOneWidget);
      expect(find.text('billing_address'), findsOneWidget);
      expect(_assetImage(Images.edit), findsNothing);
    });
  }

  testWidgets('POS order collapses the whole address card', (tester) async {
    final order = _order(
      orderType: 'POS',
      shipping: shippingJson(),
      billing: billingJson(),
    );
    await tester.pumpWidget(_wrap(
      ShippingAndBillingWidget(
          orderModel: order, onlyDigital: false, orderType: 'POS'),
      splash: splash,
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Address'), findsNothing);
    expect(find.text('shipping_address'), findsNothing);
    expect(find.text('billing_address'), findsNothing);
  });

  testWidgets('onlyDigital hides the shipping block but keeps billing',
      (tester) async {
    final order = _order(
      shipping: shippingJson(),
      billing: billingJson(),
    );
    await tester.pumpWidget(_wrap(
      ShippingAndBillingWidget(
          orderModel: order, onlyDigital: true, orderType: 'delivery'),
      splash: splash,
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(find.text('shipping_address'), findsNothing);
    expect(find.text('اسم المستلم'), findsNothing);
    expect(find.text('billing_address'), findsOneWidget);
    expect(find.text('اسم الفاتورة'), findsOneWidget);
  });

  testWidgets('missing shipping address still renders billing address',
      (tester) async {
    final order = _order(billing: billingJson(id: 4));
    await tester.pumpWidget(_wrap(
      ShippingAndBillingWidget(
          orderModel: order, onlyDigital: false, orderType: 'delivery'),
      splash: splash,
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('shipping_address'), findsNothing);
    expect(find.text('billing_address'), findsOneWidget);
    expect(find.text('اسم الفاتورة'), findsOneWidget);
  });

  testWidgets('show on map depends on map API status', (tester) async {
    final order = _order(shipping: shippingJson(), billing: billingJson());
    await tester.pumpWidget(_wrap(
      ShippingAndBillingWidget(
          orderModel: order, onlyDigital: false, orderType: 'delivery'),
      splash: _SplashFake(mapApiStatus: 0),
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(find.text('show_on_map'), findsNothing);
  });

  testWidgets('country null never renders the literal null string',
      (tester) async {
    final shipping = shippingJson()..['country'] = null;
    final order = _order(shipping: shipping, billing: billingJson(id: 1));
    await tester.pumpWidget(_wrap(
      ShippingAndBillingWidget(
          orderModel: order, onlyDigital: false, orderType: 'delivery'),
      splash: splash,
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(find.text('null'), findsNothing);
    expect(find.text('اسم المستلم'), findsOneWidget);
  });

  testWidgets('collapsible section renders content and header', (tester) async {
    await tester.pumpWidget(_wrap(
      CollapsibleAddressSection(
        orderType: 'delivery',
        onlyDigital: false,
        orderModel: _order(shipping: shippingJson()),
        addressContent: const Text('محتوى العنوان'),
      ),
      splash: splash,
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(find.text('Address'), findsOneWidget);
    expect(find.text('show_on_map'), findsOneWidget);
    expect(find.text('محتوى العنوان'), findsOneWidget);
  });

  testWidgets('collapsible section hides map when map API is disabled',
      (tester) async {
    await tester.pumpWidget(_wrap(
      CollapsibleAddressSection(
        orderType: 'delivery',
        onlyDigital: false,
        orderModel: _order(shipping: shippingJson()),
        addressContent: const Text('محتوى العنوان'),
      ),
      splash: _SplashFake(mapApiStatus: 0),
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(find.text('show_on_map'), findsNothing);
    expect(find.text('محتوى العنوان'), findsOneWidget);
  });

  testWidgets('POS section without onlyDigital flag does not crash',
      (tester) async {
    await tester.pumpWidget(_wrap(
      CollapsibleAddressSection(
        orderType: 'POS',
        orderModel: _order(shipping: shippingJson()),
        addressContent: const Text('محتوى العنوان'),
      ),
      splash: splash,
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('show_on_map'), findsOneWidget);
    expect(find.text('محتوى العنوان'), findsOneWidget);
  });

  testWidgets('POS digital-only section hides the map action', (tester) async {
    await tester.pumpWidget(_wrap(
      CollapsibleAddressSection(
        orderType: 'POS',
        onlyDigital: true,
        orderModel: _order(shipping: shippingJson()),
        addressContent: const Text('محتوى العنوان'),
      ),
      splash: splash,
      theme: theme,
      details: details,
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('show_on_map'), findsNothing);
  });
}
