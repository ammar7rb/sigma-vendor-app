import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/no_data_screen.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/refund/controllers/refund_controller.dart';
import 'package:sixvalley_vendor_app/features/refund/domain/models/refund_model.dart';
import 'package:sixvalley_vendor_app/features/refund/screens/refund_screen.dart';
import 'package:sixvalley_vendor_app/features/refund/widgets/refund_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/features/vat_management/controllers/vat_controller.dart';
import 'package:sixvalley_vendor_app/features/vat_management/domain/services/vat_service_interface.dart';
import 'package:sixvalley_vendor_app/features/vat_management/widgets/vat_filter_bottomsheet.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';

import 'seller_order_phase3_widget_test.dart' show LoadedLocale;

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash() : super(serviceInterface: _SplashService());

  final ConfigModel _config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..currencySymbolPosition = 'right';

  @override
  ConfigModel get configModel => _config;

  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);

  @override
  CurrencyList get usdCurrency =>
      CurrencyList(code: 'USD', symbol: '\$', exchangeRate: 1);
}

class _VatService extends Fake implements VatServiceInterface {}

class _ProductService extends Fake implements ProductServiceInterface {}

class _Profile extends ChangeNotifier implements ProfileController {
  @override
  int? get userId => 102;
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _Refund extends ChangeNotifier implements RefundController {
  List<RefundModel>? refunds = [];
  List<RefundModel>? pending = [];
  List<RefundModel>? approved = [];
  List<RefundModel>? denied = [];
  List<RefundModel>? done = [];
  int _index = 0;
  bool? _filterActive = false;
  final bool _loading = false;
  final List<
      ({
        String? type,
        String? startDate,
        String? endDate,
        bool isReload
      })> calls = [];

  @override
  List<RefundModel>? get refundList => refunds;

  @override
  List<RefundModel>? get pendingList => pending;

  @override
  List<RefundModel>? get approvedList => approved;

  @override
  List<RefundModel>? get deniedList => denied;

  @override
  List<RefundModel>? get doneList => done;

  @override
  int get refundTypeIndex => _index;

  @override
  bool? get isFilterActive => _filterActive;

  @override
  bool get isLoading => _loading;

  @override
  Future<void> getRefundList(BuildContext context,
      {bool isReload = false,
      String? type = 'all',
      String? startDate,
      String? endDate}) async {
    calls.add((
      type: type,
      startDate: startDate,
      endDate: endDate,
      isReload: isReload,
    ));
    notifyListeners();
  }

  @override
  void setIndex(int index) {
    _index = index;
    notifyListeners();
  }

  @override
  void setFilterActive(bool value, {bool isUpdate = true}) {
    _filterActive = value;
    if (isUpdate) {
      notifyListeners();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

RefundModel _model(int id, {String status = 'pending'}) => RefundModel(
      id: id,
      status: status,
      amount: 50,
      createdAt: '2026-01-02T10:30:00.000',
      refundReason: 'Damaged item',
      order: Order(id: 100, paymentMethod: 'cash_on_delivery'),
    );

class _Harness {
  _Harness(this.localization, this.refund, this.vat);
  final AppLocalization localization;
  final _Refund refund;
  final VatController vat;
}

Future<_Harness> _pump(
  WidgetTester tester,
  Widget screen, {
  void Function(_Refund)? setup,
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final localization = AppLocalization(const Locale('en'));
  await tester.runAsync(localization.load);
  final splash = _Splash();
  final theme = ThemeController(sharedPreferences: null);
  final localizationController =
      LocalizationController(sharedPreferences: prefs);
  final vat = VatController(vatServiceInterface: _VatService());
  final refund = _Refund();
  setup?.call(refund);
  final productController =
      ProductController(productServiceInterface: _ProductService());
  final profile = _Profile();
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  addTearDown(localizationController.dispose);
  addTearDown(vat.dispose);
  addTearDown(refund.dispose);
  addTearDown(productController.dispose);
  addTearDown(profile.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<LocalizationController>.value(
          value: localizationController),
      ChangeNotifierProvider<VatController>.value(value: vat),
      ChangeNotifierProvider<RefundController>.value(value: refund),
      ChangeNotifierProvider<ProductController>.value(value: productController),
      ChangeNotifierProvider<ProfileController>.value(value: profile),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: light,
      locale: const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: [
        LoadedLocale(localization),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: screen,
    ),
  ));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return _Harness(localization, refund, vat);
}

void main() {
  testWidgets('initState resets filters and loads refunds with shimmer',
      (tester) async {
    final harness = await _pump(
      tester,
      const RefundScreen(fromNotification: false),
      setup: (refund) {
        refund.pending = null;
      },
      settle: false,
    );
    expect(tester.takeException(), isNull);
    expect(harness.vat.startDate, isNull);
    expect(harness.vat.endDate, isNull);
    expect(harness.vat.isFilterActive, isFalse);
    expect(harness.refund.calls.length, 1);
    expect(harness.refund.calls.single.isReload, isTrue);
    expect(harness.refund.calls.single.type, 'all');
    expect(find.byType(OrderShimmer), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('refund type buttons switch between the filtered lists',
      (tester) async {
    final harness = await _pump(
      tester,
      const RefundScreen(fromNotification: false),
      setup: (refund) {
        refund.refunds = [_model(1, status: 'pending')];
        refund.pending = [_model(2, status: 'pending')];
        refund.approved = [_model(3, status: 'approved')];
        refund.denied = [_model(4, status: 'rejected')];
        refund.done = [_model(5, status: 'refunded')];
      },
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(RefundWidget), findsOneWidget);
    expect(
        tester.widget<RefundWidget>(find.byType(RefundWidget)).refundModel!.id,
        1);

    final buttons = find.byType(RefundTypeButton);
    expect(buttons, findsNWidgets(5));
    for (var index = 0; index < 5; index++) {
      await tester.tap(buttons.at(index));
      await tester.pump();
      expect(harness.refund.refundTypeIndex, index);
      expect(
          tester
              .widget<RefundWidget>(find.byType(RefundWidget))
              .refundModel!
              .id,
          index + 1);
    }
    expect(find.byType(RefundTypeButton), findsNWidgets(5));
  });

  testWidgets('empty list shows the no-refund screen', (tester) async {
    final harness = await _pump(
      tester,
      const RefundScreen(fromNotification: false),
      setup: (refund) {
        refund.refunds = [];
        refund.pending = [];
        refund.approved = [];
        refund.denied = [];
        refund.done = [];
      },
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(NoDataScreen), findsOneWidget);
    expect(
        find.text(
            harness.localization.translate('no_refund_request_found')!),
        findsOneWidget);
    expect(find.byType(RefundWidget), findsNothing);
  });

  testWidgets('time filter menu selects presets and opens the custom sheet',
      (tester) async {
    final harness = await _pump(
      tester,
      const RefundScreen(fromNotification: false),
    );
    final tr = harness.localization.translate;
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    for (final key in [
      'all_time',
      'today',
      'this_week',
      'this_month',
      'custom_date',
    ]) {
      expect(find.text(tr(key)!), findsOneWidget, reason: key);
    }
    await tester.tap(find.text(tr('today')!));
    await tester.pumpAndSettle();
    expect(harness.refund.calls.last.type, 'today');
    expect(harness.refund.calls.last.isReload, isTrue);
    expect(harness.refund.isFilterActive, isTrue);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('this_week')!));
    await tester.pumpAndSettle();
    expect(harness.refund.calls.last.type, 'this_week');

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('this_month')!));
    await tester.pumpAndSettle();
    expect(harness.refund.calls.last.type, 'this_month');

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('all_time')!));
    await tester.pumpAndSettle();
    expect(harness.refund.calls.last.type, 'all');

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('custom_date')!));
    await tester.pumpAndSettle();
    expect(find.byType(VatFilterBottomSheet), findsOneWidget);
  });

  testWidgets('PopScope protects the notification route', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final localization = AppLocalization(const Locale('en'));
    await tester.runAsync(localization.load);
    final splash = _Splash();
    final theme = ThemeController(sharedPreferences: null);
    final localizationController =
        LocalizationController(sharedPreferences: prefs);
    final vat = VatController(vatServiceInterface: _VatService());
    final refund = _Refund();
    final productController =
        ProductController(productServiceInterface: _ProductService());
    final profile = _Profile();
    addTearDown(splash.dispose);
    addTearDown(theme.dispose);
    addTearDown(localizationController.dispose);
    addTearDown(vat.dispose);
    addTearDown(refund.dispose);
    addTearDown(productController.dispose);
    addTearDown(profile.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
        ChangeNotifierProvider<LocalizationController>.value(
            value: localizationController),
        ChangeNotifierProvider<VatController>.value(value: vat),
        ChangeNotifierProvider<RefundController>.value(value: refund),
        ChangeNotifierProvider<ProductController>.value(value: productController),
        ChangeNotifierProvider<ProfileController>.value(value: profile),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        theme: light,
        locale: const Locale('en'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          LoadedLocale(localization),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Scaffold(body: Text('home')),
      ),
    ));
    await tester.pumpAndSettle();

    final popScopeFinder =
        find.byWidgetPredicate((widget) => widget is PopScope);
    navigatorKey.currentState!.push(MaterialPageRoute(
        builder: (_) => const RefundScreen(
            fromNotification: false, isBacButtonExist: true)));
    await tester.pumpAndSettle();
    expect((tester.widget(popScopeFinder) as PopScope).canPop, isTrue);
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();

    navigatorKey.currentState!.push(MaterialPageRoute(
        builder: (_) => const RefundScreen(
            fromNotification: true, isBacButtonExist: true)));
    await tester.pumpAndSettle();
    expect((tester.widget(popScopeFinder) as PopScope).canPop, isFalse);
  });
}
