import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_tax_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/tax_vat_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/ai/domain/models/image_response_model.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/auction_ai_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/add_auction_info_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_image_analyze_bottom_sheet.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart' as cfg;
import 'package:sixvalley_vendor_app/helper/date_converter.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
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

String _tr(String key) => _labels.translate(key) ?? key;

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  _FakeSplash({bool aiEnabled = false})
      : _config = cfg.ConfigModel(
          currencyModel: 'single_currency',
          decimalPointSettings: 2,
        )..currencySymbolPosition = 'left' {
    _config.isAiFeatureActive = aiEnabled ? 1 : 0;
  }

  final cfg.ConfigModel _config;

  @override
  cfg.ConfigModel get configModel => _config;

  @override
  cfg.CurrencyList get myCurrency =>
      cfg.CurrencyList(id: 1, code: 'EGP', symbol: 'EGP', exchangeRate: 1.0);

  @override
  cfg.CurrencyList get usdCurrency =>
      cfg.CurrencyList(id: 2, code: 'USD', symbol: '\$', exchangeRate: 1.0);
}

class _TaxService extends Fake implements AddProductServiceInterface {
  @override
  Future<dynamic> getTaxVatList() async {
    return ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/tax'),
      statusCode: 200,
      data: [
        {'id': 1, 'name': 'VAT', 'tax_rate': '14'},
        {'id': 2, 'name': 'Shipping Tax', 'tax_rate': '5'},
      ],
    ));
  }
}

class _FakeAiController extends Fake
    with ChangeNotifier
    implements AuctionAiController {
  final List<String> calls = [];
  XFile? pickedLogoValue;
  bool imageLoadingValue = false;
  XFile? nextPicked;
  ImageResponseModel? generateResult;
  Future<ImageResponseModel?>? generateFuture;
  int generateCalls = 0;
  final List<Map<String, dynamic>> pageSetupCalls = [];

  @override
  XFile? get pickedLogo => pickedLogoValue;

  @override
  bool get imageLoading => imageLoadingValue;

  @override
  void setRequestType(bool type, {bool willUpdate = true}) {
    calls.add('setRequestType:$type:$willUpdate');
  }

  @override
  void removeImage({bool willUpdate = true}) {
    calls.add('removeImage:$willUpdate');
    pickedLogoValue = null;
  }

  @override
  void pickImage() {
    calls.add('pickImage');
    if (nextPicked != null) {
      pickedLogoValue = nextPicked;
      notifyListeners();
    }
  }

  @override
  Future<ImageResponseModel?> generateAndSetDataFromImage({
    required XFile image,
    List<cfg.Language>? languageList,
    TabController? tabController,
    List<TextEditingController>? nameControllerList,
  }) async {
    generateCalls++;
    calls.add('generateAndSetDataFromImage:${image.path}');
    if (generateFuture != null) return generateFuture;
    return generateResult;
  }

  @override
  Future<void> generateAuctionPageSetupFromImage({
    required String title,
    required String langCode,
    required List<TextEditingController> nameControllerList,
    required List<TextEditingController> descriptionControllerList,
    required TabController? tabController,
    VoidCallback? onResultsReady,
  }) async {
    pageSetupCalls.add({
      'title': title,
      'langCode': langCode,
      'nameControllerList': nameControllerList,
      'descriptionControllerList': descriptionControllerList,
      'tabController': tabController,
      'onResultsReady': onResultsReady,
    });
  }
}

