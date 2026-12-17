import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/models/register_model.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/registration_policy_screen.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/registration_screen.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/seller_registration_verification_screen.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/business_pages_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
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
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _UnusedAuthService implements AuthServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PoliciesAuthService implements AuthServiceInterface {
  @override
  Future<dynamic> requiredRegistrationPolicies() async => _ok(200, {
        'policies': [
          {'id': 1, 'title': 'Terms'}
        ]
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthController extends AuthController {
  _FakeAuthController() : super(authServiceInterface: _UnusedAuthService());

  bool loaded = false;
  List<Map<String, dynamic>> policies = [];
  Completer<void>? loadCompleter;
  Future<ApiResponse> Function(RegisterModel model)? onRegister;
  RegisterModel? lastModel;
  String? savedReference;
  String? savedToken;

  @override
  bool get registrationPoliciesLoaded => loaded;

  @override
  List<Map<String, dynamic>> get requiredRegistrationPolicies => policies;

  @override
  Future<void> loadRequiredRegistrationPolicies() async {
    if (loadCompleter != null) {
      await loadCompleter!.future;
    } else {
      await Future<void>.microtask(() {});
    }
    loaded = true;
    notifyListeners();
  }

  @override
  Future<ApiResponse> registration(
      BuildContext context, RegisterModel registerModel) async {
    lastModel = registerModel;
    if (onRegister != null) return onRegister!(registerModel);
    return _ok(200, jsonEncode({'registration_reference': 'REF-1'}));
  }

  @override
  Future<void> saveRegistrationReference(String value) async {
    savedReference = value;
  }

  @override
  Future<void> saveUserToken(String value) async {
    savedToken = value;
  }
}

class _FakeSplashService implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplashController extends SplashController {
  final List<BusinessPageModel> pages;
  _FakeSplashController(this.pages)
      : super(serviceInterface: _FakeSplashService());

  @override
  List<BusinessPageModel>? get defaultBusinessPages => pages;
}

ApiResponse _ok(int status, dynamic data) => ApiResponse.withSuccess(Response(
    requestOptions: RequestOptions(path: '/test'),
    statusCode: status,
    data: data));

Widget _wrap(AuthController auth, SplashController splash,
    {Locale locale = const Locale('en')}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(
          value: ThemeController(sharedPreferences: null)),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const RegistrationScreen(),
    ),
  );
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

void main() {
  testWidgets(
      'English form renders fields, merged policies and opens a policy page',
      (tester) async {
    final auth = _FakeAuthController()
      ..policies = [
        {'id': 5, 'title': 'Terms From Page'},
        {'id': '7', 'title': 'Privacy Policy'},
      ];
    final splash = _FakeSplashController([
      BusinessPageModel(
          title: 'Terms From Page',
          slug: 'terms-and-conditions',
          description: '<p>Terms body</p>'),
    ]);
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);
    await tester.pumpWidget(_wrap(auth, splash));
    await tester.pumpAndSettle();

    expect(find.text('Create a vendor account'), findsOneWidget);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('01xxxxxxxxx'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('At least 6 characters'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.text('By creating an account you accept'), findsOneWidget);
    expect(find.text('Terms From Page'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Have an account? Sign in'), findsOneWidget);
    expect(find.byKey(const ValueKey('reg-phone')), findsOneWidget);
    expect(find.byKey(const ValueKey('reg-password')), findsOneWidget);
    expect(find.byKey(const ValueKey('reg-confirm')), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNotNull);

    await tester.tap(find.text('Terms From Page'));
    await tester.pumpAndSettle();
    expect(find.byType(RegistrationPolicyScreen), findsOneWidget);
    final policyScreen =
        tester.widget<RegistrationPolicyScreen>(find.byType(RegistrationPolicyScreen));
    expect(policyScreen.title, 'Terms From Page');
    expect(policyScreen.content, '<p>Terms body</p>');
    expect(policyScreen.version, '');

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Arabic validation errors, model building, reference/token saving and OTP navigation work',
      (tester) async {
    final auth = _FakeAuthController()
      ..policies = [
        {'id': 5, 'title': 'Terms'},
        {'id': '7', 'title': 'Privacy'},
        {'id': 'bad', 'title': 'Broken'},
      ];
    final splash = _FakeSplashController([]);
    auth.onRegister = (model) async => _ok(
        200,
        jsonEncode({
          'registration_reference': ' REF-9 ',
          'token': 'TOKEN-9',
          'eligibility': {
            'verification': {
              'otp_required': true,
              'support_ticket_required': true,
            }
          },
          'otp': {'resend_after': 0},
        }));
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);
    await tester.pumpWidget(_wrap(auth, splash, locale: const Locale('ar')));
    await tester.pumpAndSettle();

    expect(find.text('إنشاء حساب تاجر'), findsOneWidget);
    expect(find.text('رقم الموبايل'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);
    expect(find.text('6 أحرف أو أرقام على الأقل'), findsOneWidget);
    expect(find.text('تأكيد كلمة المرور'), findsOneWidget);
    expect(find.text('إنشاء الحساب'), findsOneWidget);
    expect(find.text('لديك حساب؟ تسجيل الدخول'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('reg-phone')), '123');
    await tester.enterText(find.byKey(const ValueKey('reg-password')), '123');
    await tester.enterText(find.byKey(const ValueKey('reg-confirm')), '456');
    await tester.tap(find.text('إنشاء الحساب'));
    await tester.pump();

    expect(find.text('رقم موبايل مصري غير صحيح'), findsOneWidget);
    expect(find.text('6 أحرف على الأقل'), findsOneWidget);
    expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
    expect(auth.lastModel, isNull);

    await tester.enterText(
        find.byKey(const ValueKey('reg-phone')), '01012345678');
    await tester.enterText(find.byKey(const ValueKey('reg-password')), '123456');
    await tester.enterText(find.byKey(const ValueKey('reg-confirm')), '123456');
    await tester.pump();
    expect(find.text('رقم موبايل مصري غير صحيح'), findsNothing);
    expect(find.text('كلمتا المرور غير متطابقتين'), findsNothing);

    await tester.tap(find.text('إنشاء الحساب'));
    await tester.pumpAndSettle();

    expect(auth.lastModel, isNotNull);
    expect(auth.lastModel!.phone, '+201012345678');
    expect(auth.lastModel!.password, '123456');
    expect(auth.lastModel!.confirmPassword, '123456');
    expect(auth.lastModel!.policyVersionIds, [5, 7]);
    expect(auth.savedReference, 'REF-9');
    expect(auth.savedToken, 'TOKEN-9');
    expect(find.byType(SellerRegistrationVerificationScreen), findsOneWidget);
    final verification = tester.widget<SellerRegistrationVerificationScreen>(
        find.byType(SellerRegistrationVerificationScreen));
    expect(verification.registrationReference, 'REF-9');
    expect(verification.mobileNumber, '+201012345678');
    expect(verification.otpRequired, isTrue);
    expect(verification.resendAfter, 0);
    expect(verification.supportTicketRequired, isTrue);
    expect(find.byType(RegistrationScreen), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'mounting with the real controller does not notify listeners during build',
      (tester) async {
    final auth = AuthController(authServiceInterface: _PoliciesAuthService());
    final splash = _FakeSplashController([]);
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);
    await tester.pumpWidget(_wrap(auth, splash));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(auth.registrationPoliciesLoaded, isTrue);
    expect(find.text('Terms'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'disabled submit while policies load warns from the confirm-field action',
      (tester) async {
    final auth = _FakeAuthController()
      ..loadCompleter = Completer<void>()
      ..policies = [];
    final splash = _FakeSplashController([]);
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);
    await tester.pumpWidget(_wrap(auth, splash));
    await tester.pump();

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(
        find.descendant(
            of: find.byType(FilledButton),
            matching: find.byType(CircularProgressIndicator)),
        findsOneWidget);

    final confirmField =
        tester.widget<TextField>(find.byKey(const ValueKey('reg-confirm')));
    confirmField.onSubmitted!('');
    await tester.pump();
    expect(find.text('registration_policies_loading'), findsOneWidget);
    expect(auth.lastModel, isNull);
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
        .clearSnackBars();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();

    auth.loadCompleter!.complete();
    await tester.pump();
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'empty reference, malformed payload and error responses stop without navigating',
      (tester) async {
    final cases = <String, Future<ApiResponse> Function(RegisterModel)>{
      'empty reference': (model) async =>
          _ok(200, jsonEncode({'registration_reference': '   '})),
      'malformed payload': (model) async => _ok(200, 'not-json'),
      'error response': (model) async => ApiResponse.withError('nope'),
    };
    for (final entry in cases.entries) {
      final auth = _FakeAuthController()..policies = [];
      auth.onRegister = entry.value;
      final splash = _FakeSplashController([]);
      addTearDown(auth.dispose);
      addTearDown(splash.dispose);
      await tester.pumpWidget(_wrap(auth, splash));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const ValueKey('reg-phone')), '01012345678');
      await tester.enterText(
          find.byKey(const ValueKey('reg-password')), '123456');
      await tester.enterText(
          find.byKey(const ValueKey('reg-confirm')), '123456');
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(auth.lastModel, isNotNull, reason: entry.key);
      expect(find.byType(RegistrationScreen), findsOneWidget,
          reason: entry.key);
      expect(find.byType(SellerRegistrationVerificationScreen), findsNothing,
          reason: entry.key);
      expect(auth.savedReference, isNull, reason: entry.key);
      expect(find.text('registration_failed_try_again'),
          entry.key == 'error response' ? findsNothing : findsOneWidget,
          reason: entry.key);

      await _clearSnackBars(tester);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
