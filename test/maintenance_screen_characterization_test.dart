import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/maintenance/maintenance_screen.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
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
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _SplashServiceFake implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashFake extends SplashController {
  _SplashFake(this._config) : super(serviceInterface: _SplashServiceFake());
  ConfigModel? _config;
  bool initResult = true;
  int initCalls = 0;
  final List<BuildContext> contexts = [];
  int removeCalls = 0;

  set config(ConfigModel? value) => _config = value;

  @override
  ConfigModel? get configModel => _config;

  @override
  Future<bool> initConfig() async {
    initCalls++;
    return initResult;
  }

  @override
  void setMaintenanceContext(BuildContext context) {
    contexts.add(context);
  }

  @override
  void removeMaintenanceContext() {
    removeCalls++;
  }
}

ConfigModel _config({
  MaintenanceMessages? messages,
  int maintenanceStatus = 1,
  String? companyPhone = '0100000000',
  String? companyEmail = 'help@sigma.test',
}) {
  final config = ConfigModel(
    companyPhone: companyPhone,
    companyEmail: companyEmail,
  );
  config.maintenanceModeData = MaintenanceMode(
    maintenanceStatus: maintenanceStatus,
    maintenanceMessages: messages,
  );
  return config;
}

Future<void> _pump(WidgetTester tester, _SplashFake splash) async {
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const MaintenanceScreen(),
    ),
  ));
  await tester.pump();
}

void main() {
  testWidgets('renders custom maintenance message, body and contact section',
      (tester) async {
    final splash = _SplashFake(_config(
      messages: MaintenanceMessages(
        businessNumber: 1,
        businessEmail: 1,
        maintenanceMessage: 'Custom Title',
        messageBody: 'Custom Body',
      ),
    ));
    addTearDown(splash.dispose);
    await _pump(tester, splash);

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Custom Title'), findsOneWidget);
    expect(find.text('Custom Body'), findsOneWidget);
    expect(find.text('maintenance_title'), findsNothing);
    expect(find.text('maintenance_body'), findsNothing);
    expect(find.text('any_query_feel_free_to_call'), findsOneWidget);
    expect(find.text('0100000000'), findsOneWidget);
    expect(find.text('help@sigma.test'), findsOneWidget);
    expect(splash.contexts, hasLength(1));

    final popScopeFinder = find.byWidgetPredicate((w) => w is PopScope);
    expect(popScopeFinder, findsOneWidget);
    final dynamic popScope = tester.widget(popScopeFinder);
    popScope.onPopInvokedWithResult(false, null);
    expect(splash.removeCalls, 1);
  });

  testWidgets('unmounting the screen clears the stored maintenance context',
      (tester) async {
    final splash = _SplashFake(_config(
      messages: MaintenanceMessages(maintenanceMessage: 'Title'),
    ));
    addTearDown(splash.dispose);
    await _pump(tester, splash);
    expect(splash.contexts, hasLength(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(splash.removeCalls, 1);
  });

  testWidgets('falls back to default title and body when messages are null',
      (tester) async {
    final splash = _SplashFake(_config(messages: null));
    addTearDown(splash.dispose);
    await _pump(tester, splash);

    expect(find.text('maintenance_title'), findsOneWidget);
    expect(find.text('maintenance_body'), findsOneWidget);
    expect(find.text('any_query_feel_free_to_call'), findsNothing);
    expect(find.text('0100000000'), findsNothing);
    expect(find.text('help@sigma.test'), findsNothing);
  });

  testWidgets('empty message and body hide both custom and default texts',
      (tester) async {
    final splash = _SplashFake(_config(
      messages: MaintenanceMessages(
        businessNumber: 0,
        businessEmail: 0,
        maintenanceMessage: '',
        messageBody: '',
      ),
    ));
    addTearDown(splash.dispose);
    await _pump(tester, splash);

    expect(find.text('maintenance_title'), findsNothing);
    expect(find.text('maintenance_body'), findsNothing);
    expect(find.text('any_query_feel_free_to_call'), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('contact section shows when only one contact flag is enabled',
      (tester) async {
    final splash = _SplashFake(_config(
      messages: MaintenanceMessages(
        businessNumber: 1,
        businessEmail: 0,
        maintenanceMessage: 'Only Phone',
        messageBody: 'Body',
      ),
    ));
    addTearDown(splash.dispose);
    await _pump(tester, splash);

    expect(find.text('Only Phone'), findsOneWidget);
    expect(find.text('any_query_feel_free_to_call'), findsOneWidget);
    expect(find.text('0100000000'), findsOneWidget);
    expect(find.text('help@sigma.test'), findsOneWidget);

    final splash2 = _SplashFake(_config(
      messages: MaintenanceMessages(
        businessNumber: 0,
        businessEmail: 0,
        maintenanceMessage: 'No Contact',
        messageBody: 'Body',
      ),
    ));
    addTearDown(splash2.dispose);
    await _pump(tester, splash2);
    expect(find.text('No Contact'), findsOneWidget);
    expect(find.text('any_query_feel_free_to_call'), findsNothing);
  });

  testWidgets('resumed lifecycle reloads config and only navigates when open',
      (tester) async {
    final splash = _SplashFake(_config(
      maintenanceStatus: 1,
      messages: MaintenanceMessages(maintenanceMessage: 'Title'),
    ));
    addTearDown(splash.dispose);
    await _pump(tester, splash);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(splash.initCalls, 1);
    expect(find.byType(MaintenanceScreen), findsOneWidget);

    // Failed reload keeps the screen.
    splash.initResult = false;
    splash.config = _config(maintenanceStatus: 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(splash.initCalls, 2);
    expect(find.byType(MaintenanceScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Successful reload while still in maintenance stays on the screen.
    splash.initResult = true;
    splash.config = _config(maintenanceStatus: 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(splash.initCalls, 3);
    expect(find.byType(MaintenanceScreen), findsOneWidget);
  });
}
