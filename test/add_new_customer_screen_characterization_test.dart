import 'dart:async';

import 'package:country_code_picker/country_code_picker.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/pos/controllers/cart_controller.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/models/customer_body.dart';
import 'package:sixvalley_vendor_app/features/pos/domain/services/cart_service_interface.dart';
import 'package:sixvalley_vendor_app/features/pos/screens/add_new_customer_screen.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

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
  bool shouldReload(_KeyLabelsDelegate old) => false;
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel get configModel => ConfigModel(
        countryCode: 'EG',
        currencyModel: 'single_currency',
        decimalPointSettings: 2,
      );
}

class _FakeCartService implements CartServiceInterface {
  final List<CustomerBody> addedCustomers = [];
  Completer<ApiResponse>? pendingAdd;
  ApiResponse? nextResponse;

  @override
  Future<dynamic> addNewCustomer(CustomerBody customerBody) {
    addedCustomers.add(customerBody);
    if (pendingAdd != null) return pendingAdd!.future;
    return Future.value(nextResponse ??
        ApiResponse.withSuccess(Response(
          requestOptions: RequestOptions(path: '/customer'),
          statusCode: 200,
          data: {'message': 'created'},
        )));
  }

  @override
  Future<dynamic> getCustomerList(String type) async =>
      ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/customers'),
        statusCode: 200,
        data: {'customers': []},
      ));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _clearSnackBars(WidgetTester tester) async {
  final scaffolds = find.byType(Scaffold);
  if (scaffolds.evaluate().isNotEmpty) {
    ScaffoldMessenger.of(tester.element(scaffolds.first)).clearSnackBars();
  }
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

Widget _wrap(CartController cart) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
      ChangeNotifierProvider<CartController>.value(value: cart),
      ChangeNotifierProvider<ThemeController>.value(
          value: ThemeController(sharedPreferences: null)),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AddNewCustomerScreen()),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _openScreen(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  expect(find.byType(AddNewCustomerScreen), findsOneWidget);
}

void main() {
  testWidgets('renders every customer field and the add button',
      (tester) async {
    final cart = CartController(cartServiceInterface: _FakeCartService());
    addTearDown(cart.dispose);
    await tester.pumpWidget(_wrap(cart));
    await _openScreen(tester);

    expect(find.byType(TextFormField), findsNWidgets(8));
    expect(find.text('first_name'), findsNWidgets(2));
    expect(find.text('last_name'), findsNWidgets(2));
    expect(find.text('email_address'), findsNWidgets(2));
    expect(find.text('ENTER_MOBILE_NUMBER'), findsWidgets);
    expect(find.text('country'), findsNWidgets(2));
    expect(find.text('city'), findsNWidgets(2));
    expect(find.text('zip_code'), findsNWidgets(2));
    expect(find.text('address'), findsNWidgets(2));
    expect(find.text('add'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('validates fields in order before submitting', (tester) async {
    final service = _FakeCartService();
    final cart = CartController(cartServiceInterface: service);
    addTearDown(cart.dispose);
    await tester.pumpWidget(_wrap(cart));
    await _openScreen(tester);

    final fields = find.byType(TextFormField);

    await tester.tap(find.text('add'));
    await tester.pump();
    expect(find.text('first_name_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(0), 'Ahmed');
    await tester.tap(find.text('add'));
    await tester.pump();
    expect(find.text('last_name_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(1), 'Ali');
    await tester.tap(find.text('add'));
    await tester.pump();
    expect(find.text('email_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(2), 'not-an-email');
    await tester.tap(find.text('add'));
    await tester.pump();
    expect(find.text('email_is_ot_valid'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(2), 'ahmed@example.com');
    await tester.tap(find.text('add'));
    await tester.pump();
    expect(find.text('phone_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(3), '01001234567');
    await tester.tap(find.text('add'));
    await tester.pump();
    expect(find.text('country_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(4), 'Egypt');
    await tester.tap(find.text('add'));
    await tester.pump();
    expect(find.text('city_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(5), 'Cairo');
    await tester.tap(find.text('add'));
    await tester.pump();
    expect(find.text('zip_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(6), '12345');
    await tester.tap(find.text('add'));
    await tester.pump();
    expect(find.text('address_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    expect(service.addedCustomers, isEmpty);
  });

  testWidgets('submits trimmed values with country dial code and shows loading',
      (tester) async {
    final service = _FakeCartService()
      ..pendingAdd = Completer<ApiResponse>();
    final cart = CartController(cartServiceInterface: service);
    addTearDown(cart.dispose);
    await tester.pumpWidget(_wrap(cart));
    await _openScreen(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '  Ahmed  ');
    await tester.enterText(fields.at(1), '  Ali ');
    await tester.enterText(fields.at(2), ' ahmed@example.com ');
    await tester.enterText(fields.at(3), '01001234567');
    await tester.enterText(fields.at(4), ' Egypt ');
    await tester.enterText(fields.at(5), ' Cairo ');
    await tester.enterText(fields.at(6), ' 12345 ');
    await tester.enterText(fields.at(7), ' Street 1 ');

    await tester.tap(find.text('add'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('add'), findsNothing);
    expect(service.addedCustomers, hasLength(1));
    final body = service.addedCustomers.single;
    final dialCode = CountryCode.fromCountryCode('EG').dialCode!;
    expect(body.fName, 'Ahmed');
    expect(body.lName, 'Ali');
    expect(body.email, 'ahmed@example.com');
    expect(body.phone, '$dialCode' '01001234567');
    expect(body.country, 'Egypt');
    expect(body.city, 'Cairo');
    expect(body.zipCode, '12345');
    expect(body.address, 'Street 1');

    service.pendingAdd!.complete(ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/customer'),
      statusCode: 200,
      data: {'message': 'created'},
    )));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(AddNewCustomerScreen), findsNothing);
    expect(find.text('created'), findsOneWidget);
    await _clearSnackBars(tester);
  });

  testWidgets('disposes text and focus controllers when the screen is removed',
      (tester) async {
    final cart = CartController(cartServiceInterface: _FakeCartService());
    addTearDown(cart.dispose);
    await tester.pumpWidget(_wrap(cart));
    await _openScreen(tester);

    final editables = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();
    expect(editables.length, 8);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    for (final editable in editables) {
      expect(() => editable.controller.addListener(() {}),
          throwsFlutterError);
      expect(() => editable.focusNode.addListener(() {}), throwsFlutterError);
    }
  });
}
