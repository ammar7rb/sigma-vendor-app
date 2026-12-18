import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/order/controllers/location_controller.dart';
import 'package:sixvalley_vendor_app/features/order/controllers/order_controller.dart';
import 'package:sixvalley_vendor_app/features/order/domain/services/location_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order/domain/services/order_service_interface.dart';
import 'package:sixvalley_vendor_app/features/order/screens/edit_address_screen.dart';
import 'package:sixvalley_vendor_app/features/order_details/controllers/order_details_controller.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/services/order_details_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

ApiResponse _ok(dynamic data, [int status = 200]) => ApiResponse.withSuccess(
    Response(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: status,
        data: data));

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
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _SplashServiceFake implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashFake extends SplashController {
  _SplashFake(this._config) : super(serviceInterface: _SplashServiceFake());
  final ConfigModel? _config;
  @override
  ConfigModel? get configModel => _config;
}

class _LocationServiceFake implements LocationServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Position _position(double lat, double lng) => Position(
      latitude: lat,
      longitude: lng,
      timestamp: DateTime(2026, 1, 1),
      accuracy: 1,
      altitude: 1,
      heading: 1,
      speed: 1,
      speedAccuracy: 1,
      altitudeAccuracy: 1,
      headingAccuracy: 1,
    );

class _LocationFake extends LocationController {
  _LocationFake({double lat = 0, double lng = 0})
      : super(locationServiceInterface: _LocationServiceFake()) {
    _pick = _position(lat, lng);
  }
  late Position _pick;
  void setPick(double lat, double lng) => _pick = _position(lat, lng);
  @override
  Position get pickPosition => _pick;
}

class _OrderServiceFake implements OrderServiceInterface {
  final List<Map<String, String?>> addressCalls = [];
  Completer<ApiResponse>? addressCompleter;
  ApiResponse? addressResponse = _ok({'status': 200});

  @override
  Future<dynamic> orderAddressEdit({
    String? orderID,
    String? addressType,
    String? contactPersonName,
    String? phone,
    String? city,
    String? zip,
    String? address,
    String? email,
    String? latitude,
    String? longitude,
  }) {
    addressCalls.add({
      'orderID': orderID,
      'addressType': addressType,
      'contactPersonName': contactPersonName,
      'phone': phone,
      'city': city,
      'zip': zip,
      'address': address,
      'email': email,
      'latitude': latitude,
      'longitude': longitude,
    });
    if (addressCompleter != null) return addressCompleter!.future;
    return Future.value(addressResponse);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OrderDetailsServiceFake implements OrderDetailsServiceInterface {
  final List<String> requested = [];
  @override
  Future<dynamic> getOrderDetails(String orderID) async {
    requested.add(orderID);
    return _ok([]);
  }

  @override
  Future<dynamic> getOrderStatusList(String type) async => _ok([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ConfigModel _config(int mapApiStatus) => ConfigModel(
      currencyModel: 'single_currency',
      decimalPointSettings: 2,
      mapApiStatus: mapApiStatus,
    )..currencySymbolPosition = 'right';

class _Host {
  _Host({int mapApiStatus = 0, double pickLat = 0, double pickLng = 0}) {
    splash = _SplashFake(_config(mapApiStatus));
    location = _LocationFake(lat: pickLat, lng: pickLng);
    orderService = _OrderServiceFake();
    detailsService = _OrderDetailsServiceFake();
    order = OrderController(orderServiceInterface: orderService);
    details = OrderDetailsController(
        orderDetailsServiceInterface: detailsService);
    theme = ThemeController(sharedPreferences: null);
  }
  late final _SplashFake splash;
  late final _LocationFake location;
  late final _OrderServiceFake orderService;
  late final _OrderDetailsServiceFake detailsService;
  late final OrderController order;
  late final OrderDetailsController details;
  late final ThemeController theme;

  void dispose() {
    splash.dispose();
    location.dispose();
    order.dispose();
    details.dispose();
    theme.dispose();
  }

  Future<void> pump(WidgetTester tester, Widget home) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<LocationController>.value(value: location),
        ChangeNotifierProvider<OrderController>.value(value: order),
        ChangeNotifierProvider<OrderDetailsController>.value(value: details),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          _KeyLabelsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: home,
      ),
    ));
    await tester.pump();
  }
}

Widget _screen({
  bool? isBilling = false,
  String? address = 'Main St',
  String? city = 'Cairo',
  String? zip = '12345',
  String? name = 'Buyer',
  String? number = '01012345678',
  String? email = 'a@b.com',
  String? orderId = '42',
  String? lat = '30.0',
  String? lng = '31.2',
}) {
  return EditAddressScreen(
    isBilling: isBilling,
    address: address,
    city: city,
    zip: zip,
    name: name,
    number: number,
    email: email,
    orderId: orderId,
    lat: lat,
    lng: lng,
  );
}

Future<void> _clearSnackBars(WidgetTester tester) async {
  final messenger =
      tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first);
  messenger.clearSnackBars();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('prefills fields and normalizes stored phone numbers',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);

    await host.pump(tester, _screen(number: '201012345678'));
    expect(find.text('Buyer'), findsOneWidget);
    expect(find.text('Main St'), findsOneWidget);
    expect(find.text('Cairo'), findsOneWidget);
    expect(find.text('12345'), findsOneWidget);
    expect(find.text('+20'), findsOneWidget);
    expect(find.text('1012345678'), findsOneWidget);
    expect(host.location.locationTextEditingController.text, 'Main St');
    expect(host.location.position.latitude, closeTo(30.0, 1e-9));
    expect(host.location.position.longitude, closeTo(31.2, 1e-9));

