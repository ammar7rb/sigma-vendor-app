import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/di_container.dart' as di;
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_body.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_info.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/services/profice_service_interface.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/seller_profile_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/screens/vendor_inbox_screen.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/domain/services/wallet_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart'
    show FinanceSplashFake, LoadedLocale;
import 'vendor_finance_widget_test.dart' show FinanceApiFixture;

class _NoopProfileService implements ProfileServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _NoopWalletService implements WalletServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Profile extends ProfileController {
  _Profile(this.model) : super(profileServiceInterface: _NoopProfileService());
  ProfileInfoModel? model;
  int infoCalls = 0;

  @override
  ProfileInfoModel? get userInfoModel => model;

  @override
  Future<ResponseModel> getSellerInfo() async {
    infoCalls++;
    return ResponseModel(true, 'ok');
  }

  @override
  Future<void> updateUserInfo(ProfileInfoModel updateUserModel,
      ProfileBody seller, dynamic file, String token, String password) async {}
}

class _Wallet extends WalletController {
  _Wallet(this.overview) : super(walletServiceInterface: _NoopWalletService());
  final Map<String, dynamic>? overview;
  int overviewCalls = 0;

  @override
  Map<String, dynamic>? get dashboardOverview => overview;

  @override
  Future<void> getSellerDashboardOverview() async {
    overviewCalls++;
  }
}

ProfileInfoModel _seller() => ProfileInfoModel(
      id: 3,
      fName: 'Mona',
      lName: 'Ali',
      email: 'mona@example.com',
      productCount: 7,
      ordersCount: 4,
    );

Future<void> _pump(
  WidgetTester tester, {
  required ProfileController profile,
  required WalletController wallet,
  Size size = const Size(800, 1400),
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final locale = AppLocalization(const Locale('ar'));
  await tester.runAsync(locale.load);
  final splash = FinanceSplashFake();
  final theme = ThemeController(sharedPreferences: null);
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<ProfileController>.value(value: profile),
      ChangeNotifierProvider<WalletController>.value(value: wallet),
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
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
      home: const SellerProfileScreen(),
    ),
  ));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  tearDown(() => VendorWorkspace.instance.stop());

  testWidgets('missing seller shows a spinner and still loads the overview',
      (tester) async {
    final profile = _Profile(null);
    final wallet = _Wallet(null);
    addTearDown(profile.dispose);
    addTearDown(wallet.dispose);
    await _pump(tester, profile: profile, wallet: wallet, settle: false);
    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(profile.infoCalls, 1);
    expect(wallet.overviewCalls, 1);
  });

  testWidgets('profile renders seller identity, actions and summary cards',
      (tester) async {
    final profile = _Profile(_seller());
    final wallet = _Wallet({
      'balances': {'available': 250},
      'products': {'total': 12},
    });
    addTearDown(profile.dispose);
    addTearDown(wallet.dispose);
    await _pump(tester, profile: profile, wallet: wallet);

    expect(tester.takeException(), isNull);
    expect(find.text('Mona Ali'), findsOneWidget);
    expect(find.text('mona@example.com'), findsOneWidget);
    expect(find.text('تحرير الملف الشخصي'), findsOneWidget);
    expect(find.text('الحساب والملف الشخصي'), findsOneWidget);
    expect(find.text('رسائل الإدارة'), findsOneWidget);
    expect(find.text('الإشعارات'), findsOneWidget);
    expect(find.text('ملخص الحساب'), findsOneWidget);
    expect(find.text('منتجات'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('الطلبات'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('الرصيد المستحق'), findsOneWidget);
    expect(find.text('250.00ج.م'), findsOneWidget);
    expect(find.text('معلومات البنك'), findsOneWidget);
    expect(find.text('إعدادات'), findsOneWidget);
    expect(profile.infoCalls, 0);
    expect(wallet.overviewCalls, 1);
    final grid = tester.widget<GridView>(find.byType(GridView));
    expect(
        (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount,
        4);
  });

  testWidgets('narrow screens use two columns and fall back to seller counts',
      (tester) async {
    final profile = _Profile(_seller());
    final wallet = _Wallet(null);
    addTearDown(profile.dispose);
    addTearDown(wallet.dispose);
    await _pump(tester,
        profile: profile, wallet: wallet, size: const Size(360, 1600));

    expect(tester.takeException(), isNull);
    final grid = tester.widget<GridView>(find.byType(GridView));
    expect(
        (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount,
        2);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('0.00ج.م'), findsOneWidget);
  });

  testWidgets('pull to refresh reloads seller and overview', (tester) async {
    final profile = _Profile(_seller());
    final wallet = _Wallet({'balances': {'available': 1}});
    addTearDown(profile.dispose);
    addTearDown(wallet.dispose);
    await _pump(tester, profile: profile, wallet: wallet);
    final refresh =
        tester.widget<RefreshIndicator>(find.byType(RefreshIndicator));
    await refresh.onRefresh();
    expect(profile.infoCalls, 1);
    expect(wallet.overviewCalls, 2);
  });

  testWidgets('administration messages action opens the messages inbox',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    di.sl.registerSingleton<DioClient>(
        FinanceApiFixture(await SharedPreferences.getInstance()));
    addTearDown(() => di.sl.unregister<DioClient>());
    final profile = _Profile(_seller());
    final wallet = _Wallet(null);
    addTearDown(profile.dispose);
    addTearDown(wallet.dispose);
    await _pump(tester, profile: profile, wallet: wallet);
    await tester.tap(find.text('رسائل الإدارة'));
    await tester.pumpAndSettle();
    expect(find.byType(VendorInboxScreen), findsOneWidget);
    expect(
        tester
            .widget<VendorInboxScreen>(find.byType(VendorInboxScreen))
            .messages,
        isTrue);
  });
}
