import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_asset_image_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_confirmation_dialog_widget.dart';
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

ThemeData _theme() => ThemeData(
      primaryColor: const Color(0xFF1A428A),
      cardColor: Colors.white,
      hintColor: const Color(0xFF667085),
      highlightColor: const Color(0xFFF2F4F7),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF101828)),
        headlineMedium: TextStyle(color: Color(0xFF101828)),
      ),
    );

Widget _app(Widget home) => MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [_KeyLabelsDelegate()],
      theme: _theme(),
      home: home,
    );

Future<void> _pumpDialog(WidgetTester tester, Widget dialog) async {
  await tester.pumpWidget(_app(Scaffold(body: Center(child: dialog))));
}

void main() {
  testWidgets('empty highlight cannot stall the description', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RichDescriptionWidget(
      description: 'ABC DEF', highlightTexts: ['', 'DEF'],
    )));
    expect(find.text('ABC DEF', findRichText: true), findsOneWidget);
  });

  testWidgets('confirmation dialog shows content and fires both callbacks',
      (tester) async {
    var yesCalls = 0;
    var noCalls = 0;
    await _pumpDialog(
      tester,
      CustomConfirmationDialogWidget(
        icon: 'assets/images/delete_product.png',
        title: 'Delete product',
        description: 'This cannot be undone',
        yesButtonText: 'Delete',
        noButtonText: 'Keep',
        onYesPressed: () => yesCalls++,
        onNoPressed: () => noCalls++,
      ),
    );

    expect(find.byType(Dialog), findsOneWidget);
    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.clipBehavior, Clip.antiAliasWithSaveLayer);
    expect(dialog.insetPadding, const EdgeInsets.all(30.0));
    expect(dialog.shape, isA<RoundedRectangleBorder>());
    final iconFinder = find.byWidgetPredicate((widget) =>
        widget is CustomAssetImageWidget &&
        widget.image == 'assets/images/delete_product.png' &&
        widget.height == 50 &&
        widget.width == 50);
    expect(iconFinder, findsOneWidget);
    expect(find.text('Delete product'), findsOneWidget);
    expect(find.text('This cannot be undone'), findsOneWidget);
    expect(find.text('Keep'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.tap(find.text('Keep'));
    await tester.pump();

    expect(yesCalls, 1);
    expect(noCalls, 1);
    expect(find.byType(CustomConfirmationDialogWidget), findsOneWidget);
  });

  testWidgets('loading state disables close and both buttons and shows spinner',
      (tester) async {
    var yesCalls = 0;
    var noCalls = 0;
    await _pumpDialog(
      tester,
      CustomConfirmationDialogWidget(
        title: 'Saving',
        description: 'Please wait',
        yesButtonText: 'Save',
        noButtonText: 'Cancel',
        isLoading: true,
        onYesPressed: () => yesCalls++,
        onNoPressed: () => noCalls++,
      ),
    );

    expect(find.text('Save'), findsNothing);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator));
    expect(spinner.strokeWidth, 2);
    expect(spinner.color, Colors.white);

    final buttons = tester
        .widgetList<ElevatedButton>(find.byType(ElevatedButton))
        .toList();
    expect(buttons, hasLength(2));
    expect(buttons.every((button) => button.onPressed == null), isTrue);

    final closeGesture = tester.widget<GestureDetector>(find.ancestor(
      of: find.byIcon(Icons.close),
      matching: find.byType(GestureDetector),
    ));
    expect(closeGesture.onTap, isNull);
    final closeIcon = tester.widget<Icon>(find.byIcon(Icons.close));
    expect(closeIcon.color, const Color(0xFF667085));

    await tester.tap(find.text('Cancel'));
    await tester.pump();

    expect(yesCalls, 0);
    expect(noCalls, 0);
  });

  testWidgets('close button and default no action dismiss the dialog',
      (tester) async {
    await tester.pumpWidget(_app(Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => CustomConfirmationDialogWidget(
                title: 'Confirm',
                description: 'Body',
                onYesPressed: () {},
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    )));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(CustomConfirmationDialogWidget), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(CustomConfirmationDialogWidget), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(CustomConfirmationDialogWidget), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'No'));
    await tester.pumpAndSettle();
    expect(find.byType(CustomConfirmationDialogWidget), findsNothing);
  });

  testWidgets('RichDescriptionWidget renders plain text without highlights',
      (tester) async {
    await tester.pumpWidget(_app(const Scaffold(
      body: RichDescriptionWidget(
        description: 'Plain description',
        textAlign: TextAlign.left,
      ),
    )));

    final text = tester.widget<Text>(find.byType(Text));
    expect(text.data, 'Plain description');
    expect(text.textAlign, TextAlign.left);
    expect(text.style?.fontSize, 14);
    expect(text.style?.height, 1.4);
    expect(text.style?.color, const Color(0xFF667085));
  });

  testWidgets('RichDescriptionWidget treats empty highlight list as plain text',
      (tester) async {
    await tester.pumpWidget(_app(const Scaffold(
      body: RichDescriptionWidget(
        description: 'Plain description',
        highlightTexts: <String>[],
      ),
    )));

    final text = tester.widget<Text>(find.byType(Text));
    expect(text.data, 'Plain description');
    expect(text.textAlign, TextAlign.center);
  });

  testWidgets('RichDescriptionWidget highlights earliest matches in order',
      (tester) async {
    await tester.pumpWidget(_app(const Scaffold(
      body: RichDescriptionWidget(
        description: 'alpha beta gamma',
        highlightTexts: <String>['beta', 'alpha'],
      ),
    )));

    final richText = tester.widget<RichText>(find.descendant(
      of: find.byType(RichDescriptionWidget),
      matching: find.byType(RichText),
    ));
    expect(richText.textAlign, TextAlign.center);
    final root = richText.text as TextSpan;
    expect(root.style?.fontSize, 14);
    expect(root.style?.height, 1.4);
    expect(root.style?.fontFamily, 'Roboto');
    expect(root.style?.color, const Color(0xFF667085));

    final spans = root.children!.cast<TextSpan>();
    expect(spans.map((span) => span.text).toList(),
        ['alpha', ' ', 'beta', ' gamma']);
    expect(spans[0].style?.fontWeight, FontWeight.bold);
    expect(spans[0].style?.color, const Color(0xFF101828));
    expect(spans[1].style, isNull);
    expect(spans[2].style?.fontWeight, FontWeight.bold);
    expect(spans[3].style, isNull);
  });

  testWidgets('RichDescriptionWidget keeps first highlight on ties and repeats',
      (tester) async {
    await tester.pumpWidget(_app(const Scaffold(
      body: RichDescriptionWidget(
        description: 'ab ab',
        highlightTexts: <String>['ab', 'aba'],
        textAlign: TextAlign.left,
      ),
    )));

    final richText = tester.widget<RichText>(find.descendant(
      of: find.byType(RichDescriptionWidget),
      matching: find.byType(RichText),
    ));
    expect(richText.textAlign, TextAlign.left);
    final root = richText.text as TextSpan;
    final spans = root.children!.cast<TextSpan>();
    expect(spans.map((span) => span.text).toList(), ['ab', ' ', 'ab']);
    expect(spans[0].style?.fontWeight, FontWeight.bold);
    expect(spans[1].style, isNull);
    expect(spans[2].style?.fontWeight, FontWeight.bold);
  });

  testWidgets('RichDescriptionWidget keeps text when no highlight matches',
      (tester) async {
    await tester.pumpWidget(_app(const Scaffold(
      body: RichDescriptionWidget(
        description: 'unchanged text',
        highlightTexts: <String>['missing'],
      ),
    )));

    final richText = tester.widget<RichText>(find.descendant(
      of: find.byType(RichDescriptionWidget),
      matching: find.byType(RichText),
    ));
    final root = richText.text as TextSpan;
    final spans = root.children!.cast<TextSpan>();
    expect(spans, hasLength(1));
    expect(spans.single.text, 'unchanged text');
    expect(spans.single.style, isNull);
  });
}
