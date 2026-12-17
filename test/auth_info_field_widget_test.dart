import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/textfeild/custom_pass_textfeild_widget.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixvalley_vendor_app/features/auth/widgets/info_field_widget.dart';
import 'package:sixvalley_vendor_app/features/auth/widgets/pass_view.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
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

class _FakeAuthService implements AuthServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingAuthController extends AuthController {
  final List<String> pickImageCalls = [];
  _RecordingAuthController() : super(authServiceInterface: _FakeAuthService());

  @override
  void pickImage(bool isProfile, bool shopLogo, bool isRemove,
      {bool secondary = false, bool offer = false}) {
    pickImageCalls.add(
        'profile=$isProfile,logo=$shopLogo,remove=$isRemove,secondary=$secondary,offer=$offer');
    notifyListeners();
  }
}

class _FakeSplashService implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplashController extends SplashController {
  final String activeTheme;
  _FakeSplashController(this.activeTheme)
      : super(serviceInterface: _FakeSplashService());

  @override
  ConfigModel get configModel =>
      ConfigModel(currencyModel: 'single_currency', decimalPointSettings: 2)
        ..activeTheme = activeTheme;
}

Widget _wrapShop(AuthController auth, SplashController splash) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<ThemeController>.value(
          value: ThemeController(sharedPreferences: null)),
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const Scaffold(body: InfoFieldVIewWidget(isShopInfo: true)),
    ),
  );
}

Widget _wrapNonShop(AuthController auth, SplashController splash) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<ThemeController>.value(
          value: ThemeController(sharedPreferences: null)),
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const Scaffold(body: InfoFieldVIewWidget()),
    ),
  );
}

void main() {
  testWidgets(
      'non-shop form shows account/email/phone/password sections and toggles the password checklist',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = _RecordingAuthController();
    final splash = _FakeSplashController('theme_aster');
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);

    await tester.pumpWidget(_wrapNonShop(auth, splash));
    await tester.pump();

    expect(auth.countryDialCode, '+20');
    expect(auth.showPassView, isFalse);
    expect(find.text('create_an_account'), findsOneWidget);
    expect(find.text('email'), findsOneWidget);
    expect(find.text('email_hint'), findsOneWidget);
    expect(find.text('phone'), findsOneWidget);
    expect(find.text('mobile_hint'), findsOneWidget);
    expect(find.text('+20'), findsOneWidget);
    expect(find.text('new_password'), findsOneWidget);
    expect(find.text('enter_your_password'), findsOneWidget);
    expect(find.text('confirm_password'), findsWidgets);
    expect(find.byType(PassView), findsNothing);
    expect(find.text('seller_information'), findsNothing);
    expect(find.text('store_logo'), findsNothing);

    final passwordField = find.descendant(
        of: find.byType(CustomPasswordTextFieldWidget).first,
        matching: find.byType(TextFormField));
    await tester.enterText(passwordField, 'Abcdef1!');
    await tester.pump();

    expect(auth.showPassView, isTrue);
    expect(auth.lengthCheck, isTrue);
    expect(auth.lowercaseCheck, isTrue);
    expect(auth.uppercaseCheck, isTrue);
    expect(auth.numberCheck, isTrue);
    expect(auth.spatialCheck, isTrue);
    expect(find.byType(PassView), findsOneWidget);
    expect(find.text('8_or_more_character'), findsOneWidget);
    expect(find.text('1_number'), findsOneWidget);
    expect(find.text('1_upper_case'), findsOneWidget);
    expect(find.text('1_lower_case'), findsOneWidget);
    expect(find.text('1_special_character'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNWidgets(5));
    expect(find.byIcon(Icons.clear), findsNothing);

    await tester.enterText(passwordField, '');
    await tester.pump();
    expect(auth.showPassView, isFalse);
    expect(find.byType(PassView), findsNothing);
    expect(find.text('8_or_more_character'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shop info form renders seller fields and all four image pickers',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = _RecordingAuthController();
    final splash = _FakeSplashController('theme_aster');
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);

    await tester.pumpWidget(_wrapShop(auth, splash));
    await tester.pump();

    expect(find.text('create_an_account'), findsOneWidget);
    expect(find.text('seller_information'), findsOneWidget);
    expect(find.text('first_name'), findsOneWidget);
    expect(find.text('first_name_hint'), findsOneWidget);
    expect(find.text('last_name'), findsOneWidget);
    expect(find.text('last_name_hint'), findsOneWidget);
    expect(find.text('store_logo'), findsOneWidget);
    expect(find.text('store_image'), findsOneWidget);
    expect(find.text('store_banner'), findsOneWidget);
    expect(find.text('secondary_banner'), findsOneWidget);
    expect(find.text('image_ratio'), findsNWidgets(2));
    expect(find.text('image_ratio3'), findsNWidgets(2));
    expect(find.text('image_size_2_mb'), findsNWidgets(4));
    expect(find.text('upload_file'), findsNWidgets(4));
    expect(find.text('shop_name'), findsOneWidget);
    expect(find.text('store_name_hint'), findsOneWidget);
    expect(find.text('shop_address'), findsOneWidget);
    expect(find.text('address_hint'), findsOneWidget);
    expect(find.text('email'), findsNothing);
    expect(find.text('new_password'), findsNothing);
    expect(find.byType(DottedBorder), findsNWidgets(4));

    final pickers = find.descendant(
        of: find.byType(DottedBorder), matching: find.byType(InkWell));
    expect(pickers, findsNWidgets(4));
    for (var i = 0; i < 4; i++) {
      await tester.tap(pickers.at(i));
      await tester.pump();
    }
    expect(auth.pickImageCalls, [
      'profile=true,logo=false,remove=false,secondary=false,offer=false',
      'profile=false,logo=true,remove=false,secondary=false,offer=false',
      'profile=false,logo=false,remove=false,secondary=false,offer=false',
      'profile=false,logo=false,remove=false,secondary=true,offer=false',
    ]);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('default theme hides the secondary banner picker', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = _RecordingAuthController();
    final splash = _FakeSplashController('default');
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);

    await tester.pumpWidget(_wrapShop(auth, splash));
    await tester.pump();

    expect(find.text('seller_information'), findsOneWidget);
    expect(find.text('store_banner'), findsOneWidget);
    expect(find.text('secondary_banner'), findsNothing);
    expect(find.text('image_ratio3'), findsOneWidget);
    expect(find.text('upload_file'), findsNWidgets(3));
    expect(find.byType(DottedBorder), findsNWidgets(3));

    await tester.pumpWidget(const SizedBox());
  });
}
