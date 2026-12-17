import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/models/register_model.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/services/shop_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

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

class _FakeShopService implements ShopServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingShopController extends ShopController {
  int clearCalls = 0;
  _RecordingShopController() : super(shopServiceInterface: _FakeShopService());

  @override
  void clearShopModel({bool isUpdate = true}) {
    clearCalls++;
    super.clearShopModel(isUpdate: isUpdate);
  }
}

class _FakeAuthService implements AuthServiceInterface {
  Future<dynamic> Function(
          XFile?, XFile?, XFile?, XFile?, RegisterModel)?
      registrationHandler;
  dynamic policiesResponse;
  Future<dynamic> Function()? policiesHandler;
  Future<dynamic> Function(String, List<int>)? acceptPoliciesHandler;
  Future<dynamic> Function(String)? saveReferenceHandler;
  String? savedReference;
  String? savedToken;
  RegisterModel? lastModel;
  int registrationCalls = 0;
  int acceptCalls = 0;
  String? acceptedReference;
  List<int>? acceptedIds;

  @override
  Future<dynamic> registration(XFile? profileImage, XFile? shopLogo,
      XFile? shopBanner, XFile? secondaryBanner,
      RegisterModel registerModel) async {
    registrationCalls++;
    lastModel = registerModel;
    if (registrationHandler != null) {
      return registrationHandler!(
          profileImage, shopLogo, shopBanner, secondaryBanner, registerModel);
    }
    return _ok(200, {'registration_reference': 'REF-1'});
  }

  @override
  Future<dynamic> requiredRegistrationPolicies() async {
    if (policiesHandler != null) return policiesHandler!();
    return policiesResponse;
  }

  @override
  Future<dynamic> acceptRegistrationPolicies(
      String registrationReference, List<int> policyVersionIds) async {
    acceptCalls++;
    acceptedReference = registrationReference;
    acceptedIds = policyVersionIds;
    if (acceptPoliciesHandler != null) {
      return acceptPoliciesHandler!(registrationReference, policyVersionIds);
    }
    return _ok(200, {'accepted': true});
  }

  @override
  Future<void> saveRegistrationReference(String value) async {
    if (saveReferenceHandler != null) {
      await saveReferenceHandler!(value);
    }
    savedReference = value;
  }

  @override
  Future<void> saveUserToken(String token) async {
    savedToken = token;
  }

  @override
  String getRegistrationReference() => savedReference ?? '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ApiResponse _ok(int status, dynamic data) => ApiResponse.withSuccess(Response(
    requestOptions: RequestOptions(path: '/test'),
    statusCode: status,
    data: data));

