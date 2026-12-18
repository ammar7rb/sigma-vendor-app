import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sixvalley_vendor_app/features/bank_info/controllers/bank_info_controller.dart';
import 'package:sixvalley_vendor_app/features/bank_info/domain/services/bank_info_service_interface.dart';
import 'package:sixvalley_vendor_app/features/home/widgets/empty_earning_state_widget.dart';
import 'package:sixvalley_vendor_app/features/home/widgets/transaction_chart_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/theme/light_theme.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import 'seller_order_phase3_widget_test.dart'
    show FinanceSplashFake, LoadedLocale;

class _ChartSplash extends FinanceSplashFake {
  @override
  CurrencyList get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'ج.م', exchangeRate: 2.5);

  @override
  CurrencyList get usdCurrency =>
      CurrencyList(code: 'USD', symbol: r'$', exchangeRate: 1);
}

class _NoopBankService implements BankInfoServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _ChartBankController extends BankInfoController {
  _ChartBankController({
    this.limValue = 0,
    this.commissionValues,
    this.earnValues,
    this.filterIndex = 0,
  }) : super(bankInfoServiceInterface: _NoopBankService());

  final double limValue;
  final List<double?>? commissionValues;
  final List<double?>? earnValues;
  final int filterIndex;
  final List<String> calls = [];

  @override
  double get lim => limValue;

  @override
  List<double?>? get userCommissions => commissionValues;

  @override
  List<double?>? get userEarnings => earnValues;

  @override
  int get revenueFilterTypeIndex => filterIndex;

  @override
  void setRevenueFilterName(
      BuildContext context, String? filterName, bool notify) {
    calls.add('name:$filterName:$notify');
  }

  @override
  void setRevenueFilterType(int index, bool notify) {
    calls.add('type:$index:$notify');
  }
}

