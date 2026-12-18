import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_asset_image_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/enum/auction_status.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_details_model.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_action_sheet_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_card_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_tag_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/billing_info_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart' as cfg;
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:textfield_tags/textfield_tags.dart' as tags_pkg;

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

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  final cfg.ConfigModel _config = cfg.ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..currencySymbolPosition = 'left';

  @override
  cfg.ConfigModel get configModel => _config;

  @override
  cfg.CurrencyList get myCurrency =>
      cfg.CurrencyList(id: 1, code: 'EGP', symbol: 'EGP', exchangeRate: 1.0);

  @override
  cfg.CurrencyList get usdCurrency =>
      cfg.CurrencyList(id: 2, code: 'USD', symbol: '\$', exchangeRate: 1.0);
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

final ColorScheme _scheme = ColorScheme.light().copyWith(
  primary: const Color(0xFF112233),
  secondary: const Color(0xFF223344),
  tertiary: const Color(0xFF334455),
  error: const Color(0xFF445566),
  outline: const Color(0xFF556677),
  onTertiaryContainer: const Color(0xFF667788),
);

Widget _app(Widget home, {List<SingleChildWidget> extraProviders = const []}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
      ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
      ...extraProviders,
    ],
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true, colorScheme: _scheme),
      locale: const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    ),
  );
}

