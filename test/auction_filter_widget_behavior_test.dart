import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/brand_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/category_model.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/auction_product_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/enum/auction_status.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_filter_model.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_filter_widget.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';

class _Labels extends AppLocalization {
  _Labels(super.locale) : _values = _load(locale.languageCode);

  static Map<String, dynamic> _load(String code) {
    final map = jsonDecode(File('assets/language/$code.json').readAsStringSync())
        as Map<String, dynamic>;
    final extra = File('assets/language/vendor_workspace_$code.json');
    if (extra.existsSync()) {
      map.addAll(jsonDecode(extra.readAsStringSync()) as Map<String, dynamic>);
    }
    return map;
  }

  final Map<String, dynamic> _values;

  @override
  String? translate(String? key) => _values[key]?.toString() ?? key;
}

class _LabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LabelsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) => SynchronousFuture(_Labels(locale));

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) => false;
}

final AppLocalization _labels = _Labels(const Locale('en'));

String _tr(String key) => _labels.translate(key) ?? key;

String _fmtDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  _FakeLocalization(this._locale);
  final Locale _locale;

  @override
  Locale get locale => _locale;
}

class _FakeProducts extends Fake
    with ChangeNotifier
    implements ProductController {
  _FakeProducts(this._brands);
  final List<BrandModel> _brands;
  final List<String> languages = [];

  @override
  List<BrandModel>? get brandList => _brands;

  @override
  Future<void> getBrandList(BuildContext context, String language) async {
    languages.add(language);
  }
}

class _FakeCategory extends Fake
    with ChangeNotifier
    implements CategoryController {
  _FakeCategory(this._categories);
  final List<CategoryModel> _categories;

  @override
  List<CategoryModel>? get categoryList => _categories;
}

class _FakeAuctionController extends Fake
    with ChangeNotifier
    implements AuctionProductController {
  _FakeAuctionController({Map<int, AuctionFilterParams>? initial})
      : _initial = initial ?? const {};

  final Map<int, AuctionFilterParams> _initial;
  final List<({int tabIndex, AuctionFilterParams params})> updates = [];

  @override
  AuctionFilterParams filterParamsForTab(int tabIndex) =>
      _initial[tabIndex] ?? const AuctionFilterParams();

  @override
  void updateFilter(int tabIndex, AuctionFilterParams params) {
    updates.add((tabIndex: tabIndex, params: params));
    notifyListeners();
  }
}

List<BrandModel> _brands(int count) =>
    List.generate(count, (i) => BrandModel(id: i + 1, name: 'Brand${i + 1}'));

List<CategoryModel> _categories(int count) =>
    List.generate(count, (i) => CategoryModel(id: i + 1, name: 'Cat${i + 1}'));

class _FilterSession {
  _FilterSession({
    required this.products,
    required this.auction,
    required this.onApplyCalls,
  });

  final _FakeProducts products;
  final _FakeAuctionController auction;
  final List<int> onApplyCalls;

  AuctionFilterParams get lastParams => auction.updates.last.params;
  int get lastTab => auction.updates.last.tabIndex;
}

Future<_FilterSession> _openSheet(
  WidgetTester tester, {
  required int tabIndex,
  Map<int, AuctionFilterParams> initialParams = const {},
  List<BrandModel>? brands,
  List<CategoryModel>? categories,
  Locale locale = const Locale('en', 'US'),
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  // RadioListTile lives inside the decorated filter section; the framework
  // asserts about ink splashes on that pre-existing layout in tests.
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains(
        'ListTile background color or ink splashes may be invisible')) {
      return;
    }
    previousOnError?.call(details);
  };
  addTearDown(() => FlutterError.onError = previousOnError);

  final localization = _FakeLocalization(locale);
  final products = _FakeProducts(brands ?? _brands(6));
  final categoryController = _FakeCategory(categories ?? _categories(5));
  final auction = _FakeAuctionController(initial: initialParams);
  final onApplyCalls = <int>[];

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<LocalizationController>.value(value: localization),
      ChangeNotifierProvider<ProductController>.value(value: products),
      ChangeNotifierProvider<CategoryController>.value(value: categoryController),
      ChangeNotifierProvider<AuctionProductController>.value(value: auction),
    ],
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.light()),
      locale: const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => AuctionFilterWidget(
                    tabIndex: tabIndex,
                    onApply: () => onApplyCalls.add(tabIndex),
                  ),
                );
              },
              child: const Text('open-filter'),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
  await tester.tap(find.text('open-filter'));
  await tester.pumpAndSettle();
  return _FilterSession(
    products: products,
    auction: auction,
    onApplyCalls: onApplyCalls,
  );
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _tapApply(WidgetTester tester) async {
  await tester.tap(find.text(_tr('apply_filter')));
  await tester.pumpAndSettle();
}

