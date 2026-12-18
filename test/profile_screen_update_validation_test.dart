import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/textfeild/custom_text_feild_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixvalley_vendor_app/features/bank_info/controllers/bank_info_controller.dart';
import 'package:sixvalley_vendor_app/features/bank_info/domain/services/bank_info_service_interface.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_body.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_info.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/services/profice_service_interface.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/profile_screen.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _NoopProfileService implements ProfileServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _NoopAuthService implements AuthServiceInterface {
  @override
  String getUserToken() => 'token-123';

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _NoopBankService implements BankInfoServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Profile extends ProfileController {
  _Profile(this.model) : super(profileServiceInterface: _NoopProfileService());
  ProfileInfoModel? model;
  int updates = 0;
  ProfileInfoModel? sentModel;
  ProfileBody? sentBody;
  File? sentFile;
  String? sentToken;
  String? sentPassword;

  @override
  ProfileInfoModel? get userInfoModel => model;

  @override
  Future<ResponseModel> getSellerInfo() async => ResponseModel(true, 'ok');

  @override
  Future<void> updateUserInfo(ProfileInfoModel updateUserModel,
      ProfileBody seller, File? file, String token, String password) async {
    updates++;
    sentModel = updateUserModel;
    sentBody = seller;
    sentFile = file;
    sentToken = token;
    sentPassword = password;
    model = updateUserModel;
  }
}

class _BankInfo extends BankInfoController {
  _BankInfo(this.info) : super(bankInfoServiceInterface: _NoopBankService());
  final ProfileInfoModel? info;

  @override
  ProfileInfoModel? get bankInfo => info;
}

ProfileInfoModel _seller() => ProfileInfoModel(
      id: 7,
      fName: 'Ali',
      lName: 'Hassan',
      phone: '+201012345678',
      email: 'ali@example.com',
      image: 'avatar.png',
    );

class _Host {
  late final _Profile profile;
  late final AuthController auth;
  late final _BankInfo bank;
  late final ThemeController theme;

  _Host() {
    profile = _Profile(_seller());
    auth = AuthController(authServiceInterface: _NoopAuthService());
    bank = _BankInfo(ProfileInfoModel(
        bankName: 'Bank',
        branch: 'Branch',
        holderName: 'Holder',
        accountNo: 'ACC-1'));
    theme = ThemeController(sharedPreferences: null);
  }

  void dispose() {
    profile.dispose();
    auth.dispose();
    bank.dispose();
    theme.dispose();
  }
}

Finder _customField({String? label, String? hint}) =>
    find.byWidgetPredicate((widget) {
      if (widget is! CustomTextFieldWidget) return false;
      if (label != null && widget.labelText != label) return false;
      if (hint != null && widget.hintText != hint) return false;
      return label != null || hint != null;
    });

Finder _formField({String? label, String? hint}) => find.descendant(
    of: _customField(label: label, hint: hint),
    matching: find.byType(TextFormField));

String _fieldText(WidgetTester tester, {String? label, String? hint}) {
  final field = tester.widget<TextFormField>(
      _formField(label: label, hint: hint).first);
  return field.controller!.text;
}

