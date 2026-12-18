import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_bottom_sheet_widget.dart';
import 'package:sixvalley_vendor_app/features/menu/widgets/menu_widget.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_info.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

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
  bool shouldReload(covariant _KeyLabelsDelegate oldDelegate) => false;
}

class _FakeSplash extends Fake
    with ChangeNotifier
    implements SplashController {
  _FakeSplash(this._configModel);

  final cfg.ConfigModel? _configModel;

  @override
  cfg.ConfigModel? get configModel => _configModel;
}

class _FakeProfile extends Fake
    with ChangeNotifier
    implements ProfileController {
  _FakeProfile(this._userInfoModel);

  final ProfileInfoModel? _userInfoModel;

  @override
  ProfileInfoModel? get userInfoModel => _userInfoModel;
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;

  @override
  Locale get locale => const Locale('en');
}

Future<void> _pumpMenu(
  WidgetTester tester, {
  required cfg.ConfigModel config,
  required ProfileInfoModel profile,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final splash = _FakeSplash(config);
  final profileController = _FakeProfile(profile);
  final theme = _FakeTheme();
  final localization = _FakeLocalization();
  addTearDown(splash.dispose);
  addTearDown(profileController.dispose);
  addTearDown(theme.dispose);
  addTearDown(localization.dispose);

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ProfileController>.value(value: profileController),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<LocalizationController>.value(value: localization),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => const MenuBottomSheetWidget(),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

List<CustomBottomSheetWidget> _menuItems(WidgetTester tester) =>
    tester
        .widgetList<CustomBottomSheetWidget>(
            find.byType(CustomBottomSheetWidget))
        .toList();

cfg.ConfigModel _config({int posActive = 0, bool auction = false}) {
  final config = cfg.ConfigModel(posActive: posActive);
  config.isAuctionFeatureEnabled = auction;
  return config;
}

void main() {
  testWidgets('menu renders approved items in order and hides admin-managed entries',
      (tester) async {
    await _pumpMenu(
      tester,
      config: _config(),
      profile: ProfileInfoModel(
        posActive: 0,
        showAuctionMenuForVendor: false,
      ),
    );

    expect(tester.takeException(), isNull);
    final items = _menuItems(tester);
    expect(items.map((item) => item.title).toList(), [
      'profile',
      'my_shop',
      'add_product',
      'products',
      'phase5_spaces',
      'vendor_subscriptions',
      'promotions',
      'settings',
      'restock',
      'clearance_sale',
      'vat_management',
      'bank_info',
      'logout',
      'v - ${AppConstants.appVersion}',
    ]);
    expect(items.first.isProfile, isTrue);
    expect(items.skip(1).every((item) => !item.isProfile), isTrue);
    expect(items.every((item) => item.onTap != null), isTrue);
    expect(
        items.any((item) => item.title == 'pos' || item.title == 'auctions'),
        isFalse);
  });

  testWidgets('POS entry requires both config and account flags', (tester) async {
    await _pumpMenu(
      tester,
      config: _config(posActive: 1),
      profile: ProfileInfoModel(posActive: 1),
    );
    expect(_menuItems(tester).map((item) => item.title), contains('pos'));
    final titles = _menuItems(tester).map((item) => item.title).toList();
    expect(titles.indexOf('pos'), titles.indexOf('promotions') + 1);
    expect(titles.indexOf('pos'), titles.indexOf('settings') - 1);

    await tester.pumpWidget(const SizedBox());
    await _pumpMenu(
      tester,
      config: _config(posActive: 1),
      profile: ProfileInfoModel(posActive: 0),
    );
    expect(_menuItems(tester).map((item) => item.title), isNot(contains('pos')));

    await tester.pumpWidget(const SizedBox());
    await _pumpMenu(
      tester,
      config: _config(posActive: 0),
      profile: ProfileInfoModel(posActive: 1),
    );
    expect(_menuItems(tester).map((item) => item.title), isNot(contains('pos')));
  });

  testWidgets('auction entry shows when config or vendor flag enables it',
      (tester) async {
    await _pumpMenu(
      tester,
      config: _config(auction: true),
      profile: ProfileInfoModel(showAuctionMenuForVendor: false),
    );
    final configTitles = _menuItems(tester).map((item) => item.title).toList();
    expect(configTitles, contains('auctions'));
    expect(configTitles.indexOf('auctions'), configTitles.indexOf('vat_management') + 1);
    expect(configTitles.indexOf('auctions'), configTitles.indexOf('bank_info') - 1);

    await tester.pumpWidget(const SizedBox());
    await _pumpMenu(
      tester,
      config: _config(auction: false),
      profile: ProfileInfoModel(showAuctionMenuForVendor: true),
    );
    expect(
        _menuItems(tester).map((item) => item.title), contains('auctions'));
  });

  testWidgets('tapping the down arrow closes the menu sheet', (tester) async {
    await _pumpMenu(
      tester,
      config: _config(),
      profile: ProfileInfoModel(),
    );
    expect(find.byType(MenuBottomSheetWidget), findsOneWidget);

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(MenuBottomSheetWidget), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });
}
