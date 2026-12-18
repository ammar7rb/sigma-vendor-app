import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/no_data_screen.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/textfeild/custom_pass_textfeild_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/title_row_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/widgets/pass_view.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/controllers/delivery_man_controller.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/domain/model/delivery_man_body.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/domain/model/top_delivery_man.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/domain/services/delivery_service_interface.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/screens/add_new_delivery_man_screen.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/screens/delivery_man_setup_screen.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/widgets/delivery_man_info_widget.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/widgets/top_delivery_man_view_widget.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/widgets/top_delivery_man_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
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
  bool shouldReload(_KeyLabelsDelegate oldDelegate) => false;
}

class _StubTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _StubLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  final ConfigModel _config = ConfigModel(
    countryCode: 'EG',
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

class _FakeAuth extends Fake with ChangeNotifier implements AuthController {
  final List<String> calls = [];
  bool showPass = false;
  bool _lengthCheck = false;
  bool _numberCheck = false;
  bool _uppercaseCheck = false;
  bool _lowercaseCheck = false;
  bool _spatialCheck = false;

  @override
  bool get showPassView => showPass;

  @override
  bool get lengthCheck => _lengthCheck;

  @override
  bool get numberCheck => _numberCheck;

  @override
  bool get uppercaseCheck => _uppercaseCheck;

  @override
  bool get lowercaseCheck => _lowercaseCheck;

  @override
  bool get spatialCheck => _spatialCheck;

  @override
  void showHidePass({bool isUpdate = true}) {
    showPass = !showPass;
    calls.add('showHidePass:$isUpdate');
    if (isUpdate) notifyListeners();
  }

  @override
  void validPassCheck(String pass, {bool isUpdate = true}) {
    calls.add('validPassCheck:$pass:$isUpdate');
    _lengthCheck = pass.length > 7;
    _numberCheck = pass.contains(RegExp(r'\d'));
    _uppercaseCheck = pass.contains(RegExp(r'[A-Z]'));
    _lowercaseCheck = pass.contains(RegExp(r'[a-z]'));
    _spatialCheck = pass.contains(RegExp(r'[ .!@#$&*~^%]'));
    if (isUpdate) notifyListeners();
  }

  @override
  bool isPasswordValid() =>
      _lengthCheck &&
      _numberCheck &&
      _lowercaseCheck &&
      _uppercaseCheck &&
      _spatialCheck;

  @override
  String getUserToken() => 'secret-token';
}

class _FakeDeliveryService extends Fake implements DeliveryServiceInterface {}

class _CapturingDeliveryManController extends DeliveryManController {
  _CapturingDeliveryManController({
    this.profile,
    this.identities = const [],
  }) : super(deliveryServiceInterface: _FakeDeliveryService());

  final XFile? profile;
  final List<XFile?> identities;
  final List<DeliveryManBody> bodies = [];
  final List<bool> updateFlags = [];
  ResponseModel response = ResponseModel(true, '');

  @override
  XFile? get profileImage => profile;

  @override
  List<XFile?> get identityImages => identities;

  @override
  Future<ResponseModel> addNewDeliveryMan(
      BuildContext context, DeliveryManBody deliveryManBody,
      {bool isUpdate = false}) async {
    bodies.add(deliveryManBody);
    updateFlags.add(isUpdate);
    return response;
  }
}

class _TopDeliveryProvider extends Fake
    with ChangeNotifier
    implements DeliveryManController {
  _TopDeliveryProvider({this.loading = false, this.manList});
  bool loading;
  List<DeliveryMan>? manList;

  @override
  bool get isLoading => loading;

  @override
  List<DeliveryMan>? get topDeliveryManList => manList;
}

Widget _wrap({
  required Widget home,
  required DeliveryManController controller,
  _FakeAuth? auth,
  _FakeSplash? splash,
}) {
  final authController = auth ?? _FakeAuth();
  final splashController = splash ?? _FakeSplash();
  final theme = _StubTheme();
  final localization = _StubLocalization();
  addTearDown(theme.dispose);
  addTearDown(localization.dispose);
  if (auth == null) addTearDown(authController.dispose);
  if (splash == null) addTearDown(splashController.dispose);
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splashController),
      ChangeNotifierProvider<AuthController>.value(value: authController),
      ChangeNotifierProvider<DeliveryManController>.value(value: controller),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<LocalizationController>.value(value: localization),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: home,
    ),
  );
}