Future<void> _pump(WidgetTester tester, _Host host) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final locale = AppLocalization(const Locale('ar'));
  await tester.runAsync(locale.load);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<ProfileController>.value(value: host.profile),
      ChangeNotifierProvider<AuthController>.value(value: host.auth),
      ChangeNotifierProvider<BankInfoController>.value(value: host.bank),
      ChangeNotifierProvider<ThemeController>.value(value: host.theme),
    ],
    child: MaterialApp(
      theme: light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: [
        LoadedLocale(locale),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const ProfileScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _clearSnackBars(WidgetTester tester) async {
  final scaffolds = find.byType(Scaffold);
  ScaffoldMessenger.of(tester.element(scaffolds.first)).clearSnackBars();
  await tester.pump();
}

Future<void> _tapUpdate(WidgetTester tester) async {
  await tester.tap(find.text('تحديث الملف الشخصي'));
  await tester.pump();
}

Future<void> _enter(WidgetTester tester,
    {String? label, String? hint, required String text}) async {
  await tester.enterText(_formField(label: label, hint: hint), text);
  await tester.pump();
}

void main() {
  testWidgets('profile fields prefill from the seller account', (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    expect(tester.takeException(), isNull);
    expect(_fieldText(tester, label: 'الاسم الأول'), 'Ali');
    expect(_fieldText(tester, label: 'اسم العائلة'), 'Hassan');
    expect(_fieldText(tester, hint: 'على سبيل المثال: 01xxxxxxxxx'),
        '1012345678');
    expect(find.text('تحديث الملف الشخصي'), findsOneWidget);
  });

  testWidgets('unchanged data asks the seller to change something',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    await _tapUpdate(tester);
    expect(find.text('غيّر أحد البيانات قبل الحفظ'), findsOneWidget);
    expect(host.profile.updates, 0);
    await _clearSnackBars(tester);
  });

  testWidgets('equivalent phone formatting is not treated as a change',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    await _enter(tester,
        hint: 'على سبيل المثال: 01xxxxxxxxx', text: '01012345678');
    await _tapUpdate(tester);
    expect(find.text('غيّر أحد البيانات قبل الحفظ'), findsOneWidget);
    expect(host.profile.updates, 0);
    await _clearSnackBars(tester);
  });

  testWidgets('missing first name shows the name warning', (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    await _enter(tester, label: 'الاسم الأول', text: '');
    await _tapUpdate(tester);
    expect(find.text('أدخل الاسم'), findsOneWidget);
    expect(host.profile.updates, 0);
    await _clearSnackBars(tester);
  });

  testWidgets('missing last name shows the name warning', (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    await _enter(tester, label: 'اسم العائلة', text: '');
    await _tapUpdate(tester);
    expect(find.text('أدخل الاسم الأخير'), findsOneWidget);
    expect(host.profile.updates, 0);
    await _clearSnackBars(tester);
  });

  testWidgets('missing phone shows the phone warning', (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    await _enter(tester, label: 'الاسم الأول', text: 'Omar');
    await _enter(tester, hint: 'على سبيل المثال: 01xxxxxxxxx', text: '');
    await _tapUpdate(tester);
    expect(find.text('أدخل رقم الهاتف'), findsOneWidget);
    expect(host.profile.updates, 0);
    await _clearSnackBars(tester);
  });

  testWidgets('invalid phone format shows the validation warning',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    await _enter(tester, label: 'الاسم الأول', text: 'Omar');
    await _enter(tester,
        hint: 'على سبيل المثال: 01xxxxxxxxx', text: '12345');
    await _tapUpdate(tester);
    expect(find.text('أدخل رقم هاتف صالحًا'), findsOneWidget);
    expect(host.profile.updates, 0);
    await _clearSnackBars(tester);
  });

  testWidgets('short password shows the minimum length warning',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    await _enter(tester, label: 'الاسم الأول', text: 'Omar');
    await _enter(tester, hint: 'كلمة المرور', text: 'abc');
    await _enter(tester, hint: 'تأكيد كلمة المرور', text: 'abc');
    await _tapUpdate(tester);
    expect(find.text('يجب أن تكون كلمة المرور مكونة من 6 أحرف على الأقل'),
        findsOneWidget);
    expect(host.profile.updates, 0);
    await _clearSnackBars(tester);
  });

  testWidgets('mismatched password confirmation is rejected', (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    await _enter(tester, label: 'الاسم الأول', text: 'Omar');
    await _enter(tester, hint: 'كلمة المرور', text: 'Abcdef1!');
    await _enter(tester, hint: 'تأكيد كلمة المرور', text: 'Abcdef1?');
    await _tapUpdate(tester);
    expect(find.text('كلمة المرور غير متطابقة'), findsOneWidget);
    expect(host.profile.updates, 0);
    await _clearSnackBars(tester);
  });

  testWidgets('password that fails the auth policy is rejected',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    await _enter(tester, label: 'الاسم الأول', text: 'Omar');
    await _enter(tester, hint: 'كلمة المرور', text: 'abcdef');
    await _enter(tester, hint: 'تأكيد كلمة المرور', text: 'abcdef');
    expect(host.auth.isPasswordValid(), isFalse);
    await _tapUpdate(tester);
    expect(find.text('أدخل كلمة مرور صالحة'), findsOneWidget);
    expect(host.profile.updates, 0);
    await _clearSnackBars(tester);
  });

  testWidgets('valid update sends the raw fields, phone dial code and bank info',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await _pump(tester, host);
    await _enter(tester, label: 'الاسم الأول', text: ' Omar ');
    await _enter(tester, label: 'اسم العائلة', text: ' Hassan ');
    await _enter(tester,
        hint: 'على سبيل المثال: 01xxxxxxxxx', text: '01012345679');
    await _enter(tester, hint: 'كلمة المرور', text: 'Abcdef1!');
    await _enter(tester, hint: 'تأكيد كلمة المرور', text: 'Abcdef1!');
    expect(host.auth.isPasswordValid(), isTrue);
    await _tapUpdate(tester);
    await tester.pump();

    expect(host.profile.updates, 1);
    final model = host.profile.sentModel!;
    expect(model.fName, ' Omar ');
    expect(model.lName, ' Hassan ');
    expect(model.phone, '+201012345679');
    expect(host.profile.sentToken, 'token-123');
    expect(host.profile.sentPassword, 'Abcdef1!');
    expect(host.profile.sentFile, isNull);
    final body = host.profile.sentBody!;
    expect(body.sMethod, '_put');
    expect(body.fName, ' Omar ');
    expect(body.lName, ' Hassan ');
    expect(body.image, 'avatar.png');
    expect(body.bankName, 'Bank');
    expect(body.branch, 'Branch');
    expect(body.holderName, 'Holder');
    expect(body.accountNo, 'ACC-1');
  });
}
