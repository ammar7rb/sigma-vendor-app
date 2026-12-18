import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/order_details/controllers/order_details_controller.dart';
import 'package:sixvalley_vendor_app/features/order_details/domain/models/order_details_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/widgets/order_payment_info_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/helper/date_converter.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';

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

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash({int? orderVerification})
      : super(serviceInterface: _SplashService()) {
    _config.orderVerification = orderVerification;
  }

  final ConfigModel _config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  )..currencySymbolPosition = 'right';

  @override
  ConfigModel? get configModel => _config;

  @override
  CurrencyList? get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);

  @override
  CurrencyList? get usdCurrency =>
      CurrencyList(code: 'USD', symbol: r'$', exchangeRate: 1);
}

class _Details extends Fake
    with ChangeNotifier
    implements OrderDetailsController {
  List<OrderDetailsModel>? _details;

  @override
  List<OrderDetailsModel>? get orderDetails => _details;

  void setDetails(List<OrderDetailsModel>? value) {
    _details = value;
    notifyListeners();
  }
}

OrderDetailsModel _detailsModel({
  String? orderType = 'regular',
  String? createdAt = '2026-12-18 10:30:00',
  String? verificationCode = 'VER-123',
  String? bringChangeAmountCurrency,
}) {
  return OrderDetailsModel.fromJson({
    'id': 1,
    'order_id': 10,
    'product_id': 20,
    'seller_id': 30,
    'price': 100,
    'tax': 0,
    'discount': 0,
    'order': {
      'id': 10,
      'order_type': orderType,
      'payment_status': 'unpaid',
      'order_status': 'pending',
      'created_at': createdAt,
      'verification_code': verificationCode,
      if (bringChangeAmountCurrency != null)
        'bring_change_amount_currency': bringChangeAmountCurrency,
    },
  });
}

ThemeData _theme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A428A)),
      primaryColor: const Color(0xFF1A428A),
      cardColor: Colors.white,
      hintColor: const Color(0xFF667085),
      highlightColor: const Color(0xFFF2F4F7),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF101828)),
        titleMedium: TextStyle(color: Color(0xFF344054)),
        titleLarge: TextStyle(color: Color(0xFF101828)),
      ),
    );

class _Harness {
  _Harness(this.details, this.splash);

  final _Details details;
  final _Splash splash;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  int? orderVerification,
  List<OrderDetailsModel>? details,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final controller = _Details()..setDetails(details ?? []);
  final splash = _Splash(orderVerification: orderVerification);
  addTearDown(controller.dispose);
  addTearDown(splash.dispose);

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<OrderDetailsController>.value(value: controller),
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ],
    child: MaterialApp(
      theme: _theme(),
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
      ],
      home: const Scaffold(
        body: SingleChildScrollView(child: OrderPaymentInfoWidget()),
      ),
    ),
  ));
  await tester.pump();
  return _Harness(controller, splash);
}

