import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/textfeild/custom_text_feild_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/response_model.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/bank_info/controllers/bank_info_controller.dart';
import 'package:sixvalley_vendor_app/features/bank_info/domain/services/bank_info_service_interface.dart';
import 'package:sixvalley_vendor_app/features/bank_info/screens/bank_editing_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_body.dart';
import 'package:sixvalley_vendor_app/features/profile/domain/models/profile_info.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';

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

class _BankService extends Fake implements BankInfoServiceInterface {
  final List<ProfileInfoModel> updateModels = [];
  final List<ProfileBody> updateBodies = [];
  final List<String> updateTokens = [];
  ProfileInfoModel? bankList;
  Completer<ResponseModel>? updateCompleter;
  ResponseModel updateResponse = ResponseModel(true, 'ok');

  @override
  Future<dynamic> getBankList() => Future.value(bankList);

  @override
  Future<dynamic> updateBank(
      ProfileInfoModel userInfoModel, ProfileBody seller, String token) {
    updateModels.add(userInfoModel);
    updateBodies.add(seller);
    updateTokens.add(token);
    if (updateCompleter != null) {
      return updateCompleter!.future;
    }
    return Future.value(updateResponse);
  }
}

class _Auth extends Fake with ChangeNotifier implements AuthController {
  @override
  String getUserToken() => 'vendor-token';
}

class _Profile extends Fake with ChangeNotifier implements ProfileController {
  @override
  ProfileInfoModel? get userInfoModel => ProfileInfoModel(
        fName: 'Sara',
        lName: 'Ali',
        image: 'avatar.png',
      );
}

class _Harness {
  _Harness({
    required this.service,
    required this.bank,
    required this.profile,
    required this.auth,
    required this.theme,
    required this.localization,
  });

  final _BankService service;
  final BankInfoController bank;
  final _Profile profile;
  final _Auth auth;
  final ThemeController theme;
  final LocalizationController localization;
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

Future<_Harness> _pump(
  WidgetTester tester, {
  ProfileInfoModel? sellerModel,
  ProfileInfoModel? initialBankInfo,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final service = _BankService();
  final bank = BankInfoController(bankInfoServiceInterface: service);
  final profile = _Profile();
  final auth = _Auth();
  final theme = ThemeController(sharedPreferences: null);
  final localization = LocalizationController(sharedPreferences: prefs);
  addTearDown(bank.dispose);
  addTearDown(profile.dispose);
  addTearDown(auth.dispose);
  addTearDown(theme.dispose);
  addTearDown(localization.dispose);

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<BankInfoController>.value(value: bank),
      ChangeNotifierProvider<ProfileController>.value(value: profile),
      ChangeNotifierProvider<AuthController>.value(value: auth),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<LocalizationController>.value(value: localization),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: _theme(),
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
      ],
      home: const Scaffold(body: Center(child: Text('root'))),
    ),
  ));
  await tester.pump();
  if (initialBankInfo != null) {
    service.bankList = initialBankInfo;
    await bank.getBankInfo(navigatorKey.currentContext!);
  }
  navigatorKey.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => BankEditingScreen(sellerModel: sellerModel)));
  await tester.pumpAndSettle();
  return _Harness(
    service: service,
    bank: bank,
    profile: profile,
    auth: auth,
    theme: theme,
    localization: localization,
  );
}

List<CustomTextFieldWidget> _fields(WidgetTester tester) => tester
    .widgetList<CustomTextFieldWidget>(find.byType(CustomTextFieldWidget))
    .toList();