void main() {
  Future<void> pump(
    WidgetTester tester,
    BankInfoController bank, {
    Widget? home,
  }) async {
    final locale = AppLocalization(const Locale('ar'));
    await tester.runAsync(locale.load);
    final splash = _ChartSplash();
    final theme = ThemeController(sharedPreferences: null);
    addTearDown(splash.dispose);
    addTearDown(theme.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<ThemeController>.value(value: theme),
        ChangeNotifierProvider<BankInfoController>.value(value: bank),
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
        home: Scaffold(body: home ?? const TransactionChart()),
      ),
    ));
    await tester.pumpAndSettle();
  }

  List<ChartData> seriesData(WidgetTester tester, int index) {
    final chart = tester.widget<SfCartesianChart>(find.byType(SfCartesianChart));
    final series = chart.series
        .whereType<SplineSeries<ChartData, String>>()
        .toList()[index];
    return series.dataSource!.toList();
  }

  testWidgets('retries-free empty statistics shows the empty illustration',
      (tester) async {
    final bank = _ChartBankController();
    addTearDown(bank.dispose);
    await pump(tester, bank);

    expect(tester.takeException(), isNull);
    expect(find.byType(EmptyEarningStateWidget), findsOneWidget);
    expect(find.text('لا توجد إحصائيات تم إنشاؤها بعد'), findsOneWidget);
    expect(find.byType(SfCartesianChart), findsNothing);
    final aspect = tester.widget<AspectRatio>(find.byType(AspectRatio).first);
    expect(aspect.aspectRatio, 1.3);
    expect(find.text('إحصائيات الكسب'), findsOneWidget);
    expect(find.text('الأرباح'), findsOneWidget);
    expect(find.text('العمولة المدفوعة'), findsOneWidget);
  });

  testWidgets('weekly series converts values and uses weekday labels',
      (tester) async {
    final bank = _ChartBankController(
      limValue: 10,
      commissionValues: [1, 2, 3],
      earnValues: [10, 20, 30],
    );
    addTearDown(bank.dispose);
    await pump(tester, bank);

    expect(tester.takeException(), isNull);
    expect(find.byType(EmptyEarningStateWidget), findsNothing);
    expect(find.byType(SfCartesianChart), findsOneWidget);
    final aspect = tester.widget<AspectRatio>(find.byType(AspectRatio).first);
    expect(aspect.aspectRatio, 1);
    final income = seriesData(tester, 0);
    final expanse = seriesData(tester, 1);
    expect(income.map((e) => e.x).toList(), ['', 'Sun', 'Mon']);
    expect(income.map((e) => e.y).toList(), [2.5, 5.0, 7.5]);
    expect(expanse.map((e) => e.x).toList(), ['', 'Sun', 'Mon']);
    expect(expanse.map((e) => e.y).toList(), [25.0, 50.0, 75.0]);
    final chart = tester.widget<SfCartesianChart>(find.byType(SfCartesianChart));
    final series = chart.series
        .whereType<SplineSeries<ChartData, String>>()
        .toList();
    expect(series[0].name, 'الأرباح');
    expect(series[1].name, 'العمولة المدفوعة');
    expect(series[0].color, const Color(0xFFF4BE37).withValues(alpha: .5));
    expect(series[1].color, const Color(0xFF1455AC));
  });

  testWidgets('monthly and indexed series select their labels by length',
      (tester) async {
    final monthly = _ChartBankController(
      limValue: 10,
      commissionValues: List<double>.generate(10, (i) => i.toDouble()),
      earnValues: List<double>.generate(10, (i) => i.toDouble()),
    );
    addTearDown(monthly.dispose);
    await pump(tester, monthly);
    expect(seriesData(tester, 0).map((e) => e.x).toList(),
        ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'June', 'July', 'Aug', 'Sep']);
    expect(seriesData(tester, 1).last.y, closeTo(9 * 2.5, .001));

    final yearly = _ChartBankController(
      limValue: 10,
      commissionValues: List<double>.generate(16, (i) => 1),
      earnValues: List<double>.generate(16, (i) => 1),
    );
    addTearDown(yearly.dispose);
    await pump(tester, yearly);
    expect(seriesData(tester, 0).map((e) => e.x).toList(),
        [for (var i = 0; i < 16; i++) '$i']);
  });

  testWidgets('filter dropdown reflects the index and applies the selection',
      (tester) async {
    final bank = _ChartBankController(
      limValue: 5,
      commissionValues: [1, 2],
      earnValues: [2, 3],
    );
    addTearDown(bank.dispose);
    await pump(tester, bank);
    var dropdown =
        tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>));
    expect(dropdown.value, 'this_year');

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('هذا الشهر').last);
    await tester.pumpAndSettle();
    expect(bank.calls, ['name:this_month:true', 'type:1:true']);

    dropdown = tester
        .widget<DropdownButton<String>>(find.byType(DropdownButton<String>));
    expect(dropdown.items!.map((item) => item.value).toList(),
        ['this_year', 'this_month', 'this_week']);

    final weekly = _ChartBankController(
      limValue: 5,
      commissionValues: [1],
      earnValues: [1],
      filterIndex: 2,
    );
    addTearDown(weekly.dispose);
    await pump(tester, weekly);
    expect(
        tester
            .widget<DropdownButton<String>>(
                find.byType(DropdownButton<String>))
            .value,
        'this_week');
  });

  testWidgets('shimmer placeholder builds without overflowing', (tester) async {
    final bank = _ChartBankController();
    addTearDown(bank.dispose);
    final locale = AppLocalization(const Locale('ar'));
    await tester.runAsync(locale.load);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: _ChartSplash()),
        ChangeNotifierProvider<ThemeController>.value(
            value: ThemeController(sharedPreferences: null)),
      ],
      child: MaterialApp(
        theme: light,
        locale: const Locale('ar'),
        localizationsDelegates: [
          LoadedLocale(locale),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Scaffold(
            body: SizedBox(
                height: 500, child: EarningStatisticsShimmer(isDarkMode: false))),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    expect(find.byType(Shimmer), findsOneWidget);
  });
}