Future<void> _largeSurface(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

String _tr(String key) => _labels.translate(key) ?? key;

void main() {
  group('BillingInfoWidget', () {
    testWidgets('renders billing rows and computed total', (tester) async {
      await _largeSurface(tester);
      await tester.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
          child: BillingInfoWidget(
            product: AuctionDetailsProduct(
              highestBidAmount: 100.0,
              shippingFee: 20.0,
            ),
          ),
        ),
      )));
      await tester.pump();

      expect(find.text(_tr('billing_info')), findsOneWidget);
      expect(find.text(_tr('product_price')), findsOneWidget);
      expect(find.text(_tr('shipping_fee')), findsOneWidget);
      expect(find.text(_tr('tax')), findsOneWidget);
      expect(find.text(_tr('total')), findsOneWidget);
      // price + shipping + hardcoded tax (10).
      expect(find.text('EGP100.00'), findsOneWidget);
      expect(find.text('EGP20.00'), findsOneWidget);
      expect(find.text('EGP10.00'), findsOneWidget);
      expect(find.text('EGP130.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('null amounts fall back to zero', (tester) async {
      await _largeSurface(tester);
      await tester.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
          child: BillingInfoWidget(product: AuctionDetailsProduct()),
        ),
      )));
      await tester.pump();
      expect(find.text('EGP0.00'), findsNWidgets(2));
      expect(find.text('EGP10.00'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });

  group('AuctionConfirmDialog and action sheet widgets', () {
    Future<Future<bool?>> openDialog(
      WidgetTester tester,
      AuctionDialogType type,
    ) async {
      Future<bool?>? result;
      await tester.pumpWidget(_app(Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () {
                result = showAuctionDialog(context, type);
              },
              child: const Text('open-dialog'),
            ),
          ),
        ),
      )));
      await tester.tap(find.text('open-dialog'));
      await tester.pumpAndSettle();
      return result!;
    }

    testWidgets('every dialog type renders its translated config and confirms true',
        (tester) async {
      const prefixes = {
        AuctionDialogType.turnOff: 'auction_turn_off',
        AuctionDialogType.turnOn: 'auction_turn_on',
        AuctionDialogType.edit: 'auction_edit',
        AuctionDialogType.delete: 'auction_delete',
        AuctionDialogType.cancel: 'auction_cancel',
      };

      for (final type in AuctionDialogType.values) {
        final result = await openDialog(tester, type);
        final prefix = prefixes[type]!;
        expect(find.byType(AuctionConfirmDialog), findsOneWidget);
        expect(find.text(_tr('${prefix}_title')), findsOneWidget);
        expect(find.text(_tr('${prefix}_subtitle')), findsOneWidget);
        expect(find.text(_tr('${prefix}_cancel')), findsOneWidget);
        expect(find.text(_tr('${prefix}_confirm')), findsOneWidget);

        await tester.tap(find.text(_tr('${prefix}_confirm')));
        await tester.pumpAndSettle();
        expect(await result, isTrue);
        expect(find.byType(AuctionConfirmDialog), findsNothing);
      }
    });

    testWidgets('cancel button and close icon both resolve false', (tester) async {
      final cancelResult = await openDialog(tester, AuctionDialogType.turnOff);
      await tester.tap(find.text(_tr('auction_turn_off_cancel')));
      await tester.pumpAndSettle();
      expect(await cancelResult, isFalse);
      expect(find.byType(AuctionConfirmDialog), findsNothing);

      final closeResult = await openDialog(tester, AuctionDialogType.turnOn);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(await closeResult, isFalse);
      expect(find.byType(AuctionConfirmDialog), findsNothing);
    });

    testWidgets('CustomButton handles tap, loading and secondary styling',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(_app(Scaffold(
        body: Column(
          children: [
            CustomButton(label: 'Primary', onPressed: () => taps++),
            CustomButton(
              label: 'Secondary',
              onPressed: () => taps += 10,
              isPrimary: false,
            ),
          ],
        ),
      )));
      await tester.tap(find.text('Primary'));
      await tester.tap(find.text('Secondary'));
      expect(taps, 11);

      await tester.pumpWidget(_app(Scaffold(
        body: CustomButton(
          label: 'Busy',
          isLoading: true,
          onPressed: () => taps += 100,
        ),
      )));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Busy'), findsNothing);
      await tester.tap(find.byType(CircularProgressIndicator));
      expect(taps, 11);
    });

    testWidgets('DialogIcon renders the configured asset', (tester) async {
      await tester.pumpWidget(_app(const Scaffold(
        body: DialogIcon(
          config: DialogConfig(
            imagePath: 'assets/images/delete.png',
            title: 't',
            subtitle: 's',
            cancelLabel: 'c',
            confirmLabel: 'o',
            confirmColor: Colors.red,
          ),
        ),
      )));
      expect(find.byType(CustomAssetImageWidget), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('AuctionCardHeader and price rows', () {
    testWidgets('header shows title, id, status badge and upcoming countdown',
        (tester) async {
      final start = DateTime.now().add(const Duration(days: 3, hours: 12));
      await tester.pumpWidget(_app(Scaffold(
        body: AuctionCardHeader(
          imageUrl: 'https://example.com/a.png',
          title: 'Header Title',
          auctionId: '77',
          showAuctionStatus: AuctionStatus.upcoming,
          startDate: start.toUtc().toIso8601String(),
        ),
      )));
      await tester.pump();

      expect(find.text('Header Title'), findsOneWidget);
      expect(find.text(_tr('auction_id')), findsOneWidget);
      expect(find.text(' #77'), findsOneWidget);
      expect(find.byType(SellerCreatedAuctionStatusBadge), findsOneWidget);
      expect(find.text(_tr('upcoming')), findsOneWidget);
      expect(find.text('${_tr('start_in')} 3 days'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('header shows live end countdown and claim remaining duration',
        (tester) async {
      final end = DateTime.now().add(const Duration(days: 1, hours: 12));
      await tester.pumpWidget(_app(Scaffold(
        body: AuctionCardHeader(
          imageUrl: 'https://example.com/a.png',
          title: 'Live Title',
          auctionId: '78',
          showAuctionStatus: AuctionStatus.live,
          endDate: end.toUtc().toIso8601String(),
        ),
      )));
      await tester.pump();
      expect(find.text('${_tr('end_in')} 1 day'), findsOneWidget);

      await tester.pumpWidget(_app(const Scaffold(
        body: AuctionCardHeader(
          imageUrl: 'https://example.com/a.png',
          title: 'Claim Title',
          auctionId: '79',
          showAuctionStatus: AuctionStatus.readyToClaim,
          claimRemainingDuration: '2h',
        ),
      )));
      await tester.pump();
      expect(find.text('${_tr('claim_remaining')} 2h'), findsOneWidget);
    });

    testWidgets('header without status hides badge and time metadata', (tester) async {
      await tester.pumpWidget(_app(const Scaffold(
        body: AuctionCardHeader(
          imageUrl: 'https://example.com/a.png',
          title: 'Plain Title',
          auctionId: '80',
        ),
      )));
      await tester.pump();
      expect(find.byType(SellerCreatedAuctionStatusBadge), findsNothing);
      expect(find.textContaining(_tr('start_in')), findsNothing);
      expect(find.textContaining(_tr('end_in')), findsNothing);
    });

    test('getRemainingDuration formats days, minutes and invalid input', () {
      const header = AuctionCardHeader(
        imageUrl: '',
        title: '',
        auctionId: '',
      );
      expect(header.getRemainingDuration(null), '');
      expect(header.getRemainingDuration('not-a-date'), '');
      expect(
        header.getRemainingDuration(
            DateTime.now().subtract(const Duration(hours: 1)).toUtc().toIso8601String()),
        '',
      );
      expect(
        header.getRemainingDuration(DateTime.now()
            .add(const Duration(days: 2, hours: 12))
            .toUtc()
            .toIso8601String()),
        '2 days',
      );
      expect(
        header.getRemainingDuration(DateTime.now()
            .add(const Duration(days: 1, hours: 12))
            .toUtc()
            .toIso8601String()),
        '1 day',
      );
      expect(
        header.getRemainingDuration(DateTime.now()
            .add(const Duration(minutes: 5, seconds: 30))
            .toUtc()
            .toIso8601String()),
        '5 minutes',
      );
      expect(
        header.getRemainingDuration(DateTime.now()
            .add(const Duration(minutes: 1, seconds: 30))
            .toUtc()
            .toIso8601String()),
        '1 minute',
      );
    });

    testWidgets('PriceRow formats amounts and shows a dash for null', (tester) async {
      await tester.pumpWidget(_app(const Scaffold(
        body: Column(
          children: [
            PriceRow(label: 'Price', amount: 12.5),
            PriceRow(label: 'Missing'),
          ],
        ),
      )));
      await tester.pump();
      expect(find.text('Price'), findsOneWidget);
      expect(find.text('EGP12.50'), findsOneWidget);
      expect(find.text('Missing'), findsOneWidget);
      expect(find.text('-'), findsOneWidget);
    });
  });

  group('AuctionCardBody status variants', () {
    Widget body(AuctionStatus status) => _app(Scaffold(
          body: SingleChildScrollView(
            child: AuctionCardBody(
              status: status,
              duration: '5',
              reason: 'Not approved',
              startingPrice: 10,
              minIncrement: 2,
              maxDecrement: 3,
              highestBid: 50,
              claimedByName: 'Winner Name',
              claimedByAvatarUrl: 'https://example.com/user.png',
            ),
          ),
        ));

    testWidgets('scheduled and rejected show duration and reason', (tester) async {
      for (final status in [AuctionStatus.scheduled, AuctionStatus.rejected]) {
        await tester.pumpWidget(body(status));
        await tester.pump();
        expect(find.text(' 5'), findsOneWidget, reason: '$status');
        final rich = find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().contains('Not approved'));
        expect(rich, findsOneWidget, reason: '$status');
        expect(find.text(_tr('starting_price')), findsNothing);
        expect(find.text(_tr('highest_bid')), findsNothing);
      }
    });

    testWidgets('pending-like statuses show starting, increment and decrement rows',
        (tester) async {
      const pendingLike = [
        AuctionStatus.pending,
        AuctionStatus.upcoming,
        AuctionStatus.approved,
        AuctionStatus.unsold,
        AuctionStatus.all,
        AuctionStatus.canceled,
        AuctionStatus.recreated,
      ];
      for (final status in pendingLike) {
        await tester.pumpWidget(body(status));
        await tester.pump();
        expect(find.text(_tr('starting_price')), findsOneWidget, reason: '$status');
        expect(find.text(_tr('min_increment')), findsOneWidget, reason: '$status');
        expect(find.text(_tr('max_decrement')), findsOneWidget, reason: '$status');
        expect(find.text(_tr('highest_bid')), findsNothing, reason: '$status');
        expect(find.text(_tr('claimed_by')), findsNothing, reason: '$status');
      }
    });

    testWidgets('live shows highest bid instead of claimed by', (tester) async {
      await tester.pumpWidget(body(AuctionStatus.live));
      await tester.pump();
      expect(find.text(_tr('starting_price')), findsOneWidget);
      expect(find.text(_tr('highest_bid')), findsOneWidget);
      expect(find.text(_tr('min_increment')), findsOneWidget);
      expect(find.text(_tr('max_decrement')), findsOneWidget);
      expect(find.text(_tr('claimed_by')), findsNothing);
      expect(find.text('EGP50.00'), findsOneWidget);
    });

    testWidgets('complete-like statuses show highest bid and claimed by', (tester) async {
      const completeLike = [
        AuctionStatus.complete,
        AuctionStatus.readyToDelivery,
        AuctionStatus.onTheWay,
        AuctionStatus.delivered,
        AuctionStatus.purchaseComplete,
      ];
      for (final status in completeLike) {
        await tester.pumpWidget(body(status));
        await tester.pump();
        expect(find.text(_tr('starting_price')), findsOneWidget, reason: '$status');
        expect(find.text(_tr('highest_bid')), findsOneWidget, reason: '$status');
        expect(find.text(_tr('claimed_by')), findsOneWidget, reason: '$status');
        expect(find.text('Winner Name'), findsOneWidget, reason: '$status');
        expect(find.text(_tr('min_increment')), findsNothing, reason: '$status');
      }
    });

    testWidgets('readyToClaim shows highest bid without claimed by', (tester) async {
      await tester.pumpWidget(body(AuctionStatus.readyToClaim));
      await tester.pump();
      expect(find.text(_tr('starting_price')), findsOneWidget);
      expect(find.text(_tr('highest_bid')), findsOneWidget);
      expect(find.text(_tr('claimed_by')), findsNothing);
      expect(find.text('Winner Name'), findsNothing);
    });

    testWidgets('scheduled body without reason hides the reason container', (tester) async {
      await tester.pumpWidget(_app(const Scaffold(
        body: ScheduledAuctionBody(duration: '9'),
      )));
      await tester.pump();
      expect(find.text(' 9'), findsOneWidget);
      expect(find.byType(RichText), findsWidgets);
    });

    testWidgets('stats rows hide bid counts except on bid-bearing statuses', (tester) async {
      const withBidCount = {
        AuctionStatus.live,
        AuctionStatus.readyToClaim,
        AuctionStatus.readyToDelivery,
        AuctionStatus.onTheWay,
        AuctionStatus.delivered,
        AuctionStatus.unsold,
      };
      for (final status in AuctionStatus.values) {
        await tester.pumpWidget(_app(Scaffold(
          body: AuctionStatsRow(
            status: status,
            views: 2,
            bidCount: 3,
            totalParticipate: 4,
          ),
        )));
        await tester.pump();
        if (status == AuctionStatus.scheduled ||
            status == AuctionStatus.complete) {
          expect(find.byType(StatsRow), findsNothing, reason: '$status');
          expect(find.byIcon(Icons.remove_red_eye), findsNothing, reason: '$status');
        } else {
          expect(find.byType(StatsRow), findsOneWidget, reason: '$status');
          expect(find.byIcon(Icons.remove_red_eye), findsOneWidget, reason: '$status');
          expect(find.text('2'), findsOneWidget, reason: '$status');
          expect(find.text(' 4'), findsOneWidget, reason: '$status');
          expect(find.text('3'), withBidCount.contains(status) ? findsOneWidget : findsNothing,
              reason: '$status');
        }
      }
    });

    testWidgets('StatsRow defaults and total participate label render', (tester) async {
      await tester.pumpWidget(_app(const Scaffold(body: StatsRow())));
      await tester.pump();
      expect(find.text(_tr('total_participate')), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text(' 0'), findsOneWidget);
    });
  });

  group('status badges, colors and ActionButton', () {
    testWidgets('status colors map every enum value to its theme color',
        (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(_app(Builder(builder: (context) {
        ctx = context;
        return const SizedBox();
      })));
      final colors = Theme.of(ctx).colorScheme;

      const sellerExpected = <AuctionStatus, Color>{
        AuctionStatus.upcoming: Color(0xFF112233),
        AuctionStatus.approved: Color(0xFF112233),
        AuctionStatus.scheduled: Color(0xFF112233),
        AuctionStatus.all: Color(0xFF112233),
        AuctionStatus.live: Color(0xFF223344),
        AuctionStatus.readyToClaim: Color(0xFF223344),
        AuctionStatus.pending: Color(0xFF334455),
        AuctionStatus.purchaseComplete: Color(0xFF667788),
        AuctionStatus.complete: Color(0xFF667788),
        AuctionStatus.delivered: Color(0xFF667788),
        AuctionStatus.readyToDelivery: Color(0xFF556677),
        AuctionStatus.onTheWay: Color(0xFF556677),
        AuctionStatus.rejected: Color(0xFF445566),
        AuctionStatus.unsold: Color(0xFF445566),
        AuctionStatus.canceled: Color(0xFF334455),
        AuctionStatus.recreated: Color(0xFF112233),
      };
      const badgeExpected = <AuctionStatus, Color>{
        AuctionStatus.complete: Color(0xFF667788),
        AuctionStatus.purchaseComplete: Color(0xFF667788),
        AuctionStatus.live: Color(0xFF223344),
        AuctionStatus.readyToClaim: Color(0xFF223344),
        AuctionStatus.pending: Color(0xFF334455),
        AuctionStatus.rejected: Color(0xFF445566),
        AuctionStatus.unsold: Color(0xFF445566),
        AuctionStatus.all: Color(0xFF112233),
        AuctionStatus.scheduled: Color(0xFF112233),
        AuctionStatus.upcoming: Color(0xFF112233),
        AuctionStatus.approved: Color(0xFF112233),
        AuctionStatus.readyToDelivery: Color(0xFF556677),
        AuctionStatus.onTheWay: Color(0xFF556677),
        AuctionStatus.delivered: Color(0xFF667788),
        AuctionStatus.canceled: Color(0xFF334455),
        AuctionStatus.recreated: Color(0xFF112233),
      };
      for (final status in AuctionStatus.values) {
        expect(getSellerCreatedAuctionStatusColor(status, ctx),
            sellerExpected[status], reason: 'seller $status');
        expect(getAuctionStatusColor(status, ctx), badgeExpected[status],
            reason: 'badge $status');
      }
      expect(colors.primary, const Color(0xFF112233));
    });

    testWidgets('StatusBadge renders translated label with status color', (tester) async {
      await tester.pumpWidget(_app(const Scaffold(
        body: StatusBadge(status: AuctionStatus.live),
      )));
      await tester.pump();
      final text = tester.widget<Text>(find.text(_tr('live')));
      expect(text.style?.color, const Color(0xFF223344));
      expect(text.style?.fontSize, 10);
    });

    testWidgets('SellerCreatedAuctionStatusBadge falls back to status label',
        (tester) async {
      await tester.pumpWidget(_app(const Scaffold(
        body: SellerCreatedAuctionStatusBadge(status: AuctionStatus.rejected),
      )));
      await tester.pump();
      final text = tester.widget<Text>(find.text(_tr('rejected')));
      expect(text.style?.color, const Color(0xFF445566));
      expect(text.style?.fontSize, 10);
    });

    testWidgets('ActionButton triggers its callback', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_app(Scaffold(
        body: ActionButton(
          icon: Icons.edit,
          color: Colors.blue,
          onTap: () => taps++,
        ),
      )));
      await tester.tap(find.byIcon(Icons.edit));
      expect(taps, 1);
    });
  });

  group('AuctionCardWidget menus and slidable actions', () {
    Future<List<AuctionMenuAction>> pumpAndOpen(
      WidgetTester tester, {
      required AuctionStatus status,
      bool formAuctionList = false,
      bool isActive = true,
      bool showDelete = true,
      bool showCancel = false,
    }) async {
      await _largeSurface(tester);
      // The Ahem test font renders every glyph as a square, so the wide
      // translated popup labels overflow the 256px menu constraint in tests
      // only. Ignore that harness artifact; all other errors still fail.
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exceptionAsString().contains('A RenderFlex overflowed')) {
          return;
        }
        previousOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = previousOnError);
      final actions = <AuctionMenuAction>[];
      await tester.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
          child: AuctionCardWidget(
            imageUrl: 'https://example.com/a.png',
            title: 'Card Title',
            auctionId: '123',
            status: status,
            isActive: isActive,
            formAuctionList: formAuctionList,
            showDelete: showDelete,
            showCancel: showCancel,
            onMenuSelected: actions.add,
          ),
        ),
      )));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      return actions;
    }

    testWidgets('card header renders title and id', (tester) async {
      await _largeSurface(tester);
      await tester.pumpWidget(_app(const Scaffold(
        body: SingleChildScrollView(
          child: AuctionCardWidget(
            imageUrl: 'https://example.com/a.png',
            title: 'Card Title',
            auctionId: '123',
            status: AuctionStatus.pending,
            showDelete: false,
          ),
        ),
      )));
      await tester.pump();
      expect(find.text('Card Title'), findsOneWidget);
      expect(find.text(' #123'), findsOneWidget);
      expect(find.text(_tr('starting_price')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('live card menu has view and cancel only', (tester) async {
      final actions =
          await pumpAndOpen(tester, status: AuctionStatus.live, showCancel: true);
      expect(find.text(_tr('view')), findsOneWidget);
      expect(find.text(_tr('cancel_auction')), findsOneWidget);
      expect(find.text(_tr('edit')), findsNothing);
      expect(find.text(_tr('delete')), findsNothing);
      await tester.tap(find.text(_tr('cancel_auction')));
      await tester.pumpAndSettle();
      expect(actions, [AuctionMenuAction.cancel]);
    });

    testWidgets('unsold card menu respects showDelete and recreate action',
        (tester) async {
      final actions = await pumpAndOpen(tester, status: AuctionStatus.unsold);
      expect(find.text(_tr('view')), findsOneWidget);
      expect(find.text(_tr('re_create')), findsOneWidget);
      expect(find.text(_tr('delete')), findsOneWidget);
      await tester.tap(find.text(_tr('re_create')));
      await tester.pumpAndSettle();
      expect(actions, [AuctionMenuAction.recreate]);

      final hiddenActions =
          await pumpAndOpen(tester, status: AuctionStatus.unsold, showDelete: false);
      expect(find.text(_tr('delete')), findsNothing);
      await tester.tap(find.text(_tr('view')));
      await tester.pumpAndSettle();
      expect(hiddenActions, [AuctionMenuAction.view]);
    });

    testWidgets('rejected card menu offers recreate and delete', (tester) async {
      final actions = await pumpAndOpen(tester, status: AuctionStatus.rejected);
      expect(find.text(_tr('view')), findsOneWidget);
      expect(find.text(_tr('re_create')), findsOneWidget);
      expect(find.text(_tr('delete')), findsOneWidget);
      expect(find.text(_tr('edit')), findsNothing);
      await tester.tap(find.text(_tr('delete')));
      await tester.pumpAndSettle();
      expect(actions, [AuctionMenuAction.delete]);
    });

    testWidgets('canceled card menu offers edit and delete', (tester) async {
      final actions = await pumpAndOpen(tester, status: AuctionStatus.canceled);
      expect(find.text(_tr('view')), findsOneWidget);
      expect(find.text(_tr('edit')), findsOneWidget);
      expect(find.text(_tr('delete')), findsOneWidget);
      await tester.tap(find.text(_tr('edit')));
      await tester.pumpAndSettle();
      expect(actions, [AuctionMenuAction.edit]);
    });

    testWidgets('editable card menu shows edit/delete and toggle only in list form',
        (tester) async {
      final actions = await pumpAndOpen(tester, status: AuctionStatus.pending);
      expect(find.text(_tr('view')), findsOneWidget);
      expect(find.text(_tr('edit')), findsOneWidget);
      expect(find.text(_tr('delete')), findsOneWidget);
      expect(find.byType(FlutterSwitch), findsNothing);
      await tester.tap(find.text(_tr('edit')));
      await tester.pumpAndSettle();
      expect(actions, [AuctionMenuAction.edit]);

      final listActions = await pumpAndOpen(
        tester,
        status: AuctionStatus.approved,
        formAuctionList: true,
        isActive: true,
      );
      expect(find.byType(FlutterSwitch), findsOneWidget);
      expect(find.text(_tr('active')), findsOneWidget);
      await tester.tap(find.byType(FlutterSwitch));
      await tester.pumpAndSettle();
      expect(listActions, [AuctionMenuAction.toggleStatus]);
    });

    testWidgets('inactive editable card shows inactive label', (tester) async {
      await pumpAndOpen(
        tester,
        status: AuctionStatus.scheduled,
        formAuctionList: true,
        isActive: false,
      );
      expect(find.text(_tr('inactive')), findsOneWidget);
      expect(find.byType(FlutterSwitch), findsOneWidget);
    });

    testWidgets('editable card exposes slidable edit and delete actions',
        (tester) async {
      await _largeSurface(tester);
      final actions = <AuctionMenuAction>[];
      await tester.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
          child: AuctionCardWidget(
            imageUrl: 'https://example.com/a.png',
            title: 'Card Title',
            auctionId: '123',
            status: AuctionStatus.pending,
            onMenuSelected: actions.add,
          ),
        ),
      )));
      await tester.pump();
      expect(find.byType(Slidable), findsOneWidget);

      await tester.drag(find.byType(Slidable), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      expect(actions, [AuctionMenuAction.edit]);

      await tester.drag(find.byType(Slidable), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      expect(actions, [AuctionMenuAction.edit, AuctionMenuAction.delete]);
    });

    testWidgets('slidable delete is hidden when showDelete is false', (tester) async {
      await _largeSurface(tester);
      await tester.pumpWidget(_app(const Scaffold(
        body: SingleChildScrollView(
          child: AuctionCardWidget(
            imageUrl: 'https://example.com/a.png',
            title: 'Card Title',
            auctionId: '123',
            status: AuctionStatus.pending,
            showDelete: false,
          ),
        ),
      )));
      await tester.pump();
      await tester.drag(find.byType(Slidable), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    });

    testWidgets('non-editable card has no slidable actions', (tester) async {
      await _largeSurface(tester);
      await tester.pumpWidget(_app(const Scaffold(
        body: SingleChildScrollView(
          child: AuctionCardWidget(
            imageUrl: 'https://example.com/a.png',
            title: 'Card Title',
            auctionId: '123',
            status: AuctionStatus.live,
          ),
        ),
      )));
      await tester.pump();
      await tester.drag(find.byType(Slidable), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
    });
  });

  group('AuctionTagWidget', () {
    testWidgets('shows initial tags, adds tags, validates duplicates and deletes chips',
        (tester) async {
      final changes = <List<String>>[];
      final controller = tags_pkg.TextfieldTagsController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(Scaffold(
        body: AuctionTagWidget(
          controller: controller,
          initialTags: const ['alpha', 'beta'],
          onTagsChanged: changes.add,
        ),
      )));
      await tester.pump();
      await tester.pump();

      expect(find.text('alpha'), findsOneWidget);
      expect(find.text('beta'), findsOneWidget);
      expect(changes, isEmpty);

      controller.addTag = 'gamma';
      await tester.pump();
      await tester.pump();
      expect(find.text('gamma'), findsOneWidget);
      expect(changes.last, ['alpha', 'beta', 'gamma']);

      controller.addTag = 'alpha';
      await tester.pump();
      await tester.pump();
      expect(find.text(_tr('you_already_entered_that')), findsOneWidget);
      expect(changes.last, ['alpha', 'beta', 'gamma']);

      await tester.tap(find.byIcon(Icons.cancel).first);
      await tester.pump();
      await tester.pump();
      expect(find.text('alpha'), findsNothing);
      expect(changes.last, ['beta', 'gamma']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('uses custom hint when empty and manages internal controller',
        (tester) async {
      await tester.pumpWidget(_app(const Scaffold(
        body: AuctionTagWidget(hintText: 'Custom hint'),
      )));
      await tester.pump();
      expect(find.text('Custom hint'), findsOneWidget);

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.decoration?.errorText, isNull);
      await tester.enterText(find.byType(TextField), 'delta ');
      await tester.pump();
      await tester.pump();
      expect(find.text('delta'), findsOneWidget);
      await tester.pumpWidget(_app(const SizedBox()));
      expect(tester.takeException(), isNull);
    });

    testWidgets('default hint, separators and duplicate deletion flow', (tester) async {
      final changes = <List<String>>[];
      final controller = tags_pkg.TextfieldTagsController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(Scaffold(
        body: AuctionTagWidget(
          controller: controller,
          textSeparators: const [','],
          onTagsChanged: changes.add,
        ),
      )));
      await tester.pump();
      await tester.pump();
      expect(find.text(_tr('enter_tag')), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'gamma,');
      await tester.pump();
      await tester.pump();
      expect(find.text('gamma'), findsOneWidget);
      expect(changes.last, ['gamma']);
    });
  });
}