Future<void> _clearSnackBars(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders prefilled bank fields with labels and focus chain',
      (tester) async {
    final seller = ProfileInfoModel(
      bankName: 'NBE',
      branch: 'Dokki',
      holderName: 'Sara Ali',
      accountNo: '123456',
    );
    await _pump(tester, sellerModel: seller);

    expect(tester.takeException(), isNull);
    expect(find.text('bank_info'), findsOneWidget);
    for (final key in [
      'holder_name',
      'bank_name',
      'branch_name',
      'account_no',
      'save',
    ]) {
      expect(find.text(key), findsOneWidget, reason: key);
    }

    final fields = _fields(tester);
    expect(fields, hasLength(4));
    expect(fields[0].hintText, 'holder_name_hint');
    expect(fields[0].controller?.text, 'Sara Ali');
    expect(fields[0].textInputType, TextInputType.text);
    expect(fields[0].textInputAction, TextInputAction.next);
    expect(fields[0].nextNode, same(fields[1].focusNode));
    expect(fields[0].border, isTrue);

    expect(fields[1].hintText, 'bank_name_hint');
    expect(fields[1].controller?.text, 'NBE');
    expect(fields[1].textInputType, TextInputType.text);
    expect(fields[1].textInputAction, TextInputAction.next);
    expect(fields[1].nextNode, same(fields[2].focusNode));

    expect(fields[2].hintText, 'branch_name_hint');
    expect(fields[2].controller?.text, 'Dokki');
    expect(fields[2].textInputType, TextInputType.text);
    expect(fields[2].textInputAction, TextInputAction.next);
    expect(fields[2].nextNode, isNull);

    expect(fields[3].hintText, 'account_no_hint');
    expect(fields[3].controller?.text, '123456');
    expect(fields[3].textInputType, TextInputType.number);
    expect(fields[3].textInputAction, TextInputAction.done);
    expect(fields[3].nextNode, isNull);

    final save = tester.widget<CustomButtonWidget>(
        find.byType(CustomButtonWidget));
    expect(save.btnTxt, 'save');
    expect(save.onTap, isNotNull);
    expect(save.isLoading, isFalse);
  });

  testWidgets('unchanged bank data shows change_something and skips request',
      (tester) async {
    final bank = ProfileInfoModel(
      bankName: 'NBE',
      branch: 'Dokki',
      holderName: 'Sara Ali',
      accountNo: '123456',
    );
    final harness = await _pump(
      tester,
      sellerModel: bank,
      initialBankInfo: bank,
    );

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();

    expect(find.text('change_something'), findsOneWidget);
    expect(harness.service.updateModels, isEmpty);

    // Unchanged check wins even when all fields are blank.
    await _clearSnackBars(tester);
    final blank = ProfileInfoModel(
      bankName: '',
      branch: '',
      holderName: '',
      accountNo: '',
    );
    await _pump(tester, sellerModel: blank, initialBankInfo: blank);
    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    expect(find.text('change_something'), findsOneWidget);
    expect(find.text('enter_bank_name'), findsNothing);
  });

  testWidgets('blank bank name shows enter_bank_name', (tester) async {
    final harness = await _pump(
      tester,
      sellerModel: ProfileInfoModel(
          bankName: '', branch: 'Dokki', holderName: 'Sara', accountNo: '1'),
    );
    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    expect(find.text('enter_bank_name'), findsOneWidget);
    expect(harness.service.updateModels, isEmpty);
  });

  testWidgets('blank branch shows enter_branch_name', (tester) async {
    final harness = await _pump(
      tester,
      sellerModel: ProfileInfoModel(
          bankName: 'NBE', branch: '', holderName: 'Sara', accountNo: '1'),
    );
    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    expect(find.text('enter_branch_name'), findsOneWidget);
    expect(harness.service.updateModels, isEmpty);
  });

  testWidgets('blank holder shows enter_holder_name', (tester) async {
    final harness = await _pump(
      tester,
      sellerModel: ProfileInfoModel(
          bankName: 'NBE', branch: 'Dokki', holderName: '', accountNo: '1'),
    );
    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    expect(find.text('enter_holder_name'), findsOneWidget);
    expect(harness.service.updateModels, isEmpty);
  });

  testWidgets('whitespace-only account shows enter_account_no', (tester) async {
    final harness = await _pump(
      tester,
      sellerModel: ProfileInfoModel(
          bankName: 'NBE', branch: 'Dokki', holderName: 'Sara', accountNo: '   '),
    );
    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    expect(find.text('enter_account_no'), findsOneWidget);
    expect(harness.service.updateModels, isEmpty);
  });

  testWidgets('all blank fields report bank name first', (tester) async {
    final harness = await _pump(tester, sellerModel: null);
    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();
    expect(find.text('enter_bank_name'), findsOneWidget);
    expect(harness.service.updateModels, isEmpty);
  });

  testWidgets('valid save shows loading, sends raw texts and pops on success',
      (tester) async {
    final initial = ProfileInfoModel(
      bankName: 'Old Bank',
      branch: 'Old Branch',
      holderName: 'Old Holder',
      accountNo: '111',
    );
    final harness = await _pump(
      tester,
      sellerModel: initial,
      initialBankInfo: initial,
    );
    harness.service.updateCompleter = Completer<ResponseModel>();

    await tester.enterText(find.byType(TextFormField).at(0), ' New Holder ');
    await tester.enterText(find.byType(TextFormField).at(1), ' New Bank ');
    await tester.enterText(find.byType(TextFormField).at(2), ' New Branch ');
    await tester.enterText(find.byType(TextFormField).at(3), ' 998877 ');
    await tester.pump();

    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(CustomButtonWidget), findsNothing);
    expect(harness.service.updateModels, hasLength(1));
    expect(harness.service.updateModels.single, same(initial));
    expect(harness.service.updateModels.single.bankName, ' New Bank ');
    expect(harness.service.updateModels.single.branch, ' New Branch ');
    expect(harness.service.updateModels.single.holderName, ' New Holder ');
    expect(harness.service.updateModels.single.accountNo, ' 998877 ');
    expect(harness.service.updateTokens, ['vendor-token']);
    final body = harness.service.updateBodies.single;
    expect(body.sMethod, '_put');
    expect(body.fName, 'Sara');
    expect(body.lName, 'Ali');
    expect(body.image, 'avatar.png');
    expect(body.bankName, ' New Bank ');
    expect(body.branch, ' New Branch ');
    expect(body.accountNo, ' 998877 ');
    expect(body.holderName, ' New Holder ');

    harness.service.updateCompleter!.complete(ResponseModel(true, 'ok'));
    await tester.pumpAndSettle();

    expect(find.byType(BankEditingScreen), findsNothing);
    expect(find.text('root'), findsOneWidget);
  });

  testWidgets('failed save keeps screen open and shows response message',
      (tester) async {
    final initial = ProfileInfoModel(
      bankName: 'Old Bank',
      branch: 'Old Branch',
      holderName: 'Old Holder',
      accountNo: '111',
    );
    final harness = await _pump(
      tester,
      sellerModel: initial,
      initialBankInfo: initial,
    );
    harness.service.updateResponse = ResponseModel(false, 'Update failed');

    await tester.enterText(find.byType(TextFormField).at(1), 'New Bank');
    await tester.tap(find.byType(CustomButtonWidget));
    await tester.pumpAndSettle();

    expect(harness.service.updateModels, hasLength(1));
    expect(find.text('Update failed'), findsOneWidget);
    expect(find.byType(BankEditingScreen), findsOneWidget);
    expect(find.byType(CustomButtonWidget), findsOneWidget);
  });

  testWidgets('disposes all focus nodes when the screen is unmounted',
      (tester) async {
    await _pump(tester, sellerModel: null);
    final fields = _fields(tester);
    final nodes = fields.map((field) => field.focusNode!).toList();
    expect(nodes.toSet(), hasLength(4));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    for (var i = 0; i < nodes.length; i++) {
      expect(() => nodes[i].addListener(() {}), throwsFlutterError,
          reason: 'focus node $i must be disposed with the screen');
    }
  });
}
