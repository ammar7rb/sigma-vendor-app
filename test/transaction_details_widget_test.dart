import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/bottom_sheet_topbar_widget.dart';
import 'package:sixvalley_vendor_app/features/shipping/controllers/shipping_controller.dart';
import 'package:sixvalley_vendor_app/features/transaction/domain/models/transaction_model.dart';
import 'package:sixvalley_vendor_app/features/transaction/widgets/transaction_details_widget.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';
import 'package:sixvalley_vendor_app/features/wallet/domain/services/wallet_service_interface.dart';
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
  bool shouldReload(_KeyLabelsDelegate oldDelegate) => false;
}

class _WalletServiceFake implements WalletServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ShippingControllerFake extends ChangeNotifier
    implements ShippingController {
  @override
  bool get isLoading => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const Color _primary = Color(0xFF1A428A);

Widget _wrap(
  TransactionModel model, {
  required WalletController wallet,
  required ShippingController shipping,
  Route<dynamic>? route,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<WalletController>.value(value: wallet),
      ChangeNotifierProvider<ShippingController>.value(value: shipping),
    ],
    child: MaterialApp(
      theme: ThemeData(primaryColor: _primary),
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: route == null
          ? Scaffold(
              body: SingleChildScrollView(
                child: TransactionDetailsWidget(transactionModel: model),
              ),
            )
          : null,
      onGenerateRoute: route == null ? null : (_) => route,
    ),
  );
}

TransactionModel _transaction({
  int? approved = 1,
  double? amount = 120.5,
  String? note,
  String? createdAt,
}) =>
    TransactionModel(
      id: 7,
      sellerId: 2,
      amount: amount,
      approved: approved,
      transactionNote: note,
      createdAt: createdAt,
    );

bool _hasContainerColor(WidgetTester tester, Color color) {
  return tester
      .widgetList<Container>(find.byType(Container))
      .any((container) {
    final decoration = container.decoration;
    return decoration is BoxDecoration && decoration.color == color;
  });
}

void main() {
  late WalletController wallet;
  late _ShippingControllerFake shipping;

  setUp(() {
    wallet = WalletController(walletServiceInterface: _WalletServiceFake());
    shipping = _ShippingControllerFake();
  });

  tearDown(() {
    wallet.dispose();
    shipping.dispose();
  });

  testWidgets('approved withdrawal shows amount, status, time and approve note',
      (tester) async {
    const createdAt = '2026-12-10T13:00:00.000';
    final model = _transaction(
      approved: 1,
      note: 'تم التحويل',
      createdAt: createdAt,
    );
    await tester.pumpWidget(_wrap(model, wallet: wallet, shipping: shipping));

    final time = DateConverter.toLocalFormattedDateTime(createdAt);
    expect(tester.takeException(), isNull);
    expect(find.text('withdraw_request'), findsOneWidget);
    expect(find.text('withdraw_amount : \$120.5'), findsOneWidget);
    expect(find.text('request_time : $time'), findsOneWidget);
    expect(find.text('approved'), findsOneWidget);
    expect(find.text('approve_note : تم التحويل'), findsOneWidget);
    expect(find.text('delete_request'), findsNothing);
    expect(find.text('edit_info_bt'), findsNothing);
    expect(_hasContainerColor(tester, Colors.green.withAlpha(50)), isTrue);
    expect(find.byType(BottomSheetTopBarWidget), findsOneWidget);
  });

  testWidgets('denied withdrawal shows denied status and denied note',
      (tester) async {
    final model = _transaction(approved: 2, note: 'بيانات غير صحيحة');
    await tester.pumpWidget(_wrap(model, wallet: wallet, shipping: shipping));

    expect(find.text('denied'), findsOneWidget);
    expect(find.text('denied_note : بيانات غير صحيحة'), findsOneWidget);
    expect(_hasContainerColor(tester, Colors.red.withAlpha(50)), isTrue);
    expect(find.text('delete_request'), findsNothing);
  });

  testWidgets('approved transaction hides note when empty', (tester) async {
    final model = _transaction(approved: 1, note: '');
    await tester.pumpWidget(_wrap(model, wallet: wallet, shipping: shipping));

    expect(find.text('approved'), findsOneWidget);
    expect(find.textContaining('approve_note'), findsNothing);
    expect(find.textContaining('denied_note'), findsNothing);
  });

  testWidgets('missing created time renders the legacy null marker',
      (tester) async {
    final model = _transaction(createdAt: null);
    await tester.pumpWidget(_wrap(model, wallet: wallet, shipping: shipping));

    expect(find.text('request_time : null'), findsOneWidget);
  });

  testWidgets('pending withdrawal offers delete and edit actions only',
      (tester) async {
    final model = _transaction(approved: 0, note: 'ملاحظة مخفية');
    await tester.pumpWidget(_wrap(model, wallet: wallet, shipping: shipping));

    expect(find.text('pending'), findsOneWidget);
    expect(_hasContainerColor(tester, _primary.withAlpha(50)), isTrue);
    expect(find.text('delete_request'), findsOneWidget);
    expect(find.text('edit_info_bt'), findsOneWidget);
    expect(find.textContaining('approve_note'), findsNothing);
    expect(find.textContaining('ملاحظة مخفية'), findsNothing);
  });

  testWidgets('unknown approval value falls back to pending label',
      (tester) async {
    final model = _transaction(approved: null);
    await tester.pumpWidget(_wrap(model, wallet: wallet, shipping: shipping));

    expect(find.text('pending'), findsOneWidget);
    expect(find.text('denied'), findsNothing);
  });

  testWidgets('tapping delete request pops the sheet and opens confirmation',
      (tester) async {
    final model = _transaction(approved: 0);
    final route = MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: Align(
                  alignment: Alignment.topCenter,
                  child: TransactionDetailsWidget(transactionModel: model),
                ),
              ),
            )),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.pumpWidget(_wrap(model, wallet: wallet, shipping: shipping, route: route));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('delete_request'), findsOneWidget);

    await tester.tap(find.text('delete_request'));
    await tester.pumpAndSettle();

    expect(find.text('are_you_sure_you_want'), findsOneWidget);
    expect(find.text('yes'), findsOneWidget);
    expect(find.text('no'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
