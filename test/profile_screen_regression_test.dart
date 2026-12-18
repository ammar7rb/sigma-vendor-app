import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart'
    show FinanceSplashFake, LoadedLocale;

class _NoopProfileService implements ProfileServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _NoopAuthService implements AuthServiceInterface {
  @override
  String getUserToken() => 'token';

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
  final ProfileInfoModel? model;

  @override
  ProfileInfoModel? get userInfoModel => model;

  @override
  Future<ResponseModel> getSellerInfo() async => ResponseModel(true, 'ok');

  @override
  Future<void> updateUserInfo(ProfileInfoModel updateUserModel,
      ProfileBody seller, dynamic file, String token, String password) async {}
}

class _BankInfo extends BankInfoController {
  _BankInfo() : super(bankInfoServiceInterface: _NoopBankService());
  @override
  ProfileInfoModel? get bankInfo => ProfileInfoModel();
}

class _Host {
  late final _Profile profile;
  late final AuthController auth;
  late final BankInfoController bank;
  late final ThemeController theme;
  late final FinanceSplashFake splash;
  late final AppLocalization locale;

  _Host() {
    profile = _Profile(ProfileInfoModel(
      id: 7,
      fName: 'Ali',
      lName: 'Hassan',
      phone: '+201012345678',
      email: 'ali@example.com',
    ));
    auth = AuthController(authServiceInterface: _NoopAuthService());
    bank = _BankInfo();
    theme = ThemeController(sharedPreferences: null);
    splash = FinanceSplashFake();
    locale = AppLocalization(const Locale('ar'));
  }

  Future<void> load() async {
    await locale.load();
  }

  Widget app(Widget home) => MultiProvider(
        providers: [
          ChangeNotifierProvider<ProfileController>.value(value: profile),
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<BankInfoController>.value(value: bank),
          ChangeNotifierProvider<ThemeController>.value(value: theme),
          ChangeNotifierProvider<SplashController>.value(value: splash),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          theme: light,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: [
            LoadedLocale(locale),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: home,
        ),
      );

  void dispose() {
    profile.dispose();
    auth.dispose();
    bank.dispose();
    theme.dispose();
    splash.dispose();
  }
}

void main() {
  testWidgets('profile controllers and focus nodes are disposed on unmount',
      (tester) async {
    final host = _Host();
    addTearDown(host.dispose);
    await tester.runAsync(host.load);
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host.app(const ProfileScreen()));
    await tester.pumpAndSettle();

    final fields = tester
        .widgetList<CustomTextFieldWidget>(find.byType(CustomTextFieldWidget))
        .toList();
    final controllers = fields
        .map((field) => field.controller)
        .whereType<TextEditingController>()
        .toList();
    final focusNodes =
        fields.map((field) => field.focusNode).whereType<FocusNode>().toList();
    expect(controllers, hasLength(5));
    expect(focusNodes, hasLength(5));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    for (final controller in controllers) {
      expect(() => controller.addListener(() {}),
          throwsA(isA<FlutterError>()));
    }
    for (final focusNode in focusNodes) {
      expect(() => focusNode.addListener(() {}),
          throwsA(isA<FlutterError>()));
    }
  });

  testWidgets('picking a photo after the profile screen is disposed is ignored',
      (tester) async {
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    final picker = Completer<String?>();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      expect(call.method, 'pickImage');
      return picker.future;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final dir = Directory.systemTemp.createTempSync('sigma_profile_pick_');
    final file = File('${dir.path}/avatar.png')
      ..writeAsBytesSync(base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='));
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    final host = _Host();
    addTearDown(host.dispose);
    await tester.runAsync(host.load);
    await tester.pumpWidget(host.app(const ProfileScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.camera_alt_outlined));
    await tester.pump();
    // Leave the navigation tree alive but remove the profile screen.
    await tester.pumpWidget(host.app(const SizedBox()));
    await tester.pump();

    await tester.runAsync(() async {
      picker.complete(file.path);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });
}
