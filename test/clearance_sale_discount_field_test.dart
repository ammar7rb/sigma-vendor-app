import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/features/clearance_sale/widgets/clearance_product_distount_text_field_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;
import 'package:sixvalley_vendor_app/utill/images.dart';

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
  _Splash() : super(serviceInterface: _SplashService());

  @override
  CurrencyList? get myCurrency =>
      CurrencyList(code: 'EGP', symbol: 'EGP', exchangeRate: 1);
}

class _LtrLocalizationController extends LocalizationController {
  _LtrLocalizationController({required super.sharedPreferences});

  @override
  bool get isLtr => true;
}

ThemeData _theme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A428A)),
      primaryColor: const Color(0xFF1A428A),
      cardColor: Colors.white,
      hintColor: const Color(0xFF667085),
      highlightColor: const Color(0xFFF2F4F7),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF101828)),
      ),
    );

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool ltr = false,
  GlobalKey<FormState>? formKey,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final splash = _Splash();
  final localization = ltr
      ? _LtrLocalizationController(sharedPreferences: prefs)
      : LocalizationController(sharedPreferences: prefs);
  addTearDown(splash.dispose);
  addTearDown(localization.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<LocalizationController>.value(value: localization),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [_KeyLabelsDelegate()],
      theme: _theme(),
      home: Scaffold(
        body: formKey == null ? child : Form(key: formKey, child: child),
      ),
    ),
  ));
  await tester.pump();
}

TextField _field(WidgetTester tester) {
  return tester.widget<TextField>(find.descendant(
    of: find.byType(ClearanceProductDiscountTextFieldWidget),
    matching: find.byType(TextField),
  ));
}

