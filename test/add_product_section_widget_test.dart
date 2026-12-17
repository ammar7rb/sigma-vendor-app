import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sixvalley_vendor_app/features/addProduct/widgets/add_product_section_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';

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

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash(this.config) : super(serviceInterface: _SplashService());

  ConfigModel? config;

  @override
  ConfigModel? get configModel => config;
}

ThemeData _theme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A428A)),
      primaryColor: const Color(0xFF1A428A),
      cardColor: Colors.white,
      hintColor: const Color(0xFF667085),
      dividerColor: const Color(0xFFDDDDDD),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF101828)),
        headlineLarge: TextStyle(color: Color(0xFF344054)),
      ),
    );

Future<_Splash> _pump(
  WidgetTester tester,
  Widget child, {
  int? aiFeatureActive = 0,
  bool withConfig = true,
}) async {
  final config = withConfig
      ? (ConfigModel(
          currencyModel: 'single_currency',
          decimalPointSettings: 2,
        )..isAiFeatureActive = aiFeatureActive)
      : null;
  final splash = _Splash(config);
  addTearDown(splash.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [_KeyLabelsDelegate()],
      theme: _theme(),
      home: Scaffold(body: child),
    ),
  ));
  await tester.pump();
  return splash;
}

void main() {
  testWidgets('section renders title, required mark, subtitle, button and children',
      (tester) async {
    await _pump(
      tester,
      const AddProductSectionWidget(
        title: 'General info',
        subTitle: 'Fill the required fields',
        isRequired: true,
        button: Text('Action'),
        childrenPadding: 12,
        childrens: [Text('Child A'), Text('Child B')],
      ),
    );

    expect(find.text('General info'), findsOneWidget);
    expect(find.text(' *'), findsOneWidget);
    expect(find.text('Fill the required fields'), findsOneWidget);
    expect(find.text('Action'), findsOneWidget);
    expect(find.text('Child A'), findsOneWidget);
    expect(find.text('Child B'), findsOneWidget);
    expect(find.byType(Shimmer), findsNothing);

    final outerContainer = tester.widget<Container>(find.descendant(
      of: find.byType(AddProductSectionWidget),
      matching: find.byType(Container),
    ).first);
    expect(
      outerContainer.margin,
      const EdgeInsets.symmetric(horizontal: 20),
    );
    final decoration = outerContainer.decoration! as BoxDecoration;
    expect(decoration.color, Colors.white);
    expect(decoration.borderRadius, BorderRadius.circular(AppDesign.radiusLarge));
    final border = decoration.border! as Border;
    expect(border.top.color, const Color(0xFFDDDDDD).withValues(alpha: .45));
    expect(border.top.width, 1);
    expect(decoration.boxShadow, hasLength(1));
    expect(decoration.boxShadow!.single.blurRadius, 18);
    expect(decoration.boxShadow!.single.offset, const Offset(0, 5));

    final material = tester.widget<Material>(find.descendant(
      of: find.byType(AddProductSectionWidget),
      matching: find.byType(Material),
    ));
    expect(material.type, MaterialType.transparency);

    final titleText = tester.widget<Text>(find.text('General info'));
    expect(titleText.style?.fontSize, 16);
    expect(titleText.style?.fontWeight, FontWeight.w600);
    expect(titleText.style?.color, const Color(0xFF101828));
    expect(titleText.overflow, TextOverflow.ellipsis);
    final requiredText = tester.widget<Text>(find.text(' *'));
    expect(requiredText.style?.color, _theme().colorScheme.error);
    expect(requiredText.style?.fontSize, 14);

    final subtitleText =
        tester.widget<Text>(find.text('Fill the required fields'));
    expect(subtitleText.maxLines, 4);
    expect(subtitleText.style?.fontSize, 12);
    expect(subtitleText.style?.color, const Color(0xFF344054));

    final childrenPadding = tester.widget<Padding>(find.ancestor(
      of: find.text('Child A'),
      matching: find.byType(Padding),
    ).first);
    expect(
      childrenPadding.padding,
      const EdgeInsets.symmetric(horizontal: 12),
    );
  });

  testWidgets('section hides ai widget unless feature active and widget provided',
      (tester) async {
    await _pump(
      tester,
      const AddProductSectionWidget(
        title: 'AI section',
        aiWidget: Text('AI helper'),
        childrens: [Text('Body')],
      ),
      aiFeatureActive: 0,
    );
    expect(find.text('AI helper'), findsNothing);

    await _pump(
      tester,
      const AddProductSectionWidget(
        title: 'AI section',
        aiWidget: Text('AI helper'),
        childrens: [Text('Body')],
      ),
      aiFeatureActive: 1,
    );
    expect(find.text('AI helper'), findsOneWidget);

    await _pump(
      tester,
      const AddProductSectionWidget(
        title: 'AI section',
        childrens: [Text('Body')],
      ),
      aiFeatureActive: 1,
    );
    expect(find.text('AI helper'), findsNothing);
  });

  testWidgets('section handles missing title, subtitle, button and config',
      (tester) async {
    await _pump(
      tester,
      const AddProductSectionWidget(
        childrens: [Text('Only body')],
      ),
      withConfig: false,
    );
    expect(find.text('Only body'), findsOneWidget);
    expect(find.byType(Row), findsNothing);

    await _pump(
      tester,
      const AddProductSectionWidget(
        title: 'With custom style',
        subTitle: 'Styled subtitle',
        titleStyle: TextStyle(color: Colors.purple, fontSize: 11),
        isRequired: true,
        childrens: [Text('Body')],
      ),
      withConfig: false,
    );
    expect(find.text('With custom style'), findsOneWidget);
    expect(find.text(' *'), findsOneWidget);
    final subtitle = tester.widget<Text>(find.text('Styled subtitle'));
    expect(subtitle.style?.color, Colors.purple);
    expect(subtitle.style?.fontSize, 11);
  });

  testWidgets('undecorated section has no decoration and title mark optional',
      (tester) async {
    await _pump(
      tester,
      const AddProductSectionWidget(
        title: 'Plain',
        isDecoration: false,
        childrens: [Text('Body')],
      ),
    );

    expect(find.text('Plain'), findsOneWidget);
    expect(find.text(' *'), findsNothing);
    final outerContainer = tester.widget<Container>(find.descendant(
      of: find.byType(AddProductSectionWidget),
      matching: find.byType(Container),
    ).first);
    expect(outerContainer.decoration, isNull);
  });

  testWidgets('ai generating state overlays shimmer on children', (tester) async {
    await _pump(
      tester,
      const AddProductSectionWidget(
        title: 'Generating',
        isAiGenerating: true,
        childrens: [Text('Body')],
      ),
    );

    expect(find.text('Body'), findsOneWidget);
    expect(find.byType(Shimmer), findsOneWidget);
    final shimmer = tester.widget<Shimmer>(find.byType(Shimmer));
    final gradient = shimmer.gradient as LinearGradient;
    expect(gradient.colors.first, const Color(0xFF667085).withValues(alpha: 0.18));
    expect(gradient.colors[2], const Color(0xFF667085).withValues(alpha: 0.06));
    expect(shimmer.child, isA<Container>());
  });

  testWidgets('shimmer wrapper shows only child when inactive and overlays opacity when active',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: _theme(),
      home: const Scaffold(
        body: ShimmerOverlayWrapper(
          isActive: false,
          child: Text('Wrapped'),
        ),
      ),
    ));
    expect(find.text('Wrapped'), findsOneWidget);
    expect(find.byType(Shimmer), findsNothing);
    final inactiveStack = tester.widget<Stack>(find.descendant(
      of: find.byType(ShimmerOverlayWrapper),
      matching: find.byType(Stack),
    ));
    expect(inactiveStack.children, hasLength(1));

    await tester.pumpWidget(MaterialApp(
      theme: _theme(),
      home: const Scaffold(
        body: ShimmerOverlayWrapper(
          isActive: true,
          opacity: 0.5,
          baseColor: Colors.red,
          highlightColor: Colors.blue,
          child: Text('Wrapped'),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('Wrapped'), findsOneWidget);
    expect(find.byType(Shimmer), findsOneWidget);
    final activeStack = tester.widget<Stack>(find.descendant(
      of: find.byType(ShimmerOverlayWrapper),
      matching: find.byType(Stack),
    ));
    expect(activeStack.children, hasLength(2));
    final opacity = tester.widget<Opacity>(find.byType(Opacity));
    expect(opacity.opacity, 0.5);
    final positioned = activeStack.children.last as Positioned;
    expect(positioned.left, 0);
    expect(positioned.top, 0);
    expect(positioned.right, 0);
    expect(positioned.bottom, 0);
    final shimmer = tester.widget<Shimmer>(find.byType(Shimmer));
    final gradient = shimmer.gradient as LinearGradient;
    expect(gradient.colors.first, const Color(0xFF667085).withValues(alpha: 0.18));
    expect(gradient.colors[2], const Color(0xFF667085).withValues(alpha: 0.06));
  });
}