    await tester.pumpWidget(const SizedBox());
    final host2 = _Host();
    addTearDown(host2.dispose);
    await host2.pump(tester, _screen(number: '01012345678'));
    expect(find.text('1012345678'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final host3 = _Host();
    addTearDown(host3.dispose);
    await host3.pump(tester, _screen(number: '1012345678'));
    expect(find.text('1012345678'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final host4 = _Host();
    addTearDown(host4.dispose);
    await host4.pump(tester, _screen(number: 'abc 010-9876 5432'));
    expect(find.text('1098765432'), findsOneWidget);
  });

  testWidgets('normalizes initial camera position into Egypt bounds',
      (tester) async {
    final invalid = _Host();
    addTearDown(invalid.dispose);
    await invalid.pump(tester, _screen(lat: 'bad', lng: 'bad'));
    expect(invalid.location.position.latitude, closeTo(26.8206, 1e-6));
    expect(invalid.location.position.longitude, closeTo(30.8025, 1e-6));

    await tester.pumpWidget(const SizedBox());
    final outside = _Host();
    addTearDown(outside.dispose);
    await outside.pump(tester, _screen(lat: '10', lng: '10'));
    expect(outside.location.position.latitude, closeTo(26.8206, 1e-6));
    expect(outside.location.position.longitude, closeTo(30.8025, 1e-6));
  });

  testWidgets('shows map only when map api status is enabled', (tester) async {
    final host = _Host(mapApiStatus: 0);
    addTearDown(host.dispose);
    await host.pump(tester, _screen());
    expect(find.byType(GoogleMap), findsNothing);
    expect(find.text('delivery_address'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final withMap = _Host(mapApiStatus: 1);
    addTearDown(withMap.dispose);
    await withMap.pump(tester, _screen());
    expect(find.byType(GoogleMap), findsOneWidget);
  });

  testWidgets('shows loader instead of button while address is saving',
      (tester) async {
    final host = _Host(pickLat: 30.0, pickLng: 31.2);
    addTearDown(host.dispose);
    await host.pump(tester, _screen());

    expect(find.byType(CustomButtonWidget), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    host.orderService.addressCompleter = Completer<ApiResponse>();
    final pending = host.order.editShippingAndBillingAddress(orderID: '42');
    await tester.pump();
    expect(host.order.isAddressLoading, isTrue);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(CustomButtonWidget), findsNothing);

    host.orderService.addressCompleter!.complete(_ok(null, 500));
    await pending;
    await tester.pump();
    expect(host.order.isAddressLoading, isFalse);
    expect(find.byType(CustomButtonWidget), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('outside Egypt shows snackbar and does not submit',
      (tester) async {
    final host = _Host(pickLat: 0, pickLng: 0);
    addTearDown(host.dispose);
    await host.pump(tester, _screen());

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    expect(find.text('select_address_inside_egypt'), findsOneWidget);
    expect(host.orderService.addressCalls, isEmpty);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('submits trimmed billing address payload and normalizes phone',
      (tester) async {
    final host = _Host(pickLat: 30.0, pickLng: 31.2);
    addTearDown(host.dispose);
    host.orderService.addressResponse = ApiResponse.withError('save-failed');
    await host.pump(
        tester,
        _screen(
          isBilling: true,
          address: '  Main St  ',
          city: '  Cairo  ',
          zip: ' 12345 ',
          name: '  Buyer Name  ',
          number: '01012345678',
          email: '  a@b.com  ',
          orderId: '42',
        ));

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();

    expect(host.orderService.addressCalls.single, {
      'orderID': '42',
      'addressType': 'billing',
      'contactPersonName': 'Buyer Name',
      'phone': '+201012345678',
      'city': 'Cairo',
      'zip': '12345',
      'address': 'Main St',
      'email': 'a@b.com',
      'latitude': '30.0',
      'longitude': '31.2',
    });
    expect(host.order.assigning, isFalse);
    expect(host.order.isAddressLoading, isFalse);
    expect(find.text('save-failed'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.pumpWidget(const SizedBox());
    final shippingHost = _Host(pickLat: 30.0, pickLng: 31.2);
    addTearDown(shippingHost.dispose);
    shippingHost.orderService.addressResponse =
        ApiResponse.withError('save-failed');
    await shippingHost.pump(tester, _screen(isBilling: false));
    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    expect(shippingHost.orderService.addressCalls.single['addressType'],
        'shipping');
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('successful update pops the screen and refreshes order details',
      (tester) async {
    final host = _Host(pickLat: 30.0, pickLng: 31.2);
    addTearDown(host.dispose);
    host.orderService.addressResponse = _ok({'status': 200});
    await host.pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                      builder: (_) => _screen(orderId: '77'))),
              child: const Text('open-edit'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-edit'));
    await tester.pumpAndSettle();
    expect(find.byType(EditAddressScreen), findsOneWidget);

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pumpAndSettle();

    expect(find.byType(EditAddressScreen), findsNothing);
    expect(host.orderService.addressCalls.single['orderID'], '77');
    expect(host.detailsService.requested, ['77']);
    expect(find.text('address_updated_successfully'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });
}
