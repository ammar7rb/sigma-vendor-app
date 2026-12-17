import 'dart:io';

import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_asset_image_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attr.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attribute_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/addProduct/widgets/color_variation_image_widget.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/helper/color_helper.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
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
  bool shouldReload(_KeyLabelsDelegate oldDelegate) => false;
}

class _ProductService extends Fake implements AddProductServiceInterface {}

class _VariationController extends ChangeNotifier implements VariationController {
  _VariationController(this.attributes);

  final List<AttributeModel> attributes;

  @override
  List<AttributeModel>? get attributeList => attributes;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _TestImageController extends AddProductImageController {
  _TestImageController() : super(shopServiceInterface: _ProductService());

  final List<Map<String, Object?>> pickCalls = [];

  @override
  void pickImage(bool isLogo, bool isMeta, bool isRemove, int? index,
      {bool update = false, bool isAddProduct = false}) {
    pickCalls.add({
      'isLogo': isLogo,
      'isMeta': isMeta,
      'isRemove': isRemove,
      'index': index,
      'update': update,
      'isAddProduct': isAddProduct,
    });
  }
}

ThemeData _theme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A428A)),
      primaryColor: const Color(0xFF1A428A),
      cardColor: Colors.white,
      hintColor: const Color(0xFF667085),
      highlightColor: const Color(0xFFF2F4F7),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFF101828)),
        headlineMedium: TextStyle(color: Color(0xFF344054)),
        bodySmall: TextStyle(color: Color(0xFF475467)),
      ),
    );

AttributeModel _attribute({bool active = true, List<String?>? variants}) {
  return AttributeModel(
    attribute: Attr(id: 1, name: 'Color'),
    active: active,
    controller: TextEditingController(),
    variants: variants ?? <String?>['Red'],
  );
}

Future<_TestImageController> _pump(
  WidgetTester tester,
  List<AttributeModel> attributes,
  List<ImageModel> images, {
  Product? product,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final variation = _VariationController(attributes);
  final imageController = _TestImageController()..imagesWithColor = images;
  addTearDown(variation.dispose);
  addTearDown(imageController.dispose);
  for (final attribute in attributes) {
    addTearDown(attribute.controller.dispose);
  }
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<VariationController>.value(value: variation),
      ChangeNotifierProvider<AddProductImageController>.value(
          value: imageController),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [_KeyLabelsDelegate()],
      theme: _theme(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ColorVariationImageWidget(product: product),
        ),
      ),
    ),
  ));
  await tester.pump();
  return imageController;
}