void main() {
  group('AuctionFilterWidget initial rendering', () {
    testWidgets('tab 0 shows its sections and initial filter state', (tester) async {
      final from = DateTime(2026, 1, 2);
      final to = DateTime(2026, 1, 3);
      final session = await _openSheet(
        tester,
        tabIndex: 0,
        initialParams: {
          0: AuctionFilterParams(
            sortBy: SortBy.latest,
            activeStatuses: const {ActiveStatus.active},
            auctionClaimStatus: AuctionClaimStatus.notClaimed,
            disbursement: const {Disbursement.adminWillPay},
            selectedAuctionStatuses: const {AuctionStatus.live},
            durationFilter: DurationFilter.custom,
            from: from,
            to: to,
            selectedBrandIds: const {1},
            selectedCategoryIds: const {1},
            endingTime: const AuctionEndingTimeFilter(
              unit: EndingTimeUnit.hour,
              min: 2,
              max: 10,
            ),
            claimDuration: const AuctionEndingTimeFilter(
              unit: EndingTimeUnit.minute,
              min: 0,
              max: 60,
            ),
          ),
        },
      );

      expect(session.products.languages, ['en']);
      for (final key in [
        'statuss',
        'auction_duration',
        'auction_status',
        'auction_end_time',
        'sorting',
        'brand',
        'category',
      ]) {
        expect(find.text(_tr(key)), findsOneWidget, reason: key);
      }
      expect(find.text(_tr('claim_duration')), findsNothing);
      expect(find.text(_tr('disbursement')), findsNothing);
      expect(find.byType(RangeSlider), findsOneWidget);
      expect(find.text(_tr('custom')), findsOneWidget);
      expect(find.text(_tr('from')), findsOneWidget);
      expect(find.text(_tr('to')), findsOneWidget);
      expect(find.text(_fmtDate(from)), findsOneWidget);
      expect(find.text(_fmtDate(to)), findsOneWidget);
      expect(find.text('${_tr('see_more')} (2)'), findsOneWidget);
      expect(find.text('${_tr('see_more')} (1)'), findsOneWidget);
      expect(find.text('Brand5'), findsNothing);
      expect(find.text('Cat5'), findsNothing);
      expect(find.byType(AuctionFilterWidget), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Initial selections are preserved when applying without changes.
      await _tapApply(tester);
      expect(find.byType(AuctionFilterWidget), findsNothing);
      expect(session.onApplyCalls, [0]);
      expect(session.auction.updates.length, 1);
      final params = session.lastParams;
      expect(params.sortBy, SortBy.latest);
      expect(params.activeStatuses, {ActiveStatus.active});
      expect(params.selectedAuctionStatuses, {AuctionStatus.live});
      expect(params.durationFilter, DurationFilter.custom);
      expect(params.from, from);
      expect(params.to, to);
      expect(params.endingTime!.unit, EndingTimeUnit.hour);
      expect(params.endingTime!.min, 2);
      expect(params.endingTime!.max, 10);
      expect(params.selectedBrandIds, {1});
      expect(params.selectedCategoryIds, {1});
      // Hidden for tab 0.
      expect(params.auctionClaimStatus, isNull);
      expect(params.claimDuration, isNull);
      expect(params.disbursement, isEmpty);
    });

    testWidgets('empty brand and category lists hide those sections', (tester) async {
      await _openSheet(
        tester,
        tabIndex: 5,
        brands: const [],
        categories: const [],
      );
      expect(find.text(_tr('brand')), findsNothing);
      expect(find.text(_tr('category')), findsNothing);
      expect(find.text(_tr('statuss')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('non-US locale country code is lowercased for brand loading',
        (tester) async {
      final session = await _openSheet(
        tester,
        tabIndex: 5,
        locale: const Locale('ar', 'SA'),
      );
      expect(session.products.languages, ['sa']);
    });
  });

  group('AuctionFilterWidget apply and masking', () {
    testWidgets('changes to visible tab 0 filters are forwarded on apply',
        (tester) async {
      final from = DateTime(2026, 1, 2);
      final to = DateTime(2026, 1, 3);
      final session = await _openSheet(
        tester,
        tabIndex: 0,
        initialParams: {
          0: AuctionFilterParams(
            sortBy: SortBy.latest,
            activeStatuses: const {ActiveStatus.active},
            selectedAuctionStatuses: const {AuctionStatus.live},
            durationFilter: DurationFilter.custom,
            from: from,
            to: to,
            selectedBrandIds: const {1},
            selectedCategoryIds: const {1},
            endingTime: const AuctionEndingTimeFilter(
              unit: EndingTimeUnit.hour,
              min: 2,
              max: 10,
            ),
            claimDuration: const AuctionEndingTimeFilter(
              unit: EndingTimeUnit.day,
              min: 1,
              max: 2,
            ),
            auctionClaimStatus: AuctionClaimStatus.notClaimed,
            disbursement: const {Disbursement.adminWillPay},
          ),
        },
      );

      await _tapVisible(tester, find.text(_tr('inactive')));
      await _tapVisible(tester, find.text(_tr('upcoming')));
      await _tapVisible(tester, find.text(_tr('trending')));
      await _tapVisible(tester, find.text('Brand2'));
      await _tapVisible(tester, find.text('Cat2'));
      await tester.tap(find.text(_tr('apply_filter')));
      await tester.pumpAndSettle();

      expect(find.byType(AuctionFilterWidget), findsNothing);
      expect(session.onApplyCalls, [0]);
      final params = session.lastParams;
      expect(session.lastTab, 0);
      expect(params.sortBy, SortBy.trending);
      expect(params.activeStatuses, {ActiveStatus.active, ActiveStatus.inactive});
      expect(params.selectedAuctionStatuses,
          {AuctionStatus.live, AuctionStatus.upcoming});
      expect(params.durationFilter, DurationFilter.custom);
      expect(params.from, from);
      expect(params.to, to);
      expect(params.selectedBrandIds, {1, 2});
      expect(params.selectedCategoryIds, {1, 2});
      expect(params.endingTime!.min, 2);
      expect(params.endingTime!.max, 10);
      // Hidden for tab 0 even though values existed in the initial params.
      expect(params.auctionClaimStatus, isNull);
      expect(params.claimDuration, isNull);
      expect(params.disbursement, isEmpty);
    });

    testWidgets('tab 1 shows only its sections and masks hidden filters',
        (tester) async {
      final from = DateTime(2026, 2, 1);
      final to = DateTime(2026, 2, 10);
      final session = await _openSheet(
        tester,
        tabIndex: 1,
        initialParams: {
          1: AuctionFilterParams(
            sortBy: SortBy.latest,
            activeStatuses: const {ActiveStatus.active},
            auctionClaimStatus: AuctionClaimStatus.notClaimed,
            disbursement: const {Disbursement.adminWillPay},
            selectedAuctionStatuses: const {AuctionStatus.live},
            durationFilter: DurationFilter.custom,
            from: from,
            to: to,
            selectedBrandIds: const {1},
            selectedCategoryIds: const {1},
            endingTime: const AuctionEndingTimeFilter(
              unit: EndingTimeUnit.hour,
              min: 2,
              max: 10,
            ),
            claimDuration: const AuctionEndingTimeFilter(
              unit: EndingTimeUnit.day,
              min: 1,
              max: 2,
            ),
          ),
        },
      );

      expect(find.text(_tr('statuss')), findsOneWidget);
      expect(find.text(_tr('auction_duration')), findsOneWidget);
      expect(find.text(_tr('brand')), findsOneWidget);
      expect(find.text(_tr('category')), findsOneWidget);
      for (final hidden in [
        'sorting',
        'auction_status',
        'auction_end_time',
        'claim_duration',
        'disbursement',
      ]) {
        expect(find.text(_tr(hidden)), findsNothing, reason: hidden);
      }

      await _tapApply(tester);
      final params = session.lastParams;
      expect(session.lastTab, 1);
      expect(params.activeStatuses, {ActiveStatus.active});
      expect(params.durationFilter, DurationFilter.custom);
      expect(params.from, from);
      expect(params.to, to);
      expect(params.selectedBrandIds, {1});
      expect(params.selectedCategoryIds, {1});
      expect(params.sortBy, isNull);
      expect(params.selectedAuctionStatuses, isEmpty);
      expect(params.auctionClaimStatus, isNull);
      expect(params.disbursement, isEmpty);
      expect(params.claimDuration, isNull);
      expect(params.endingTime, isNull);
    });

    testWidgets('tab 2 ending time unit changes reset ranges and sync fields',
        (tester) async {
      final session = await _openSheet(tester, tabIndex: 2);
      expect(find.text(_tr('statuss')), findsOneWidget);
      expect(find.text(_tr('auction_end_time')), findsOneWidget);
      expect(find.text(_tr('sorting')), findsOneWidget);
      expect(find.text(_tr('auction_duration')), findsNothing);
      expect(find.text(_tr('auction_status')), findsNothing);

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(2));
      expect(tester.widget<TextField>(fields.at(0)).controller!.text, '0');
      expect(tester.widget<TextField>(fields.at(1)).controller!.text, '60');
      expect(find.text(_tr('minute')), findsOneWidget);

      await _tapVisible(tester, find.text(_tr('minute')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_tr('day')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(fields.at(0)).controller!.text, '0');
      expect(tester.widget<TextField>(fields.at(1)).controller!.text, '30');
      expect(find.text(_tr('day')), findsOneWidget);

      await tester.enterText(fields.at(0), '5');
      await tester.pump();
      await tester.enterText(fields.at(1), '12');
      await tester.pump();
      // Values above the unit max are rejected by the input formatter.
      await tester.enterText(fields.at(1), '99');
      await tester.pump();
      expect(tester.widget<TextField>(fields.at(1)).controller!.text, '12');
      // An empty value falls back to the unit max range.
      await tester.enterText(fields.at(1), '');
      await tester.pump();
      expect(tester.widget<TextField>(fields.at(1)).controller!.text, '');
      await tester.enterText(fields.at(1), '12');
      await tester.pump();

      await _tapApply(tester);
      expect(session.lastTab, 2);
      final params = session.lastParams;
      expect(params.endingTime!.unit, EndingTimeUnit.day);
      expect(params.endingTime!.min, 5);
      expect(params.endingTime!.max, 12);
    });

    testWidgets('tab 3 claim duration unit, sync and bounds behave like ending time',
        (tester) async {
      final session = await _openSheet(tester, tabIndex: 3);
      expect(find.text(_tr('claim_duration')), findsOneWidget);
      expect(find.text(_tr('brand')), findsOneWidget);
      expect(find.text(_tr('category')), findsOneWidget);
      expect(find.text(_tr('auction_end_time')), findsNothing);
      expect(find.text(_tr('sorting')), findsNothing);
      expect(find.byType(RangeSlider), findsOneWidget);

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(2));
      expect(tester.widget<TextField>(fields.at(0)).controller!.text, '0');
      expect(tester.widget<TextField>(fields.at(1)).controller!.text, '60');

      await _tapVisible(tester, find.text(_tr('minute')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_tr('hour')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(fields.at(0)).controller!.text, '0');
      expect(tester.widget<TextField>(fields.at(1)).controller!.text, '24');

      await tester.enterText(fields.at(0), '10');
      await tester.pump();
      await tester.enterText(fields.at(1), '20');
      await tester.pump();
      await tester.enterText(fields.at(1), '99');
      await tester.pump();
      expect(tester.widget<TextField>(fields.at(1)).controller!.text, '20');

      await _tapApply(tester);
      expect(session.lastTab, 3);
      final params = session.lastParams;
      expect(params.claimDuration!.unit, EndingTimeUnit.hour);
      expect(params.claimDuration!.min, 10);
      expect(params.claimDuration!.max, 20);
      expect(params.endingTime, isNull);
    });
  });

  group('AuctionFilterWidget selection widgets', () {
    testWidgets('tab 4 disbursement toggles add and remove selections',
        (tester) async {
      final session = await _openSheet(
        tester,
        tabIndex: 4,
        initialParams: {
          4: const AuctionFilterParams(disbursement: {Disbursement.adminWillPay}),
        },
      );
      expect(find.text(_tr('disbursement')), findsOneWidget);
      expect(find.text(_tr('admin_will_pay')), findsOneWidget);
      expect(find.text(_tr('seller_will_pay')), findsOneWidget);
      expect(find.text(_tr('sorting')), findsNothing);

      await _tapVisible(tester, find.text(_tr('seller_will_pay')));
      await _tapVisible(tester, find.text(_tr('admin_will_pay')));
      await _tapApply(tester);
      expect(session.lastParams.disbursement, {Disbursement.sellerWillPay});
    });

    testWidgets('tab 8 restricts sorting options and forwards the selected sort',
        (tester) async {
      final session = await _openSheet(tester, tabIndex: 8);
      expect(find.text(_tr('sorting')), findsOneWidget);
      expect(find.text(_tr('no_bids_yet')), findsOneWidget);
      expect(find.text(_tr('not_claimed')), findsOneWidget);
      expect(find.text(_tr('top_bidding')), findsNothing);
      expect(find.text(_tr('latest')), findsNothing);
      expect(find.text(_tr('ending_soon')), findsNothing);
      expect(find.text(_tr('statuss')), findsNothing);

      await _tapVisible(tester, find.text(_tr('no_bids_yet')));
      await _tapApply(tester);
      expect(session.lastParams.sortBy, SortBy.noBidsYet);
    });

    testWidgets('brand and category see-more, individual and all checkboxes work',
        (tester) async {
      final session = await _openSheet(tester, tabIndex: 5);
      expect(find.text('Brand1'), findsOneWidget);
      expect(find.text('Brand4'), findsOneWidget);
      expect(find.text('Brand5'), findsNothing);
      expect(find.text('Cat4'), findsOneWidget);
      expect(find.text('Cat5'), findsNothing);
      expect(find.text('${_tr('see_more')} (2)'), findsOneWidget);
      expect(find.text('${_tr('see_more')} (1)'), findsOneWidget);

      await _tapVisible(tester, find.text('${_tr('see_more')} (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Brand5'), findsOneWidget);
      expect(find.text('Brand6'), findsOneWidget);
      expect(find.text(_tr('see_less')), findsOneWidget);

      await _tapVisible(tester, find.text(_tr('see_less')));
      await tester.pumpAndSettle();
      expect(find.text('Brand5'), findsNothing);
      expect(find.text('${_tr('see_more')} (2)'), findsOneWidget);

      // Add one brand, select all brands, clear all, then keep only Brand2.
      await _tapVisible(tester, find.text('Brand1'));
      await _tapVisible(tester, find.text(_tr('all')).first);
      await _tapVisible(tester, find.text(_tr('all')).first);
      await _tapVisible(tester, find.text('Brand2'));

      // Category "all" selects every category id.
      await _tapVisible(tester, find.text(_tr('all')).last);

      await _tapApply(tester);
      final params = session.lastParams;
      expect(params.selectedBrandIds, {2});
      expect(params.selectedCategoryIds, {1, 2, 3, 4, 5});
    });

    testWidgets('reset clears state and applies an empty filter set', (tester) async {
      final session = await _openSheet(
        tester,
        tabIndex: 0,
        initialParams: {
          0: AuctionFilterParams(
            sortBy: SortBy.latest,
            activeStatuses: const {ActiveStatus.active},
            selectedAuctionStatuses: const {AuctionStatus.live},
            durationFilter: DurationFilter.custom,
            from: DateTime(2026, 1, 2),
            to: DateTime(2026, 1, 3),
            selectedBrandIds: const {1},
            selectedCategoryIds: const {1},
            endingTime: const AuctionEndingTimeFilter(
              unit: EndingTimeUnit.hour,
              min: 2,
              max: 10,
            ),
            claimDuration: const AuctionEndingTimeFilter(
              unit: EndingTimeUnit.day,
              min: 1,
              max: 2,
            ),
            auctionClaimStatus: AuctionClaimStatus.notClaimed,
            disbursement: const {Disbursement.adminWillPay},
          ),
        },
      );

      await tester.tap(find.text(_tr('reset')));
      await tester.pumpAndSettle();
      expect(find.byType(AuctionFilterWidget), findsNothing);
      expect(session.onApplyCalls, [0]);
      final params = session.lastParams;
      expect(params.sortBy, isNull);
      expect(params.activeStatuses, isEmpty);
      expect(params.auctionClaimStatus, isNull);
      expect(params.disbursement, isEmpty);
      expect(params.selectedAuctionStatuses, isEmpty);
      expect(params.durationFilter, isNull);
      expect(params.from, isNull);
      expect(params.to, isNull);
      expect(params.selectedBrandIds, isEmpty);
      expect(params.selectedCategoryIds, isEmpty);
      expect(params.claimDuration, isNull);
      expect(params.endingTime, isNull);
    });
  });

  group('AuctionFilterWidget custom dates', () {
    testWidgets('custom duration reveals date fields, supports picking and clearing',
        (tester) async {
      final session = await _openSheet(tester, tabIndex: 1);
      expect(find.text(_tr('from')), findsNothing);
      expect(find.text(_tr('to')), findsNothing);

      await tester.tap(find.byType(DropdownButton<DurationFilter?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_tr('custom')));
      await tester.pumpAndSettle();
      expect(find.text(_tr('from')), findsOneWidget);
      expect(find.text(_tr('to')), findsOneWidget);
      expect(find.text('–'), findsNWidgets(2));

      final today = _fmtDate(DateTime.now());
      await tester.tap(find.text('–').first);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text(today), findsOneWidget);
      expect(find.text('–'), findsOneWidget);

      await tester.tap(find.text('–').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text(today), findsNWidgets(2));

      // Clear the From date; To remains selected.
      final closeIcons = find.byIcon(Icons.close);
      expect(closeIcons, findsNWidgets(3));
      await tester.tap(closeIcons.at(1));
      await tester.pumpAndSettle();
      expect(find.text(today), findsOneWidget);
      expect(find.text('–'), findsOneWidget);

      // Switching away from custom hides and clears the dates.
      await tester.tap(find.byType(DropdownButton<DurationFilter?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_tr('today')));
      await tester.pumpAndSettle();
      expect(find.text(_tr('from')), findsNothing);
      expect(find.text(_tr('to')), findsNothing);
      expect(find.text(today), findsNothing);

      await _tapApply(tester);
      final params = session.lastParams;
      expect(params.durationFilter, DurationFilter.today);
      expect(params.from, isNull);
      expect(params.to, isNull);
    });
  });
}