void main() {
  testWidgets('renders verification code, date and regular order type rows',
      (tester) async {
    const createdAt = '2026-12-18 10:30:00';
    await _pump(
      tester,
      orderVerification: 1,
      details: [_detailsModel(createdAt: createdAt, verificationCode: 'VER-9')],
    );

    expect(tester.takeException(), isNull);
    expect(find.text('order_verification_code'), findsOneWidget);
    expect(find.text('VER-9'), findsOneWidget);
    expect(find.text('order_date_details'), findsOneWidget);
    expect(
      find.text(DateConverter.localDateToIsoStringAMPMOrder(
          DateTime.parse(createdAt))),
      findsOneWidget,
    );
    expect(find.text('order_type'), findsOneWidget);
    expect(find.text('regular'), findsOneWidget);
    expect(find.text('pos_order_small'), findsNothing);
    expect(find.text('change_request'), findsNothing);
    expect(find.byType(Divider), findsNWidgets(2));
    final dividers = tester.widgetList<Divider>(find.byType(Divider));
    for (final divider in dividers) {
      expect(divider.thickness, .2);
      expect(
        divider.color,
        _theme().hintColor.withValues(alpha: 0.45),
      );
    }
  });

  testWidgets('POS order hides verification row and shows pos label',
      (tester) async {
    await _pump(
      tester,
      orderVerification: 1,
      details: [_detailsModel(orderType: 'POS')],
    );

    expect(find.text('order_verification_code'), findsNothing);
    expect(find.text('VER-123'), findsNothing);
    expect(find.text('pos_order_small'), findsOneWidget);
    expect(find.text('regular'), findsNothing);
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('disabled order verification hides code row for regular order',
      (tester) async {
    await _pump(
      tester,
      orderVerification: 0,
      details: [_detailsModel()],
    );

    expect(find.text('order_verification_code'), findsNothing);
    expect(find.text('VER-123'), findsNothing);
    expect(find.text('regular'), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('bring change card renders only for positive amounts and updates',
      (tester) async {
    final harness = await _pump(
      tester,
      orderVerification: 1,
      details: [_detailsModel()],
    );
    expect(find.text('change_request'), findsNothing);

    harness.details.setDetails([_detailsModel(bringChangeAmountCurrency: '0')]);
    await tester.pump();
    expect(find.text('change_request'), findsNothing);

    harness.details
        .setDetails([_detailsModel(bringChangeAmountCurrency: '-5')]);
    await tester.pump();
    expect(find.text('change_request'), findsNothing);

    harness.details
        .setDetails([_detailsModel(bringChangeAmountCurrency: 'abc')]);
    await tester.pump();
    expect(find.text('change_request'), findsNothing);

    harness.details.setDetails(
        [_detailsModel(bringChangeAmountCurrency: '150.5')]);
    await tester.pump();
    expect(find.text('change_request'), findsOneWidget);

    final richTexts = tester
        .widgetList<RichText>(find.byType(RichText))
        .where((widget) => widget.text.toPlainText().contains('please_bring'))
        .toList();
    expect(richTexts, hasLength(1));
    final span = richTexts.single.text as TextSpan;
    expect(span.toPlainText(),
        'please_bring150.50EGPin_change_when_making_the_delivery');
    final children = span.children!.cast<TextSpan>();
    expect(children, hasLength(3));
    expect(children[0].text, 'please_bring');
    expect(children[0].style?.fontSize, 12);
    expect(children[0].style?.fontWeight, FontWeight.w400);
    expect(children[0].style?.color, _theme().textTheme.titleLarge?.color);
    expect(children[1].text, '150.50EGP');
    expect(children[1].style?.fontSize, 12);
    expect(children[1].style?.fontWeight, FontWeight.w600);
    expect(children[2].text, 'in_change_when_making_the_delivery');
    expect(children[2].style?.fontSize, 12);
    expect(children[2].style?.fontWeight, FontWeight.w400);

    harness.details.setDetails([_detailsModel(bringChangeAmountCurrency: '10')]);
    await tester.pump();
    final updated = tester
        .widgetList<RichText>(find.byType(RichText))
        .where((widget) => widget.text.toPlainText().contains('please_bring'))
        .single;
    expect(updated.text.toPlainText(),
        'please_bring10.00EGPin_change_when_making_the_delivery');

    harness.details.setDetails([_detailsModel()]);
    await tester.pump();
    expect(find.text('change_request'), findsNothing);
  });

  testWidgets('reactive updates rebuild the consumer when details change',
      (tester) async {
    final harness = await _pump(
      tester,
      orderVerification: 1,
      details: [_detailsModel(orderType: 'regular', verificationCode: 'FIRST')],
    );
    expect(find.text('FIRST'), findsOneWidget);

    harness.details.setDetails([
      _detailsModel(orderType: 'POS', verificationCode: 'SECOND'),
    ]);
    await tester.pump();

    expect(find.text('FIRST'), findsNothing);
    expect(find.text('SECOND'), findsNothing);
    expect(find.text('pos_order_small'), findsOneWidget);
    expect(find.text('order_verification_code'), findsNothing);
  });
}