void main() {
  testWidgets('hides grid when color attribute is inactive or has no variants',
      (tester) async {
    await _pump(tester, [_attribute(active: false)], const []);

    expect(find.text('colour_wise_images'), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
    final richText = tester.widget<RichText>(find.byWidgetPredicate(
      (widget) =>
          widget is RichText &&
          widget.text.toPlainText().contains('jpg_png_less_then_1_mb'),
    ));
    expect(richText.text.toPlainText(), 'jpg_png_less_then_1_mbratio_1_1');
    final root = richText.text as TextSpan;
    final spans = root.children!.cast<TextSpan>();
    expect(spans[0].text, 'jpg_png_less_then_1_mb');
    expect(spans[1].text, 'ratio_1_1');
    expect(root.style?.color, const Color(0xFF667085));
    expect(root.style?.fontSize, 12);

    await _pump(tester, [_attribute(variants: <String?>[])], const []);
    expect(find.byType(GridView), findsNothing);
  });

  testWidgets('color placeholder shows click to add and reports pick with update',
      (tester) async {
    final controller = await _pump(
      tester,
      [_attribute()],
      [
        ImageModel(color: '#FFFFFF', image: null),
      ],
    );

    expect(find.text('colour_wise_images'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.text('click_to_add'), findsOneWidget);
    expect(find.byType(DottedBorder), findsOneWidget);
    expect(find.byType(CustomImageWidget), findsNothing);

    final editImage = tester.widget<Image>(find.byWidgetPredicate((widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == Images.edit));
    expect(editImage.color, Colors.black);
    final editWrapper = tester.widget<Container>(find.ancestor(
      of: find.byWidget(editImage),
      matching: find.byType(Container),
    ).first);
    final decoration = editWrapper.decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFFFFFFFF));
    expect(decoration.borderRadius, BorderRadius.circular(20));
    final border = decoration.border! as Border;
    expect(border.top.color, ColorHelper.darken(const Color(0xFFFFFFFF), 0.10));
    expect(border.top.width, 1);
    expect(editWrapper.constraints?.minWidth, 25);
    expect(editWrapper.constraints?.maxWidth, 25);
    expect(editWrapper.constraints?.minHeight, 25);
    expect(editWrapper.constraints?.maxHeight, 25);
    expect(
      find.descendant(
        of: find.byWidget(editWrapper),
        matching: find.byWidgetPredicate((widget) =>
            widget is Padding && widget.padding == const EdgeInsets.all(8)),
      ),
      findsOneWidget,
    );

    final svg = tester.widget<CustomAssetImageWidget>(find.byWidgetPredicate(
        (widget) =>
            widget is CustomAssetImageWidget &&
            widget.image == Images.addImageIcon));
    expect(svg.height, 30);
    expect(svg.width, 30);
    expect(svg.color, const Color(0xFF667085).withValues(alpha: .7));

    await tester.tap(find.text('click_to_add'));
    await tester.pump();
    expect(controller.pickCalls, [
      {
        'isLogo': false,
        'isMeta': false,
        'isRemove': false,
        'index': 0,
        'update': false,
        'isAddProduct': false,
      }
    ]);

    await _pump(
      tester,
      [_attribute()],
      [
        ImageModel(color: '#000000', image: null),
      ],
      product: Product(id: 3),
    );
    final darkEditImage = tester.widget<Image>(find.byWidgetPredicate((widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == Images.edit));
    expect(darkEditImage.color, Colors.white);
  });

  testWidgets('editing color image shows network image and edit overlay',
      (tester) async {
    final controller = await _pump(
      tester,
      [_attribute()],
      [
        ImageModel(
          color: '#FFFFFF',
          image: null,
          colorImage: ColorImage(
            color: '#FFFFFF',
            imageName: ImageFullUrl(path: '/color.png', key: 'color.png'),
          ),
        ),
      ],
      product: Product(id: 4),
    );

    expect(find.text('click_to_add'), findsNothing);
    final image = tester.widget<CustomImageWidget>(find.byType(CustomImageWidget));
    expect(image.image, '/color.png');
    expect(image.width, closeTo(800 / 2.3, 0.01));
    expect(image.height, closeTo(800 / 2.3, 0.01));
    final editIcon = tester.widget<CustomAssetImageWidget>(find.byWidgetPredicate(
        (widget) =>
            widget is CustomAssetImageWidget &&
            widget.image == Images.editImageIcon));
    expect(editIcon.height, 25);
    expect(editIcon.width, 25);

    await tester.tap(find.byWidgetPredicate((widget) =>
        widget is CustomAssetImageWidget &&
        widget.image == Images.editImageIcon));
    await tester.pump();
    expect(controller.pickCalls.single['index'], 0);
    expect(controller.pickCalls.single['update'], false);
  });

  testWidgets('picked local image renders file image and edit badge',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('v07_variation_');
    addTearDown(() {
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final imageFile = File('${tempDir.path}/picked.png')
      ..writeAsBytesSync(File('assets/images/add.png').readAsBytesSync());

    final controller = await _pump(
      tester,
      [_attribute()],
      [
        ImageModel(
          color: '#000000',
          image: XFile(imageFile.path),
        ),
      ],
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();

    expect(find.text('click_to_add'), findsNothing);
    final image = tester.widget<Image>(find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is FileImage));
    final fileImage = image.image as FileImage;
    expect(fileImage.file.path, imageFile.path);
    expect(image.width, closeTo(800 / 2.3, 0.01));
    expect(image.height, closeTo(800 / 2.3, 0.01));
    expect(image.fit, BoxFit.cover);

    final dotted = tester.widget<DottedBorder>(find.byType(DottedBorder));
    expect(dotted.options, isA<RoundedRectDottedBorderOptions>());
    final options = dotted.options as RoundedRectDottedBorderOptions;
    expect(options.radius, const Radius.circular(15));
    expect(options.dashPattern, const [4, 5]);
    expect(options.color, const Color(0xFF667085));

    final editBadge = tester.widget<InkWell>(find.ancestor(
      of: find.byWidgetPredicate((widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == Images.edit),
      matching: find.byType(InkWell),
    ).first);
    expect(editBadge.splashColor, Colors.transparent);
    await tester.tap(find.byWidgetPredicate((widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == Images.edit));
    await tester.pump();
    expect(controller.pickCalls.single['index'], 0);
    expect(controller.pickCalls.single['update'], false);

    final editIcon = tester.widget<CustomAssetImageWidget>(find.byWidgetPredicate(
        (widget) =>
            widget is CustomAssetImageWidget &&
            widget.image == Images.editImageIcon));
    expect(editIcon.height, 25);
  });

  testWidgets('color entry without color or local image shows placeholder',
      (tester) async {
    await _pump(
      tester,
      [_attribute()],
      [
        ImageModel(color: null, image: null),
      ],
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.text('click_to_add'), findsOneWidget);
    final editImage = tester.widget<Image>(find.byWidgetPredicate((widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == Images.edit));
    expect(editImage.color, Colors.white);
    final editWrapper = tester.widget<Container>(find.ancestor(
      of: find.byWidget(editImage),
      matching: find.byType(Container),
    ).first);
    final decoration = editWrapper.decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFF000000));
  });

  testWidgets('malformed color code falls back to black without throwing',
      (tester) async {
    await _pump(
      tester,
      [_attribute()],
      [
        ImageModel(color: '#FFF', image: null),
      ],
    );

    expect(tester.takeException(), isNull);
    expect(find.text('click_to_add'), findsOneWidget);
    final editImage = tester.widget<Image>(find.byWidgetPredicate((widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == Images.edit));
    expect(editImage.color, Colors.white);
    final editWrapper = tester.widget<Container>(find.ancestor(
      of: find.byWidget(editImage),
      matching: find.byType(Container),
    ).first);
    final decoration = editWrapper.decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFF000000));
  });

  testWidgets('missing color falls back to black and shows dark badge',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('v07_variation_');
    addTearDown(() {
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final imageFile = File('${tempDir.path}/picked.png')
      ..writeAsBytesSync(File('assets/images/add.png').readAsBytesSync());
    await _pump(
      tester,
      [_attribute()],
      [
        ImageModel(
          color: null,
          image: XFile(imageFile.path),
        ),
      ],
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();

    final editImage = tester.widget<Image>(find.byWidgetPredicate((widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == Images.edit));
    expect(editImage.color, Colors.white);
    final editWrapper = tester.widget<Container>(find.ancestor(
      of: find.byWidget(editImage),
      matching: find.byType(Container),
    ).first);
    final decoration = editWrapper.decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFF000000));
  });
}