Future<void> _clearSnackBars(WidgetTester tester) async {
  final scaffolds = find.byType(Scaffold);
  if (scaffolds.evaluate().isNotEmpty) {
    ScaffoldMessenger.of(tester.element(scaffolds.first)).clearSnackBars();
  }
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
  await tester.pump();
}

void _useSurface(WidgetTester tester, {double width = 500, double height = 1200}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void _useTallSurface(WidgetTester tester) => _useSurface(tester);

DeliveryMan _deliveryMan({
  int id = 4,
  String fName = 'Sara',
  String lName = 'Hassan',
  String email = 'sara@example.com',
  String phone = '01001112223',
  String address = 'Street 5',
  String identityNumber = '29901011234567',
  String identityType = 'Passport',
}) {
  return DeliveryMan(
    id: id,
    fName: fName,
    lName: lName,
    email: email,
    phone: phone,
    address: address,
    identityNumber: identityNumber,
    identityType: identityType,
    identityImageFullUrl: [],
  );
}

void main() {
  late Directory tempDir;
  late XFile pngFile;

  setUpAll(() {
    tempDir = Directory.systemTemp.createTempSync('delivery_man_widgets_');
    final file = File('${tempDir.path}${Platform.pathSeparator}avatar.png');
    file.writeAsBytesSync(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='));
    pngFile = XFile(file.path);
  });

  tearDownAll(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  testWidgets('delivery man info renders profile fields and prefills edit data',
      (tester) async {
    _useTallSurface(tester);
    final controller =
        DeliveryManController(deliveryServiceInterface: _FakeDeliveryService());
    final auth = _FakeAuth();
    final splash = _FakeSplash();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);
    final deliveryMan = _deliveryMan();

    await tester.pumpWidget(_wrap(
      controller: controller,
      auth: auth,
      splash: splash,
      home: Scaffold(
        body: SingleChildScrollView(
          child: DeliveryManInfoWidget(deliveryMan: deliveryMan),
        ),
      ),
    ));
    await tester.pump();

    expect(controller.firstNameController.text, 'Sara');
    expect(controller.lastNameController.text, 'Hassan');
    expect(controller.emailController.text, 'sara@example.com');
    expect(controller.phoneController.text, '01001112223');
    expect(controller.addressController.text, 'Street 5');
    expect(controller.identityNumber.text, '29901011234567');
    expect(controller.identityType, 'Passport');
    expect(auth.calls, contains('validPassCheck::false'));
    expect(find.text('profile_image'), findsOneWidget);
    expect(find.text('(1:1)'), findsOneWidget);
    expect(find.text('first_name'), findsOneWidget);
    expect(find.text('last_name'), findsOneWidget);
    expect(find.text('email_address'), findsOneWidget);
    expect(find.text('enter_phone_number'), findsOneWidget);
    expect(find.text('address'), findsOneWidget);
    expect(find.text('Passport'), findsOneWidget);
    expect(find.text('identity_number'), findsOneWidget);
    expect(find.text('identity_image'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(6));
  });

  testWidgets('delivery man info blank form shows identity type hint',
      (tester) async {
    _useTallSurface(tester);
    final controller =
        DeliveryManController(deliveryServiceInterface: _FakeDeliveryService());
    final auth = _FakeAuth();
    final splash = _FakeSplash();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);

    await tester.pumpWidget(_wrap(
      controller: controller,
      auth: auth,
      splash: splash,
      home: const Scaffold(
        body: SingleChildScrollView(child: DeliveryManInfoWidget()),
      ),
    ));
    await tester.pump();

    expect(controller.firstNameController.text, isEmpty);
    expect(controller.identityType, isNull);
    expect(find.text('select_identity_type'), findsOneWidget);
    expect(find.text('Passport'), findsNothing);
  });

  testWidgets('delivery man info tolerates missing optional server fields',
      (tester) async {
    _useTallSurface(tester);
    final controller =
        DeliveryManController(deliveryServiceInterface: _FakeDeliveryService());
    final auth = _FakeAuth();
    final splash = _FakeSplash();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);

    await tester.pumpWidget(_wrap(
      controller: controller,
      auth: auth,
      splash: splash,
      home: Scaffold(
        body: SingleChildScrollView(
          child: DeliveryManInfoWidget(deliveryMan: DeliveryMan(id: 9)),
        ),
      ),
    ));
    await tester.pump();

    expect(find.text('profile_image'), findsOneWidget);
    expect(find.text('select_identity_type'), findsOneWidget);
    expect(controller.firstNameController.text, isEmpty);
    expect(controller.lastNameController.text, isEmpty);
    expect(controller.emailController.text, isEmpty);
    expect(controller.phoneController.text, isEmpty);
    expect(controller.addressController.text, isEmpty);
    expect(controller.identityNumber.text, isEmpty);
  });

  testWidgets('delivery man info password tab toggles password checks',
      (tester) async {
    _useTallSurface(tester);
    final controller =
        DeliveryManController(deliveryServiceInterface: _FakeDeliveryService());
    controller.phoneController.text = '01001112223';
    final auth = _FakeAuth();
    final splash = _FakeSplash();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    addTearDown(splash.dispose);

    await tester.pumpWidget(_wrap(
      controller: controller,
      auth: auth,
      splash: splash,
      home: Scaffold(
        body: SingleChildScrollView(
          child: DeliveryManInfoWidget(
            isPassword: true,
            deliveryMan: _deliveryMan(),
          ),
        ),
      ),
    ));
    await tester.pump();

    expect(find.byType(PassView), findsNothing);
    expect(find.text('+20 01001112223'), findsOneWidget);
    expect(find.byType(CustomPasswordTextFieldWidget), findsNWidgets(2));
    expect(find.text('password'), findsOneWidget);
    expect(find.text('confirm_password'), findsOneWidget);

    final passwordField = find.descendant(
      of: find.byType(CustomPasswordTextFieldWidget).at(0),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(passwordField, 'Abcd1234!');
    await tester.pump();

    expect(auth.calls, contains('showHidePass:true'));
    expect(auth.calls, contains('validPassCheck:Abcd1234!:true'));
    expect(find.byType(PassView), findsOneWidget);
    for (final key in [
      '8_or_more_character',
      '1_number',
      '1_upper_case',
      '1_lower_case',
      '1_special_character',
    ]) {
      expect(find.text(key), findsOneWidget);
    }

    await tester.enterText(passwordField, '');
    await tester.pump();
    expect(find.byType(PassView), findsNothing);
    expect(auth.calls.where((call) => call == 'showHidePass:true').length, 2);
  });

  testWidgets('top delivery man view treats a missing list as empty while idle',
      (tester) async {
    _useSurface(tester, width: 900, height: 1800);
    final provider = _TopDeliveryProvider(loading: false, manList: null);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_wrap(
      controller: provider,
      home: const Scaffold(body: TopDeliveryManViewWidget()),
    ));
    await tester.pump();

    expect(find.byType(NoDataScreen), findsOneWidget);
    expect(find.text('no_deliveryman_found'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('top delivery man view renders loading, empty and capped grid',
      (tester) async {
    _useSurface(tester, width: 900, height: 1800);
    final provider = _TopDeliveryProvider(loading: true, manList: []);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_wrap(
      controller: provider,
      home: const Scaffold(body: TopDeliveryManViewWidget(isMain: true)),
    ));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(NoDataScreen), findsNothing);
    expect(find.text('top_delivery_man'), findsOneWidget);
    expect(tester.widget<TitleRowWidget>(find.byType(TitleRowWidget)).onTap,
        isNull);

    provider.loading = false;
    provider.manList = [];
    provider.notifyListeners();
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(NoDataScreen), findsOneWidget);
    expect(find.text('no_deliveryman_found'), findsOneWidget);

    provider.manList = List.generate(
      5,
      (index) => _deliveryMan(
        id: index + 1,
        fName: 'Man',
        lName: '${index + 1}',
        address: '',
        identityNumber: '',
        identityType: '',
      ),
    );
    provider.notifyListeners();
    await tester.pump();

    expect(find.byType(NoDataScreen), findsNothing);
    expect(find.byType(TopDeliveryManWidget), findsNWidgets(4));
    expect(find.text('Man 1'), findsOneWidget);
    expect(find.text('Man 4'), findsOneWidget);
    expect(find.text('Man 5'), findsNothing);
    expect(tester.widget<TitleRowWidget>(find.byType(TitleRowWidget)).onTap,
        isNotNull);
  });

  testWidgets('top delivery man view without title lists every delivery man',
      (tester) async {
    _useSurface(tester, width: 900, height: 1800);
    final provider = _TopDeliveryProvider(
      loading: false,
      manList: List.generate(
        3,
        (index) => _deliveryMan(
          id: index + 1,
          fName: 'Courier',
          lName: '${index + 1}',
          address: '',
          identityNumber: '',
          identityType: '',
        ),
      ),
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(_wrap(
      controller: provider,
      home: const Scaffold(body: TopDeliveryManViewWidget()),
    ));
    await tester.pump();

    expect(find.byType(TitleRowWidget), findsNothing);
    expect(find.byType(TopDeliveryManWidget), findsNWidgets(3));
  });

  testWidgets('add delivery man screen shows tabs, progress and switches tabs',
      (tester) async {
    _useTallSurface(tester);
    final controller = _CapturingDeliveryManController();
    final auth = _FakeAuth();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(
      controller: controller,
      auth: auth,
      home: const AddNewDeliveryManScreen(),
    ));
    await tester.pump();

    expect(find.text('add_delivery_man'), findsOneWidget);
    expect(find.text('delivery_man_info'), findsOneWidget);
    expect(find.text('account_info'), findsOneWidget);
    expect(find.text('next'), findsOneWidget);
    expect(find.text('submit'), findsNothing);
    expect(controller.selectionTabIndex, 1);
    expect(
        tester
            .widget<LinearPercentIndicator>(
                find.byType(LinearPercentIndicator))
            .percent,
        0.5);

    await tester.tap(find.text('account_info'));
    await tester.pumpAndSettle();

    expect(controller.selectionTabIndex, 0);
    expect(
        tester
            .widget<LinearPercentIndicator>(
                find.byType(LinearPercentIndicator))
            .percent,
        0.9);
    expect(find.text('submit'), findsOneWidget);
    expect(find.text('back'), findsOneWidget);
    expect(find.text('next'), findsNothing);
    expect(find.byType(CustomPasswordTextFieldWidget), findsNWidgets(2));

    await tester.tap(find.text('delivery_man_info'));
    await tester.pumpAndSettle();

    expect(controller.selectionTabIndex, 1);
    expect(find.text('next'), findsOneWidget);
    expect(find.text('submit'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('add delivery man screen disposes its tab controller',
      (tester) async {
    _useTallSurface(tester);
    final controller = _CapturingDeliveryManController();
    final auth = _FakeAuth();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(
      controller: controller,
      auth: auth,
      home: const AddNewDeliveryManScreen(),
    ));
    await tester.pump();

    await tester.tap(find.text('account_info'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('add delivery man next validates fields in order',
      (tester) async {
    _useTallSurface(tester);
    final controller =
        _CapturingDeliveryManController(profile: pngFile);
    final auth = _FakeAuth();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(
      controller: controller,
      auth: auth,
      home: const AddNewDeliveryManScreen(),
    ));
    await tester.pump();

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(6));

    await tester.tap(find.text('next'));
    await tester.pump();
    expect(find.text('first_name_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(0), 'Ahmed');
    await tester.tap(find.text('next'));
    await tester.pump();
    expect(find.text('last_name_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(1), 'Ali');
    await tester.tap(find.text('next'));
    await tester.pump();
    expect(find.text('email_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(2), 'not-an-email');
    await tester.tap(find.text('next'));
    await tester.pump();
    expect(find.text('email_is_ot_valid'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(2), 'ahmed@example.com');
    await tester.tap(find.text('next'));
    await tester.pump();
    expect(find.text('phone_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(3), '123');
    await tester.tap(find.text('next'));
    await tester.pump();
    expect(find.text('phone_number_is_not_valid'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(3), '01001234567');
    await tester.tap(find.text('next'));
    await tester.pump();
    expect(find.text('identity_number_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(fields.at(5), '29901011234567');
    await tester.tap(find.text('next'));
    await tester.pump();
    expect(find.text('identity_image_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    expect(controller.bodies, isEmpty);
    expect(find.text('next'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('add delivery man requires a profile image when creating',
      (tester) async {
    _useTallSurface(tester);
    final controller = _CapturingDeliveryManController();
    final auth = _FakeAuth();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(
      controller: controller,
      auth: auth,
      home: const AddNewDeliveryManScreen(),
    ));
    await tester.pump();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ahmed');
    await tester.enterText(fields.at(1), 'Ali');
    await tester.enterText(fields.at(2), 'ahmed@example.com');
    await tester.enterText(fields.at(3), '01001234567');
    await tester.tap(find.text('next'));
    await tester.pump();

    expect(find.text('profile_image_is_required'), findsOneWidget);
    await _clearSnackBars(tester);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'add delivery man submits trimmed values, validates password and opens setup',
      (tester) async {
    _useTallSurface(tester);
    final controller = _CapturingDeliveryManController(
      profile: pngFile,
      identities: [pngFile],
    );
    final auth = _FakeAuth();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(
      controller: controller,
      auth: auth,
      home: const AddNewDeliveryManScreen(),
    ));
    await tester.pump();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '  Ahmed  ');
    await tester.enterText(fields.at(1), ' Ali ');
    await tester.enterText(fields.at(2), ' ahmed@example.com ');
    await tester.enterText(fields.at(3), '01001234567');
    await tester.enterText(fields.at(4), ' Street 5 ');
    await tester.enterText(fields.at(5), ' 29901011234567 ');

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Passport').last);
    await tester.pumpAndSettle();
    expect(controller.identityType, 'Passport');

    await tester.tap(find.text('next'));
    await tester.pumpAndSettle();

    expect(find.text('next'), findsNothing);
    expect(find.text('submit'), findsOneWidget);
    expect(find.text('back'), findsOneWidget);

    await tester.tap(find.text('submit'));
    await tester.pump();
    expect(find.text('password_is_required'), findsOneWidget);
    await _clearSnackBars(tester);

    final passwordField = find.descendant(
      of: find.byType(CustomPasswordTextFieldWidget).at(0),
      matching: find.byType(TextFormField),
    );
    final confirmField = find.descendant(
      of: find.byType(CustomPasswordTextFieldWidget).at(1),
      matching: find.byType(TextFormField),
    );

    await tester.enterText(passwordField, 'abcdefgh');
    await tester.enterText(confirmField, 'abcdefgh');
    await tester.tap(find.text('submit'));
    await tester.pump();
    expect(find.text('enter_valid_password'), findsOneWidget);
    await _clearSnackBars(tester);

    await tester.enterText(passwordField, 'Abcdefg1!');
    await tester.enterText(confirmField, 'Different1!');
    await tester.tap(find.text('submit'));
    await tester.pump();
    expect(find.text('password_is_mismatch'), findsOneWidget);
    await _clearSnackBars(tester);
    expect(controller.bodies, isEmpty);

    await tester.enterText(confirmField, 'Abcdefg1!');
    await tester.tap(find.text('submit'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(controller.bodies, hasLength(1));
    expect(controller.updateFlags.single, isFalse);
    final body = controller.bodies.single;
    expect(body.id, 0);
    expect(body.fName, 'Ahmed');
    expect(body.lName, 'Ali');
    expect(body.email, 'ahmed@example.com');
    expect(body.phone, '01001234567');
    expect(body.address, 'Street 5');
    expect(body.countryCode, '20');
    expect(body.identityNumber, '29901011234567');
    expect(body.identityType, 'Passport');
    expect(body.password, 'Abcdefg1!');
    expect(body.confirmPassword, 'Abcdefg1!');
    expect(find.byType(DeliveryManSetupScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('edit mode submits update payload and opens setup screen',
      (tester) async {
    _useTallSurface(tester);
    final controller = _CapturingDeliveryManController();
    final auth = _FakeAuth();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_wrap(
      controller: controller,
      auth: auth,
      home: AddNewDeliveryManScreen(deliveryMan: _deliveryMan(id: 7)),
    ));
    await tester.pump();

    expect(find.text('edit_profile'), findsOneWidget);
    expect(controller.firstNameController.text, 'Sara');

    await tester.tap(find.text('account_info'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('submit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(controller.bodies, hasLength(1));
    expect(controller.updateFlags.single, isTrue);
    final body = controller.bodies.single;
    expect(body.id, 7);
    expect(body.fName, 'Sara');
    expect(body.lName, 'Hassan');
    expect(body.email, 'sara@example.com');
    expect(body.phone, '01001112223');
    expect(body.address, 'Street 5');
    expect(body.countryCode, '20');
    expect(body.identityNumber, '29901011234567');
    expect(body.identityType, 'Passport');
    expect(body.password, '');
    expect(body.confirmPassword, '');
    expect(find.byType(DeliveryManSetupScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
