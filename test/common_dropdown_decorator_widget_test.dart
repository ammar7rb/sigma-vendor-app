import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/dropdown_decorator_widget.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';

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
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A428A)),
      primaryColor: const Color(0xFF1A428A),
      cardColor: Colors.white,
      dividerColor: const Color(0xFFDDDDDD),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF101828)),
      ),
    );

Widget _app(Widget home) => MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [_KeyLabelsDelegate()],
      theme: _theme(),
      home: home,
    );

class _RecordingCanvas implements Canvas {
  final List<Invocation> invocations = [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    invocations.add(invocation);
    return null;
  }
}

void main() {
  testWidgets('decorator renders title, required marker and child',
      (tester) async {
    await tester.pumpWidget(_app(const Scaffold(
      body: SizedBox(
        width: 300,
        child: DropdownDecoratorWidget(
          title: 'category',
          isRequired: true,
          child: SizedBox(height: 40, child: Text('selected')),
        ),
      ),
    )));

    expect(find.text('category'), findsOneWidget);
    expect(find.text(' *'), findsOneWidget);
    expect(find.text('selected'), findsOneWidget);

    final context = tester.element(find.byType(DropdownDecoratorWidget));
    final theme = Theme.of(context);
    final style =
        robotoRegular.copyWith(color: theme.textTheme.bodyLarge?.color);
    final expectedWidth = const DropdownDecoratorWidget(child: SizedBox())
        .getTextWidth('category', style);

    final customPaint = tester.widget<CustomPaint>(find.descendant(
      of: find.byType(DropdownDecoratorWidget),
      matching: find.byType(CustomPaint),
    ));
    final painter = customPaint.painter! as GapBorderPainter;
    expect(painter.color, theme.primaryColor.withValues(alpha: .25));
    expect(painter.strokeWidth, .5);
    expect(painter.radius, Dimensions.radiusDefault);
    expect(painter.gapStart, 15);
    expect(painter.gapWidth, closeTo(expectedWidth + 10, 0.0001));

    final positioned = tester.widget<Positioned>(find.descendant(
      of: find.byType(DropdownDecoratorWidget),
      matching: find.byType(Positioned),
    ));
    expect(positioned.top, 0);
    expect(positioned.left, Dimensions.paddingSizeDefault);

    final titleText = tester.widget<Text>(find.text('category'));
    expect(titleText.style?.color, theme.textTheme.bodyLarge?.color);
    final requiredText = tester.widget<Text>(find.text(' *'));
    expect(requiredText.style?.color, theme.colorScheme.error);
    expect(requiredText.style?.fontSize, Dimensions.fontSizeDefault);

    final stack = tester.widget<Stack>(find.descendant(
      of: find.byType(DropdownDecoratorWidget),
      matching: find.byType(Stack),
    ));
    expect(stack.children, hasLength(2));

    final innerPadding = tester.widget<Padding>(find.descendant(
      of: find.byType(DropdownDecoratorWidget),
      matching: find.byType(Padding),
    ).last);
    expect(
      innerPadding.padding,
      const EdgeInsets.symmetric(horizontal: Dimensions.paddingEye),
    );
  });

  testWidgets('decorator without title has no gap or title row', (tester) async {
    await tester.pumpWidget(_app(const Scaffold(
      body: SizedBox(
        width: 200,
        child: DropdownDecoratorWidget(
          title: '',
          child: SizedBox(height: 30, child: Text('value')),
        ),
      ),
    )));

    expect(find.text(' *'), findsNothing);
    expect(find.text('value'), findsOneWidget);
    final stack = tester.widget<Stack>(find.descendant(
      of: find.byType(DropdownDecoratorWidget),
      matching: find.byType(Stack),
    ));
    expect(stack.children, hasLength(1));
    final customPaint = tester.widget<CustomPaint>(find.descendant(
      of: find.byType(DropdownDecoratorWidget),
      matching: find.byType(CustomPaint),
    ));
    final painter = customPaint.painter! as GapBorderPainter;
    expect(painter.gapWidth, 0);
  });

  testWidgets('decorator title without required flag hides the asterisk',
      (tester) async {
    await tester.pumpWidget(_app(const Scaffold(
      body: DropdownDecoratorWidget(
        title: 'city',
        child: SizedBox(height: 30, child: Text('Cairo')),
      ),
    )));

    expect(find.text('city'), findsOneWidget);
    expect(find.text(' *'), findsNothing);
  });

  test('getTextWidth measures left-to-right text width', () {
    const widget = DropdownDecoratorWidget(child: SizedBox());
    const style = TextStyle(fontSize: 16);
    final painter = TextPainter(
      text: const TextSpan(text: 'Hello', style: style),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout();
    expect(widget.getTextWidth('Hello', style), painter.size.width);
    expect(widget.getTextWidth('', style), 0);
  });

  test('GapBorderPainter draws rounded border with a gap', () {
    final painter = GapBorderPainter(
      color: const Color(0xFFD32F2F),
      strokeWidth: 2,
      radius: 10,
      gapStart: 15,
      gapWidth: 30,
    );
    final canvas = _RecordingCanvas();
    painter.paint(canvas, const Size(200, 60));

    final drawPath =
        canvas.invocations.singleWhere((call) => call.memberName == #drawPath);
    final path = drawPath.positionalArguments[0] as Path;
    final paint = drawPath.positionalArguments[1] as Paint;
    expect(paint.color.a, closeTo(1.0, 0.001));
    expect(paint.color.r, closeTo(0xD3 / 255, 0.001));
    expect(paint.color.g, closeTo(0x2F / 255, 0.001));
    expect(paint.color.b, closeTo(0x2F / 255, 0.001));
    expect(paint.style, PaintingStyle.stroke);
    expect(paint.strokeWidth, 2);

    final bounds = path.getBounds();
    expect(bounds.left, closeTo(0, 0.001));
    expect(bounds.top, closeTo(0, 0.001));
    expect(bounds.right, closeTo(200, 0.001));
    expect(bounds.bottom, closeTo(60, 0.001));

    final metrics = path.computeMetrics().toList();
    expect(metrics, hasLength(2));
    final firstBounds = metrics[0].extractPath(0, metrics[0].length).getBounds();
    expect(firstBounds.right, closeTo(15, 0.001));
    final secondStart = metrics[1].getTangentForOffset(0)!.position;
    expect(secondStart.dx, closeTo(45, 0.001));
    expect(secondStart.dy, closeTo(0, 0.001));
  });

  test('GapBorderPainter always asks to repaint', () {
    final painter = GapBorderPainter(
      color: Colors.blue,
      strokeWidth: 1,
      radius: 4,
      gapStart: 10,
      gapWidth: 0,
    );
    final other = GapBorderPainter(
      color: Colors.blue,
      strokeWidth: 1,
      radius: 4,
      gapStart: 10,
      gapWidth: 0,
    );
    expect(painter.shouldRepaint(other), isTrue);
  });
}