void main() {
  testWidgets('amount badge toggles to percent and reports selection',
      (tester) async {
    final changed = <String>[];
    await _pump(
      tester,
      ClearanceProductDiscountTextFieldWidget(
        hintText: 'Discount',
        isClearanceDiscountAmount: true,
        onDiscountTypeChanged: changed.add,
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('EGP'), findsOneWidget);
    expect(find.text('%'), findsNothing);
    expect(find.byIcon(Icons.keyboard_arrow_down_sharp), findsOneWidget);

    final suffixContainer = tester.widget<Container>(find
        .descendant(
          of: find.byType(ClearanceProductDiscountTextFieldWidget),
          matching: find.byType(Container),
        )
        .last);
    expect(suffixContainer.constraints?.minHeight, 50);
    expect(suffixContainer.constraints?.maxHeight, 50);
    final suffixDecoration = suffixContainer.decoration! as BoxDecoration;
    expect(
      suffixDecoration.color,
      const Color(0xFF667085).withValues(alpha: 0.15),
    );
    expect(
      suffixDecoration.borderRadius,
      const BorderRadius.only(
        topRight: Radius.circular(8),
        bottomRight: Radius.circular(8),
      ),
    );

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_sharp));
    await tester.pumpAndSettle();
    expect(find.text('%'), findsOneWidget);
    expect(find.text('EGP'), findsNWidgets(2));

    await tester.tap(find.text('%'));
    await tester.pumpAndSettle();
    expect(changed, ['percent']);
    expect(find.text('%'), findsOneWidget);
    expect(find.text('EGP'), findsNothing);

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_sharp));
    await tester.pumpAndSettle();
    expect(find.text('EGP'), findsOneWidget);
    expect(find.text('%'), findsNWidgets(2));
    await tester.tap(find.text('EGP'));
    await tester.pumpAndSettle();

    expect(changed, ['percent', 'amount']);
    expect(find.text('EGP'), findsOneWidget);
    expect(find.text('%'), findsNothing);
  });

  testWidgets('initial percent badge ignores selecting the same type',
      (tester) async {
    final changed = <String>[];
    await _pump(
      tester,
      ClearanceProductDiscountTextFieldWidget(
        isClearanceDiscountAmount: false,
        onDiscountTypeChanged: changed.add,
      ),
    );

    expect(find.text('%'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_sharp));
    await tester.pumpAndSettle();
    expect(find.text('EGP'), findsOneWidget);
    expect(find.text('%'), findsNWidgets(2));
    await tester.tap(find.text('%').last);
    await tester.pumpAndSettle();
    expect(changed, isEmpty);
    expect(find.text('%'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_sharp));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EGP'));
    await tester.pumpAndSettle();
    expect(changed, ['amount']);
    expect(find.text('EGP'), findsOneWidget);
  });

  testWidgets('same-type selection is a no-op from the amount state',
      (tester) async {
    final changed = <String>[];
    await _pump(
      tester,
      ClearanceProductDiscountTextFieldWidget(
        isClearanceDiscountAmount: true,
        onDiscountTypeChanged: changed.add,
      ),
    );
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_sharp));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EGP').last);
    await tester.pumpAndSettle();
    expect(changed, isEmpty);
    expect(find.text('EGP'), findsOneWidget);
  });

  testWidgets('validator runs only when enabled and respects empty input',
      (tester) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      ClearanceProductDiscountTextFieldWidget(
        controller: controller,
        isValidator: true,
        validatorMessage: 'Required field',
      ),
      formKey: formKey,
    );

    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Required field'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '12');
    await tester.pump();
    expect(formKey.currentState!.validate(), isTrue);
    await tester.pump();
    expect(find.text('Required field'), findsNothing);

    await _pump(
      tester,
      const ClearanceProductDiscountTextFieldWidget(isValidator: false),
      formKey: formKey,
    );
    controller.text = '';
    formKey.currentState!.reset();
    expect(formKey.currentState!.validate(), isTrue);
  });

  testWidgets('field configuration applies length, actions, formatters and focus',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final nextNode = FocusNode();
    addTearDown(nextNode.dispose);
    final submitted = <String>[];
    final changed = <String>[];
    await _pump(
      tester,
      Column(children: [
        ClearanceProductDiscountTextFieldWidget(
          controller: controller,
          hintText: 'Phone',
          isPhoneNumber: true,
          isPassword: true,
          textInputAction: TextInputAction.done,
          nextNode: nextNode,
          onChanged: changed.add,
          onFieldSubmit: submitted.add,
        ),
        Focus(focusNode: nextNode, child: const SizedBox()),
      ]),
    );

    var field = _field(tester);
    expect(field.maxLines, 1);
    expect(field.maxLength, 15);
    expect(field.obscureText, isTrue);
    expect(field.enabled, isTrue);
    expect(field.keyboardType, TextInputType.text);
    expect(field.textInputAction, TextInputAction.done);
    expect(field.decoration?.hintText, 'Phone');
    expect(field.decoration?.counterText, '');
    expect(field.decoration?.isDense, isTrue);
    expect(field.decoration?.alignLabelWithHint, isTrue);
    expect(field.decoration?.filled, isFalse);
    expect(field.decoration?.errorStyle?.height, 1.5);
    expect(field.inputFormatters, hasLength(1));

    await tester.enterText(find.byType(TextFormField), '12a+3');
    await tester.pump();
    expect(controller.text, '12+3');
    expect(changed, ['12+3']);
    field.onSubmitted!('12+3');
    await tester.pump();
    expect(submitted, ['12+3']);
    expect(nextNode.hasPrimaryFocus, isFalse);

    await _pump(
      tester,
      Column(children: [
        ClearanceProductDiscountTextFieldWidget(
          maxLine: 4,
          maxSize: 8,
          textInputType: TextInputType.phone,
          nextNode: nextNode,
        ),
        Focus(focusNode: nextNode, child: const SizedBox()),
      ]),
    );
    field = _field(tester);
    expect(field.maxLines, 4);
    expect(field.maxLength, 8);
    expect(field.obscureText, isFalse);
    expect(field.inputFormatters, hasLength(1));
    expect(field.onSubmitted, isNotNull);
    field.onSubmitted!('');
    await tester.pump();
    expect(nextNode.hasPrimaryFocus, isTrue);

    await _pump(
      tester,
      const ClearanceProductDiscountTextFieldWidget(
        idDate: true,
        isAmount: true,
      ),
    );
    field = _field(tester);
    expect(field.enabled, isFalse);
    expect(field.keyboardType, TextInputType.number);
    expect(field.inputFormatters, hasLength(1));
    await tester.pump();
  });

  testWidgets('amount and full number formatters filter input', (tester) async {
    final amountController = TextEditingController();
    addTearDown(amountController.dispose);
    await _pump(
      tester,
      ClearanceProductDiscountTextFieldWidget(
        controller: amountController,
        isAmount: true,
      ),
    );
    await tester.enterText(find.byType(TextFormField), '12a.3b');
    await tester.pump();
    expect(amountController.text, '12.3');

    final wholeController = TextEditingController();
    addTearDown(wholeController.dispose);
    await _pump(
      tester,
      ClearanceProductDiscountTextFieldWidget(
        controller: wholeController,
        isFullNumber: true,
      ),
    );
    final field = _field(tester);
    expect(field.keyboardType, TextInputType.text);
    expect(field.inputFormatters, hasLength(1));
    await tester.enterText(find.byType(TextFormField), '12.3a');
    await tester.pump();
    expect(wholeController.text, '123');
  });

  testWidgets('decorations follow formProduct, border and position options',
      (tester) async {
    await _pump(
      tester,
      ClearanceProductDiscountTextFieldWidget(
        hintText: 'Price',
        formProduct: true,
        border: true,
        required: true,
        focusBorder: false,
        showBorder: true,
        fillColor: Colors.amber,
        borderColor: Colors.red,
      ),
    );

    final field = _field(tester);
    final decoration = field.decoration!;
    expect(decoration.filled, isTrue);
    expect(decoration.fillColor, Colors.amber);
    expect(decoration.hintText, 'Price');
    expect(decoration.focusedBorder, isNull);
    expect(decoration.border, InputBorder.none);
    final enabledBorder = decoration.enabledBorder as OutlineInputBorder;
    expect(enabledBorder.borderRadius, BorderRadius.circular(8));
    expect(enabledBorder.borderSide.color, Colors.red);
    expect(enabledBorder.borderSide.width, 0);
    expect(decoration.prefixIconConstraints?.minWidth, 20);
    expect(decoration.prefixIconConstraints?.minHeight, 20);
    expect(decoration.suffixIconConstraints?.minWidth, 40);
    expect(decoration.suffixIconConstraints?.minHeight, 20);
    expect(decoration.prefixIcon, isA<SizedBox>());
    expect(decoration.contentPadding,
        const EdgeInsets.symmetric(vertical: 10.0, horizontal: 10));

    final label = decoration.label! as Text;
    final labelSpan = label.textSpan! as TextSpan;
    final labelChildren = labelSpan.children!.cast<TextSpan>();
    expect(labelChildren[0].text, 'Price');
    expect(labelChildren[0].style?.fontSize, 16);
    expect(
      labelChildren[0].style?.color,
      const Color(0xFF667085).withValues(alpha: .75),
    );
    expect(labelChildren[1].text, ' *');
    expect(labelChildren[1].style?.fontSize, 16);
    expect(labelChildren[1].style?.color, _theme().colorScheme.error);

    await _pump(
      tester,
      const ClearanceProductDiscountTextFieldWidget(
        hintText: 'Plain',
        border: true,
        focusBorder: true,
        showBorder: false,
        borderColor: Colors.blue,
        variant: true,
      ),
    );
    final plain = _field(tester).decoration!;
    expect(plain.label, isNull);
    expect(plain.filled, isFalse);
    final focused = plain.focusedBorder as OutlineInputBorder;
    expect(focused.borderSide.color, Colors.blue);
    final border = plain.border as OutlineInputBorder;
    expect(border.borderRadius, BorderRadius.circular(8));
    expect(border.borderSide.color, Colors.blue);
    expect(border.borderSide.width, .75);
    final plainEnabled = plain.enabledBorder as OutlineInputBorder;
    expect(plainEnabled.borderSide.color, Colors.blue);
    expect(plainEnabled.borderSide.width, .75);
    expect(plain.prefixIconConstraints?.minWidth, 5);
    expect(plain.suffixIconConstraints?.minWidth, 5);
    expect(plain.contentPadding,
        const EdgeInsets.symmetric(vertical: 10.0, horizontal: 0));

    await _pump(
      tester,
      const ClearanceProductDiscountTextFieldWidget(
        hintText: 'Plain',
        isPos: true,
      ),
    );
    final pos = _field(tester).decoration!;
    expect(pos.label, isNull);
    expect(pos.border, InputBorder.none);
    expect(pos.enabledBorder, isNull);
    expect(pos.suffixIconConstraints?.minWidth, 0);
    final posFocused = pos.focusedBorder as OutlineInputBorder;
    expect(posFocused.borderSide.color, const Color(0x261455AC));
  });

  testWidgets('prefix icon padding follows text direction', (tester) async {
    await _pump(
      tester,
      const ClearanceProductDiscountTextFieldWidget(
        prefixIconImage: Images.placeholderImage,
      ),
      ltr: true,
    );
    var decoration = _field(tester).decoration!;
    var prefix = decoration.prefixIcon! as Padding;
    expect(prefix.padding, const EdgeInsets.fromLTRB(0, 0, 10, 0));
    final iconContainer = prefix.child! as Container;
    expect(iconContainer.padding, const EdgeInsets.all(13));
    final containerDecoration = iconContainer.decoration! as BoxDecoration;
    expect(
      containerDecoration.color,
      const Color(0xFF1A428A).withValues(alpha: .135),
    );
    final image = iconContainer.child! as Image;
    expect(image.width, 20);
    expect(image.height, 20);
    expect((image.image as AssetImage).assetName, Images.placeholderImage);

    await _pump(
      tester,
      const ClearanceProductDiscountTextFieldWidget(
        prefixIconImage: Images.placeholderImage,
      ),
      ltr: false,
    );
    decoration = _field(tester).decoration!;
    prefix = decoration.prefixIcon! as Padding;
    expect(prefix.padding, const EdgeInsets.fromLTRB(10, 0, 0, 0));
  });
}