Widget _app(
  Widget home, {
  bool aiEnabled = false,
  AddProductTaxController? taxController,
  AuctionAiController? aiController,
}) {
  final providers = <SingleChildWidget>[
    ChangeNotifierProvider<SplashController>.value(
        value: _FakeSplash(aiEnabled: aiEnabled)),
  ];
  if (taxController != null) {
    providers.add(
        ChangeNotifierProvider<AddProductTaxController>.value(value: taxController));
  }
  if (aiController != null) {
    providers.add(
        ChangeNotifierProvider<AuctionAiController>.value(value: aiController));
  }
  return MultiProvider(
    providers: providers,
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.light().copyWith(
          primary: const Color(0xFF112233),
          secondary: const Color(0xFF223344),
          error: const Color(0xFF445566),
        ),
      ),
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

Future<AddProductTaxController> _taxController() async {
  final controller = AddProductTaxController(addProductServiceInterface: _TaxService());
  await controller.getTaxVatList();
  return controller;
}

Future<void> _largeSurface(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

class _AddInfoHost extends StatelessWidget {
  final TextEditingController startPrice;
  final TextEditingController minIncrement;
  final TextEditingController maxDecrement;
  final DateTime? startTime;
  final DateTime? endTime;
  final ValueChanged<DateTime?> onStart;
  final ValueChanged<DateTime?> onEnd;
  final ValueChanged<List<TaxVatModel>> onVatChanged;
  final tags_pkg.TextfieldTagsController tagsController;
  final bool isAiGenerating;
  final VoidCallback? onAiTap;
  final List<String> initialTags;

  const _AddInfoHost({
    required this.startPrice,
    required this.minIncrement,
    required this.maxDecrement,
    required this.onStart,
    required this.onEnd,
    required this.onVatChanged,
    required this.tagsController,
    this.startTime,
    this.endTime,
    this.isAiGenerating = false,
    this.onAiTap,
    this.initialTags = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: AddAuctionInfoWidget(
          startPriceController: startPrice,
          minimumIncrementController: minIncrement,
          maximumDecrementController: maxDecrement,
          startTime: startTime,
          endTime: endTime,
          onStartTimeChanged: onStart,
          onEndTimeChanged: onEnd,
          onVatTaxChanged: onVatChanged,
          tagsController: tagsController,
          isAiGenerating: isAiGenerating,
          onAiTap: onAiTap,
          initialTags: initialTags,
        ),
      ),
    );
  }
}

void main() {
  group('AddAuctionInfoWidget', () {
    testWidgets('renders header, description, controllers, dates, tags and AI icon',
        (tester) async {
      await _largeSurface(tester);
      final tax = await _taxController();
      addTearDown(tax.dispose);
      final startPrice = TextEditingController(text: '100');
      final minIncrement = TextEditingController(text: '5');
      final maxDecrement = TextEditingController(text: '2');
      final tagsController = tags_pkg.TextfieldTagsController();
      final startTime = DateTime(2026, 1, 2, 10, 30);
      final endTime = DateTime(2026, 1, 3, 14, 45);
      var aiTaps = 0;
      addTearDown(() {
        startPrice.dispose();
        minIncrement.dispose();
        maxDecrement.dispose();
        tagsController.dispose();
      });

      await tester.pumpWidget(_app(
        _AddInfoHost(
          startPrice: startPrice,
          minIncrement: minIncrement,
          maxDecrement: maxDecrement,
          startTime: startTime,
          endTime: endTime,
          onStart: (_) {},
          onEnd: (_) {},
          onVatChanged: (_) {},
          tagsController: tagsController,
          initialTags: const ['t1', 't2'],
          isAiGenerating: false,
          onAiTap: () => aiTaps++,
        ),
        aiEnabled: true,
        taxController: tax,
      ));
      await tester.pump();
      await tester.pump();

      expect(find.text(_tr('auction_info')), findsOneWidget);
      expect(find.text(_tr('auction_info_description')), findsOneWidget);
      expect(find.text('100'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('${_tr('start_price')} *'), findsOneWidget);
      expect(find.text(DateConverter.formatAuctionDateTime(startTime)), findsOneWidget);
      expect(find.text(DateConverter.formatAuctionDateTime(endTime)), findsOneWidget);
      expect(find.text('t1'), findsOneWidget);
      expect(find.text('t2'), findsOneWidget);
      expect(find.text(_tr('select_tax_rate')), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);

      await tester.tap(find.byIcon(Icons.auto_awesome));
      expect(aiTaps, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hides AI action when feature disabled or callback missing',
        (tester) async {
      await _largeSurface(tester);
      final tax = await _taxController();
      addTearDown(tax.dispose);
      final startPrice = TextEditingController();
      final minIncrement = TextEditingController();
      final maxDecrement = TextEditingController();
      final tagsController = tags_pkg.TextfieldTagsController();
      addTearDown(() {
        startPrice.dispose();
        minIncrement.dispose();
        maxDecrement.dispose();
        tagsController.dispose();
      });

      await tester.pumpWidget(_app(
        _AddInfoHost(
          startPrice: startPrice,
          minIncrement: minIncrement,
          maxDecrement: maxDecrement,
          onStart: (_) {},
          onEnd: (_) {},
          onVatChanged: (_) {},
          tagsController: tagsController,
          onAiTap: () {},
        ),
        aiEnabled: false,
        taxController: tax,
      ));
      await tester.pump();
      expect(find.byIcon(Icons.auto_awesome), findsNothing);

      await tester.pumpWidget(_app(
        _AddInfoHost(
          startPrice: startPrice,
          minIncrement: minIncrement,
          maxDecrement: maxDecrement,
          onStart: (_) {},
          onEnd: (_) {},
          onVatChanged: (_) {},
          tagsController: tagsController,
        ),
        aiEnabled: true,
        taxController: tax,
      ));
      await tester.pump();
      expect(find.byIcon(Icons.auto_awesome), findsNothing);

      await tester.pumpWidget(_app(
        _AddInfoHost(
          startPrice: startPrice,
          minIncrement: minIncrement,
          maxDecrement: maxDecrement,
          onStart: (_) {},
          onEnd: (_) {},
          onVatChanged: (_) {},
          tagsController: tagsController,
          isAiGenerating: true,
          onAiTap: () {},
        ),
        aiEnabled: true,
        taxController: tax,
      ));
      await tester.pump();
      expect(find.text(_tr('generating')), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    });

    testWidgets('tax dropdown adds selection, chips remove it and All selects every rate',
        (tester) async {
      await _largeSurface(tester);
      final tax = await _taxController();
      addTearDown(tax.dispose);
      final startPrice = TextEditingController();
      final minIncrement = TextEditingController();
      final maxDecrement = TextEditingController();
      final tagsController = tags_pkg.TextfieldTagsController();
      final changes = <List<TaxVatModel>>[];
      addTearDown(() {
        startPrice.dispose();
        minIncrement.dispose();
        maxDecrement.dispose();
        tagsController.dispose();
      });

      await tester.pumpWidget(_app(
        _AddInfoHost(
          startPrice: startPrice,
          minIncrement: minIncrement,
          maxDecrement: maxDecrement,
          onStart: (_) {},
          onEnd: (_) {},
          onVatChanged: changes.add,
          tagsController: tagsController,
        ),
        taxController: tax,
      ));
      await tester.pump();

      await tester.tap(find.byType(DropdownButton<TaxVatModel>));
      await tester.pumpAndSettle();
      expect(find.text('VAT (14.0%)'), findsOneWidget);
      expect(find.text('Shipping Tax (5.0%)'), findsOneWidget);
      expect(find.text('All '), findsOneWidget);
      await tester.tap(find.text('VAT (14.0%)'));
      await tester.pumpAndSettle();

      expect(tax.selectedTaxList.map((t) => t.id).toList(), [1]);
      expect(changes.last.map((t) => t.id).toList(), [1]);
      expect(find.text('VAT (14.0%)'), findsOneWidget);
      expect(find.text(_tr('select_tax_rate')), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();
      expect(tax.selectedTaxList, isEmpty);
      expect(changes.last, isEmpty);
      expect(find.text('VAT (14.0%)'), findsNothing);

      await tester.tap(find.byType(DropdownButton<TaxVatModel>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All '));
      await tester.pumpAndSettle();
      expect(tax.selectedTaxList.map((t) => t.id).toList(), [1, 2]);
      expect(changes.last.map((t) => t.id).toList(), [1, 2]);
      expect(find.text('VAT (14.0%)'), findsOneWidget);
      expect(find.text('Shipping Tax (5.0%)'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pumpAndSettle();
      expect(changes.last.map((t) => t.id).toList(), [2]);
    });

    testWidgets('date and time picker confirms start and end selections',
        (tester) async {
      await _largeSurface(tester);
      final tax = await _taxController();
      addTearDown(tax.dispose);
      final startPrice = TextEditingController();
      final minIncrement = TextEditingController();
      final maxDecrement = TextEditingController();
      final tagsController = tags_pkg.TextfieldTagsController();
      DateTime? startPicked;
      DateTime? endPicked;
      addTearDown(() {
        startPrice.dispose();
        minIncrement.dispose();
        maxDecrement.dispose();
        tagsController.dispose();
      });

      await tester.pumpWidget(_app(
        _AddInfoHost(
          startPrice: startPrice,
          minIncrement: minIncrement,
          maxDecrement: maxDecrement,
          onStart: (value) => startPicked = value,
          onEnd: (value) => endPicked = value,
          onVatChanged: (_) {},
          tagsController: tagsController,
        ),
        taxController: tax,
      ));
      await tester.pump();

      final before = DateTime.now();
      await tester.tap(find.text('${_tr('start_time')} *'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(startPicked, isNotNull);
      expect(startPicked!.year, before.year);
      expect(startPicked!.month, before.month);
      expect(startPicked!.day, before.day);
      expect(endPicked, isNull);

      final mid = DateTime.now();
      await tester.tap(find.text('${_tr('end_time')} *'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(endPicked, isNotNull);
      expect(endPicked!.year, mid.year);
      expect(endPicked!.month, mid.month);
      expect(endPicked!.day, mid.day);
      expect(tester.takeException(), isNull);
    });

    testWidgets('cancelling the date picker leaves the selection unchanged',
        (tester) async {
      await _largeSurface(tester);
      final tax = await _taxController();
      addTearDown(tax.dispose);
      final startPrice = TextEditingController();
      final minIncrement = TextEditingController();
      final maxDecrement = TextEditingController();
      final tagsController = tags_pkg.TextfieldTagsController();
      var startCalls = 0;
      addTearDown(() {
        startPrice.dispose();
        minIncrement.dispose();
        maxDecrement.dispose();
        tagsController.dispose();
      });

      await tester.pumpWidget(_app(
        _AddInfoHost(
          startPrice: startPrice,
          minIncrement: minIncrement,
          maxDecrement: maxDecrement,
          onStart: (_) => startCalls++,
          onEnd: (_) {},
          onVatChanged: (_) {},
          tagsController: tagsController,
        ),
        taxController: tax,
      ));
      await tester.pump();

      await tester.tap(find.text('${_tr('start_time')} *'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(find.byType(TimePickerDialog), findsNothing);
      expect(startCalls, 0);
    });
  });

  group('AuctionImageAnalyzeBottomSheet', () {
    late Directory tempDir;
    late File pngFile;

    setUpAll(() {
      tempDir = Directory.systemTemp.createTempSync('auction_image_analyze_test');
      pngFile = File('${tempDir.path}${Platform.pathSeparator}picked.png');
      pngFile.writeAsBytesSync(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
      ));
    });

    tearDownAll(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    Future<void> openSheet(
      WidgetTester tester,
      _FakeAiController controller, {
      List<cfg.Language>? languageList,
      List<TextEditingController>? nameControllers,
      List<TextEditingController>? descriptionControllers,
      VoidCallback? onAutoFillApply,
    }) async {
      await _largeSurface(tester);
      await tester.pumpWidget(_app(
        const Scaffold(body: Center(child: Text('root-screen'))),
        aiController: controller,
      ));
      await tester.pump();
      navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Center(child: Text('generator-sheet'))),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: AuctionImageAnalyzeBottomSheet(
            languageList: languageList,
            nameControllerList: nameControllers,
            descriptionControllerList: descriptionControllers,
            onImageAutoFillApply: onAutoFillApply,
          ),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets('initState resets request type and clears previous image',
        (tester) async {
      final ai = _FakeAiController()..pickedLogoValue = XFile('old.png');
      await openSheet(tester, ai);

      expect(ai.calls.first, 'setRequestType:false:false');
      expect(ai.calls[1], 'removeImage:false');
      expect(ai.pickedLogo, isNull);
      expect(find.byType(AuctionImageAnalyzeBottomSheet), findsOneWidget);
    });

    testWidgets('renders titles, instructions, upload placeholder and action button',
        (tester) async {
      final ai = _FakeAiController();
      await openSheet(tester, ai);

      expect(find.text(_tr('upload_image')), findsNWidgets(2));
      expect(
          find.text(
              _tr('please_give_proper_image_to_generate_full_data_for_your_food')),
          findsOneWidget);
      expect(find.text(_tr('try_to_use_a_clean_and_avoid_blur_image')), findsOneWidget);
      expect(find.text(_tr('use_as_close_as_your_product_image')), findsOneWidget);
      expect(find.text(_tr('analyze_and_generate_content')), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.camera_fill), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsNothing);
      expect(find.text(_tr('generating')), findsNothing);

      // Tapping the upload area delegates picking to the controller.
      await tester.tap(find.byType(InkWell).last);
      await tester.pump();
      expect(ai.calls, contains('pickImage'));
    });

    testWidgets('loading state replaces the action button with generating row',
        (tester) async {
      final ai = _FakeAiController()..imageLoadingValue = true;
      await openSheet(tester, ai);

      expect(find.text(_tr('analyze_and_generate_content')), findsNothing);
      expect(find.text(_tr('generating')), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    });

    testWidgets('analyze without image shows upload snackbar and does not generate',
        (tester) async {
      final ai = _FakeAiController();
      await openSheet(tester, ai);

      await tester.tap(find.text(_tr('analyze_and_generate_content')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(_tr('please_upload_an_image')), findsOneWidget);
      expect(ai.generateCalls, 0);
    });

    testWidgets('picked image renders preview and generates, applies and pops twice',
        (tester) async {
      final ai = _FakeAiController()..nextPicked = XFile(pngFile.path);
      final nameControllers = [TextEditingController(text: 'name')];
      final descriptionControllers = [TextEditingController(text: 'desc')];
      addTearDown(() {
        for (final c in nameControllers) {
          c.dispose();
        }
        for (final c in descriptionControllers) {
          c.dispose();
        }
      });
      var autoFillApplied = 0;
      await openSheet(
        tester,
        ai,
        languageList: [cfg.Language(code: 'ar')],
        nameControllers: nameControllers,
        descriptionControllers: descriptionControllers,
        onAutoFillApply: () => autoFillApplied++,
      );

      await tester.tap(find.byType(InkWell).last);
      await tester.pump();
      expect(ai.calls, contains('pickImage'));
      expect(find.byType(Image), findsOneWidget);

      ai.generateResult = ImageResponseModel(
        success: true,
        data: ImageResponseData(data: 'Generated title'),
      );
      await tester.tap(find.text(_tr('analyze_and_generate_content')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(ai.generateCalls, 1);
      expect(ai.pageSetupCalls.length, 1);
      final call = ai.pageSetupCalls.single;
      expect(call['title'], 'Generated title');
      expect(call['langCode'], 'ar');
      expect(call['nameControllerList'], same(nameControllers));
      expect(call['descriptionControllerList'], same(descriptionControllers));
      expect(call['tabController'], isNull);
      expect(call['onResultsReady'], isNotNull);
      (call['onResultsReady'] as VoidCallback)();
      expect(autoFillApplied, 1);
      // Both the analyze sheet and the AI generator sheet were popped.
      expect(find.text('root-screen'), findsOneWidget);
      expect(find.byType(AuctionImageAnalyzeBottomSheet), findsNothing);
    });

    testWidgets('missing controllers skips page setup but still pops sheets',
        (tester) async {
      final ai = _FakeAiController()
        ..nextPicked = XFile(pngFile.path)
        ..generateResult = ImageResponseModel(
          success: true,
          data: ImageResponseData(data: 'Generated title'),
        );
      await openSheet(tester, ai);

      await tester.tap(find.byType(InkWell).last);
      await tester.pump();
      await tester.tap(find.text(_tr('analyze_and_generate_content')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(ai.generateCalls, 1);
      expect(ai.pageSetupCalls, isEmpty);
      expect(find.text('root-screen'), findsOneWidget);
    });

    testWidgets('null generation result keeps the sheet open and skips setup',
        (tester) async {
      final ai = _FakeAiController()..nextPicked = XFile(pngFile.path);
      final nameControllers = [TextEditingController()];
      final descriptionControllers = [TextEditingController()];
      addTearDown(() {
        for (final c in nameControllers) {
          c.dispose();
        }
        for (final c in descriptionControllers) {
          c.dispose();
        }
      });
      await openSheet(
        tester,
        ai,
        nameControllers: nameControllers,
        descriptionControllers: descriptionControllers,
      );

      await tester.tap(find.byType(InkWell).last);
      await tester.pump();
      await tester.tap(find.text(_tr('analyze_and_generate_content')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(ai.generateCalls, 1);
      expect(ai.pageSetupCalls, isEmpty);
      expect(find.byType(AuctionImageAnalyzeBottomSheet), findsOneWidget);
    });

    testWidgets('close icon pops the sheet', (tester) async {
      final ai = _FakeAiController();
      await openSheet(tester, ai);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byType(AuctionImageAnalyzeBottomSheet), findsNothing);
      expect(find.text('generator-sheet'), findsOneWidget);
    });

    testWidgets('closing the sheet while generating does not apply or pop underlying routes',
        (tester) async {
      final completer = Completer<ImageResponseModel?>();
      final ai = _FakeAiController()
        ..nextPicked = XFile(pngFile.path)
        ..generateFuture = completer.future;
      final nameControllers = [TextEditingController()];
      final descriptionControllers = [TextEditingController()];
      addTearDown(() {
        for (final c in nameControllers) {
          c.dispose();
        }
        for (final c in descriptionControllers) {
          c.dispose();
        }
      });
      await openSheet(
        tester,
        ai,
        nameControllers: nameControllers,
        descriptionControllers: descriptionControllers,
      );

      await tester.tap(find.byType(InkWell).last);
      await tester.pump();
      await tester.tap(find.text(_tr('analyze_and_generate_content')));
      await tester.pump();
      expect(ai.generateCalls, 1);

      // Close the sheet while the AI request is still in flight.
      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.byType(AuctionImageAnalyzeBottomSheet), findsNothing);
      expect(find.text('generator-sheet'), findsOneWidget);

      completer.complete(ImageResponseModel(
        success: true,
        data: ImageResponseData(data: 'Late title'),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(ai.pageSetupCalls, isEmpty);
      expect(find.text('generator-sheet'), findsOneWidget);
      expect(find.text('root-screen', skipOffstage: false), findsOneWidget);
    });
  });
}