Future<void> _clearSnackBars(WidgetTester tester) async {
  final context = navigatorKey.currentContext;
  if (context != null) {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
  }
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

Widget _wrap(Widget child, ShopController shop, AuthController auth) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ShopController>.value(value: shop),
      ChangeNotifierProvider<AuthController>.value(value: auth),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets(
      'registration success clears every field, clears the shop model, shows the success toast and returns the response',
      (tester) async {
    final service = _FakeAuthService();
    final auth = AuthController(authServiceInterface: service);
    final shop = _RecordingShopController();
    addTearDown(auth.dispose);
    addTearDown(shop.dispose);
    await tester.pumpWidget(_wrap(const SizedBox(), shop, auth));

    auth.firstNameController.text = 'Sara';
    auth.lastNameController.text = 'Ali';
    auth.phoneController.text = '01012345678';
    auth.emailController.text = 'sara@example.com';
    auth.passwordController.text = 'secret1';
    auth.confirmPasswordController.text = 'secret1';
    auth.shopNameController.text = 'Sigma';
    auth.shopAddressController.text = 'Cairo';
    final model = RegisterModel(
        phone: '+201012345678',
        password: 'secret1',
        confirmPassword: 'secret1');
    final response = await auth.registration(navigatorKey.currentContext!, model);

    expect(response.response?.statusCode, 200);
    expect(service.registrationCalls, 1);
    expect(identical(service.lastModel, model), isTrue);
    expect(auth.isLoading, isFalse);
    expect(auth.firstNameController.text, isEmpty);
    expect(auth.lastNameController.text, isEmpty);
    expect(auth.phoneController.text, isEmpty);
    expect(auth.emailController.text, isEmpty);
    expect(auth.passwordController.text, isEmpty);
    expect(auth.confirmPasswordController.text, isEmpty);
    expect(auth.shopNameController.text, isEmpty);
    expect(auth.shopAddressController.text, isEmpty);
    expect(shop.clearCalls, 1);
    expect(shop.shopModel, isNull);
    await tester.pump();
    expect(find.text('you_are_successfully_registered'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'registration error payloads are turned into warning messages without leaving the controller loading',
      (tester) async {
    final cases = <MapEntry<ApiResponse, String>>[
      MapEntry(
          _ok(422, jsonEncode({'message': 'Phone already used'})),
          'Phone already used'),
      MapEntry(
          _ok(422, {'message': [{'message': 'Password is weak'}]}),
          'Password is weak'),
      MapEntry(
          _ok(422, {'message': ['Plain first error']}),
          'Plain first error'),
      MapEntry(
          _ok(422, {'errors': {'phone': ['Invalid phone number']}}),
          'Invalid phone number'),
      MapEntry(_ok(422, {'errors': {'phone': 'Scalar error'}}),
          'Scalar error'),
      MapEntry(_ok(422, {'error': 'Server error'}), 'Server error'),
      MapEntry(_ok(422, {'message': '   ', 'error': 'Server error'}),
          'registration_failed_try_again'),
      MapEntry(ApiResponse.withError('Network down'), 'Network down'),
      MapEntry(ApiResponse.withError(null), 'registration_failed_try_again'),
    ];
    for (final item in cases) {
      final service = _FakeAuthService();
      service.registrationHandler = (a, b, c, d, model) async => item.key;
      final auth = AuthController(authServiceInterface: service);
      final shop = _RecordingShopController();
      addTearDown(auth.dispose);
      addTearDown(shop.dispose);
      await tester.pumpWidget(_wrap(const SizedBox(), shop, auth));

      final response = await auth.registration(
          navigatorKey.currentContext!,
          RegisterModel(
              phone: '+201012345678',
              password: 'secret1',
              confirmPassword: 'secret1'));

      expect(shop.clearCalls, 0);
      expect(response.response?.statusCode ?? 0, isNot(200));
      expect(auth.isLoading, isFalse);
      await tester.pump();
      expect(find.text(item.value), findsOneWidget,
          reason: 'expected message for ${item.key.error}');
      await _clearSnackBars(tester);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets(
      'registration converts a thrown service error into an error response and clears loading',
      (tester) async {
    final service = _FakeAuthService();
    service.registrationHandler = (a, b, c, d, model) async {
      throw StateError('boom');
    };
    final auth = AuthController(authServiceInterface: service);
    final shop = _RecordingShopController();
    addTearDown(auth.dispose);
    addTearDown(shop.dispose);
    await tester.pumpWidget(_wrap(const SizedBox(), shop, auth));

    final response = await auth.registration(
        navigatorKey.currentContext!,
        RegisterModel(
            phone: '+201012345678',
            password: 'secret1',
            confirmPassword: 'secret1'));

    expect(response.response, isNull);
    expect('${response.error}', contains('Bad state: boom'));
    expect(auth.isLoading, isFalse);
    await tester.pump();
    expect(find.textContaining('Bad state: boom'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  test('loadRequiredRegistrationPolicies parses maps, JSON strings and lists',
      () async {
    final service = _FakeAuthService();
    final auth = AuthController(authServiceInterface: service);
    addTearDown(auth.dispose);
    var notifications = 0;
    auth.addListener(() => notifications++);

    service.policiesResponse = _ok(200, {
      'policies': [
        {'id': 5, 'title': 'Terms'},
        'not a map',
        {'id': 7, 'title': 'Privacy'},
      ]
    });
    await auth.loadRequiredRegistrationPolicies();
    expect(auth.registrationPoliciesLoaded, isTrue);
    expect(auth.requiredRegistrationPolicies.length, 2);
    expect(auth.requiredRegistrationPolicies[0]['id'], 5);
    expect(auth.requiredRegistrationPolicies[1]['title'], 'Privacy');
    expect(notifications, 1);

    service.policiesResponse =
        _ok(200, jsonEncode({'policies': [{'id': 9, 'title': 'Encoded'}]}));
    await auth.loadRequiredRegistrationPolicies();
    expect(auth.requiredRegistrationPolicies.single['id'], 9);

    service.policiesResponse = _ok(200, [
      {'id': 11, 'title': 'List form'}
    ]);
    await auth.loadRequiredRegistrationPolicies();
    expect(auth.requiredRegistrationPolicies.single['id'], 11);

    service.policiesResponse = _ok(500, {'policies': []});
    await auth.loadRequiredRegistrationPolicies();
    expect(auth.requiredRegistrationPolicies, isEmpty);
    expect(auth.registrationPoliciesLoaded, isTrue);

    service.policiesHandler = () async => throw StateError('offline');
    await auth.loadRequiredRegistrationPolicies();
    expect(auth.requiredRegistrationPolicies, isEmpty);
    expect(auth.registrationPoliciesLoaded, isTrue);
  });

  test('acceptRegistrationPolicies forwards the reference and loaded ids',
      () async {
    final service = _FakeAuthService();
    service.policiesResponse = _ok(200, {
      'policies': [
        {'id': 5},
        {'id': 8}
      ]
    });
    final auth = AuthController(authServiceInterface: service);
    addTearDown(auth.dispose);
    await auth.loadRequiredRegistrationPolicies();

    final response = await auth.acceptRegistrationPolicies('REF-9');
    expect(response.response?.statusCode, 200);
    expect(service.acceptCalls, 1);
    expect(service.acceptedReference, 'REF-9');
    expect(service.acceptedIds, [5, 8]);
  });

  test('updateVerificationCode enables the button only for six characters', () {
    final service = _FakeAuthService();
    final auth = AuthController(authServiceInterface: service);
    addTearDown(auth.dispose);
    auth.updateVerificationCode('12345');
    expect(auth.verificationCode, '12345');
    expect(auth.isEnableVerificationCode, isFalse);
    auth.updateVerificationCode('123456');
    expect(auth.isEnableVerificationCode, isTrue);
    auth.updateVerificationCode('');
    expect(auth.isEnableVerificationCode, isFalse);
  });

  test('validPassCheck evaluates length, case, special characters and digits',
      () {
    final service = _FakeAuthService();
    final auth = AuthController(authServiceInterface: service);
    addTearDown(auth.dispose);
    auth.validPassCheck('short');
    expect(auth.lengthCheck, isFalse);
    expect(auth.isPasswordValid(), isFalse);

    auth.validPassCheck('Abcdef1!');
    expect(auth.lengthCheck, isTrue);
    expect(auth.lowercaseCheck, isTrue);
    expect(auth.uppercaseCheck, isTrue);
    expect(auth.numberCheck, isTrue);
    expect(auth.spatialCheck, isTrue);
    expect(auth.isPasswordValid(), isTrue);

    auth.validPassCheck('ABCDEFG1!');
    expect(auth.lowercaseCheck, isFalse);
    expect(auth.isPasswordValid(), isFalse);

    auth.validPassCheck('abcdefg1!');
    expect(auth.uppercaseCheck, isFalse);

    auth.validPassCheck('Abcdefgh');
    expect(auth.numberCheck, isFalse);
    expect(auth.spatialCheck, isFalse);
  });

  test('showHidePass toggles and notifies only when requested', () {
    final service = _FakeAuthService();
    final auth = AuthController(authServiceInterface: service);
    addTearDown(auth.dispose);
    var notifications = 0;
    auth.addListener(() => notifications++);
    auth.showHidePass(isUpdate: false);
    expect(auth.showPassView, isTrue);
    expect(notifications, 0);
    auth.showHidePass();
    expect(auth.showPassView, isFalse);
    expect(notifications, 1);
  });

  test('a plus sign does not satisfy the password digit requirement', () {
    final service = _FakeAuthService();
    final auth = AuthController(authServiceInterface: service);
    addTearDown(auth.dispose);
    auth.validPassCheck('Abcdefg+ ');
    expect(auth.lengthCheck, isTrue);
    expect(auth.lowercaseCheck, isTrue);
    expect(auth.uppercaseCheck, isTrue);
    expect(auth.spatialCheck, isTrue);
    expect(auth.numberCheck, isFalse);
    expect(auth.isPasswordValid(), isFalse);
  });

  test('acceptRegistrationPolicies parses string ids safely', () async {
    final service = _FakeAuthService();
    service.policiesResponse = _ok(200, {
      'policies': [
        {'id': '5'},
        {'id': 8}
      ]
    });
    final auth = AuthController(authServiceInterface: service);
    addTearDown(auth.dispose);
    await auth.loadRequiredRegistrationPolicies();

    final response = await auth.acceptRegistrationPolicies('REF-3');
    expect(response.response?.statusCode, 200);
    expect(service.acceptedReference, 'REF-3');
    expect(service.acceptedIds, [5, 8]);
  });

  test(
      'loadRequiredRegistrationPolicies does not notify synchronously before the service answers',
      () async {
    final service = _FakeAuthService();
    final completer = Completer<dynamic>();
    service.policiesHandler = () => completer.future;
    final auth = AuthController(authServiceInterface: service);
    addTearDown(auth.dispose);
    var notifications = 0;
    auth.addListener(() => notifications++);

    final pending = auth.loadRequiredRegistrationPolicies();
    expect(notifications, 0);
    completer.complete(_ok(200, {
      'policies': [
        {'id': 1}
      ]
    }));
    await pending;
    expect(notifications, 1);
    expect(auth.requiredRegistrationPolicies.single['id'], 1);
  });

  test('registration reference helpers delegate to the service', () async {
    final service = _FakeAuthService();
    final auth = AuthController(authServiceInterface: service);
    addTearDown(auth.dispose);
    await auth.saveRegistrationReference('REF-2');
    expect(service.savedReference, 'REF-2');
    expect(auth.getRegistrationReference(), 'REF-2');
    await auth.saveUserToken('TOKEN-2');
    expect(service.savedToken, 'TOKEN-2');
  });
}
