import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attr.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attribute_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/ai/domain/models/ai_variation_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

ApiResponse _ok(dynamic data) => ApiResponse.withSuccess(Response(
      requestOptions: RequestOptions(path: '/fixture'),
      statusCode: 200,
      data: data,
    ));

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

class _Service extends Fake implements AddProductServiceInterface {
  final List<Completer<ApiResponse>> attributeRequests = [];

  @override
  Future<dynamic> getAttributeList(String language) {
    final c = Completer<ApiResponse>();
    attributeRequests.add(c);
    return c.future;
  }
}

class _Splash extends Fake with ChangeNotifier implements SplashController {
  @override
  cfg.ConfigModel get configModel {
    final model = cfg.ConfigModel(
      languageList: [cfg.Language(code: 'en')],
      currencyList: [
        cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0)
      ],
      systemDefaultCurrency: 1,
      currencyModel: 'single_currency',
      decimalPointSettings: 2,
    );
    model.currencySymbolPosition = 'right';
    return model;
  }

  @override
  cfg.CurrencyList get myCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
  @override
  cfg.CurrencyList get usdCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
  @override
  cfg.CurrencyList get defaultCurrency =>
      cfg.CurrencyList(id: 1, symbol: 'EGP', exchangeRate: 1.0);
}

AttributeModel _attr(int id, String name, bool active, List<String?> variants) {
  return AttributeModel(
    attribute: Attr(id: id, name: name),
    active: active,
    controller: TextEditingController(),
    variants: variants,
  );
}

class _Harness {
  _Harness(this.service, this.splash, this.add, this.images, this.variation);
  final _Service service;
  final _Splash splash;
  final AddProductController add;
  final AddProductImageController images;
  final VariationController variation;
}

Future<_Harness> _mount(WidgetTester tester) async {
  final service = _Service();
  final splash = _Splash();
  final add = AddProductController(shopServiceInterface: service);
  final images = AddProductImageController(shopServiceInterface: service);
  final variation = VariationController(addProductServiceInterface: service);
  addTearDown(() {
    add.dispose();
    images.dispose();
    variation.dispose();
    splash.dispose();
  });
  await tester.pumpWidget(MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<AddProductController>.value(value: add),
      ChangeNotifierProvider<AddProductImageController>.value(value: images),
      ChangeNotifierProvider<VariationController>.value(value: variation),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const Scaffold(body: SizedBox()),
    ),
  ));
  return _Harness(service, splash, add, images, variation);
}

void main() {
  testWidgets('generateVariantTypes builds cartesian variants from active attributes',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));
    h.add.unitPriceController.text = '250';

    h.variation.attributeList!.addAll([
      _attr(1, 'Size', true, [' S ', 'M']),
      _attr(2, 'Color', true, ['Red']),
      _attr(3, 'Inactive', false, ['Ignored']),
    ]);

    h.variation.generateVariantTypes(context, null);
    expect(h.variation.variantTypeList.map((v) => v.variantType),
        ['S-Red', 'M-Red']);
    expect(h.variation.variantTypeList.map((v) => v.controller.text),
        ['250', '250']);
    expect(h.variation.variantTypeList.map((v) => v.qtyController.text),
        ['1', '1']);
    expect(h.variation.variantTypeList.map((v) => v.node).toSet().length, 2);

    // Product variation match uses stored price and quantity.
    final product = Product(id: 1, variation: [
      Variation(type: 'S-Red', price: 12.5, qty: 3),
      Variation(type: 'M-Red', price: 0, qty: 0),
    ]);
    h.variation.generateVariantTypes(context, product);
    expect(h.variation.variantTypeList.map((v) => v.variantType),
        ['S-Red', 'M-Red']);
    expect(h.variation.variantTypeList.map((v) => v.controller.text),
        ['12.50', '']);
    expect(h.variation.variantTypeList.map((v) => v.qtyController.text),
        ['3', '0']);

    // Missing match falls back to zero price and zero quantity.
    final noMatch = Product(id: 2, variation: [
      Variation(type: 'Other', price: 9, qty: 9),
    ]);
    h.variation.generateVariantTypes(context, noMatch);
    expect(h.variation.variantTypeList.map((v) => v.controller.text),
        ['', '']);
    expect(h.variation.variantTypeList.map((v) => v.qtyController.text),
        ['0', '0']);

    // AI variation list only adds matching options.
    h.variation.generateVariantTypes(context, product, genereateVariation: [
      GenereateVariation(option: 'M-Red', price: 7.5, stock: 4),
      GenereateVariation(option: 'Other', price: 1, stock: 1),
    ]);
    expect(h.variation.variantTypeList.map((v) => v.variantType), ['M-Red']);
    expect(h.variation.variantTypeList.single.controller.text, '7.5');
    expect(h.variation.variantTypeList.single.qtyController.text, '4');

    // No active attributes clears the variant list.
    h.variation.attributeList!
      ..clear()
      ..add(_attr(3, 'Inactive', false, ['Ignored']));
    h.variation.generateVariantTypes(context, null);
    expect(h.variation.variantTypeList, isEmpty);
  });

  testWidgets('processVariantData builds choice options and variant fields',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));

    // Without variant types the payload is empty.
    expect(h.variation.processVariantData(context), isEmpty);

    h.variation.attributeList!.addAll([
      _attr(1, 'Size', true, ['S', 'M']),
      _attr(0, 'Color', true, ['Red']),
      _attr(2, 'Inactive', false, ['Y']),
    ]);
    h.variation.generateVariantTypes(context, null);
    h.variation.variantTypeList[0].controller.text = '10';
    h.variation.variantTypeList[0].qtyController.text = '2';
    h.variation.variantTypeList[1].controller.text = '20';
    h.variation.variantTypeList[1].qtyController.text = '3';

    final fields = h.variation.processVariantData(context);

    expect(fields['choice_options_1'], ['S', 'M']);
    expect(fields['choice_options_0'], ['Red']);
    expect(fields.containsKey('choice_options_2'), isFalse);
    expect(fields['choice_attributes'], jsonEncode([1]));
    expect(fields['choice_no'], jsonEncode([1]));
    expect(fields['choice'], jsonEncode(['Size']));
    expect(fields['price_S-Red'], 10.0);
    expect(fields['price_M-Red'], 20.0);
    expect(fields['qty_S-Red'], 2);
    expect(fields['qty_M-Red'], 3);
    expect(fields['sku_S-Red'], 'sku_S-Red');
    expect(fields['sku_M-Red'], 'sku_M-Red');
  });

  testWidgets('getAttributeList loads attributes, restores product options and colors',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));
    h.add.setDiscountTypeIndex(1, false);
    expect(h.add.discountTypeIndex, 1);
    h.images.withoutColor = [
      ImageModel(image: null, type: 'product', color: '')
    ];
    h.images.imagesWithColor = [ImageModel(color: '#000000')];

    final product = Product(
      id: 5,
      attributes: [7, 3],
      choiceOptions: [
        ChoiceOptions(options: ['S', 'M']),
        ChoiceOptions(options: ['Basic']),
      ],
      colors: [
        ProductColors(name: 'Red', code: '#FF0000'),
        ProductColors(name: 'Blue', code: '#0000FF'),
      ],
      variation: [],
    );

    final load = h.variation.getAttributeList(context, product, 'ar');
    h.service.attributeRequests.single.complete(_ok([
      {'id': 7, 'name': 'Color'},
      {'id': 3, 'name': 'Size'},
    ]));
    await load;
    expect(h.variation.isLoading, isFalse);
    expect(h.variation.hasAttributeLoadError, isFalse);
    expect(h.add.discountTypeIndex, 0);
    expect(h.images.withoutColor, isEmpty);
    expect(h.variation.attributeList!.length, 3);
    expect(h.variation.attributeList![0].attribute.id, 0);
    expect(h.variation.attributeList![0].active, isFalse);
    // Attributes are sorted by name descending: Size then Color.
    expect(h.variation.attributeList![1].attribute.id, 3);
    expect(h.variation.attributeList![1].active, isTrue);
    expect(h.variation.attributeList![1].variants, ['Basic']);
    expect(h.variation.attributeList![2].attribute.id, 7);
    expect(h.variation.attributeList![2].active, isTrue);
    expect(h.variation.attributeList![2].variants, ['S', 'M']);

    // Zero-duration timers apply the product colors.
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(h.variation.colorCodeList, ['#FF0000', '#0000FF']);
    expect(h.images.imagesWithColor.map((i) => i.color).toList(),
        ['#FF0000', '#0000FF']);
    expect(h.variation.attributeList![0].active, isTrue);
    expect(h.variation.attributeList![0].variants, ['Red', 'Blue']);
    expect(h.variation.variantTypeList.length, 4);

    // Failure restores previous data and flags the error.
    final failing = h.variation.getAttributeList(context, product, 'ar');
    h.service.attributeRequests.last.complete(ApiResponse.withError('offline'));
    await failing;
    expect(h.variation.isLoading, isFalse);
    expect(h.variation.hasAttributeLoadError, isTrue);
    expect(h.variation.attributeList!.length, 3);
    await tester.pump();
  });

  testWidgets('getAttributeList ignores stale responses and keeps newest state',
      (tester) async {
    final h = await _mount(tester);
    final context = tester.element(find.byType(Scaffold));

    final first = h.variation.getAttributeList(context, null, 'ar');
    expect(h.variation.isLoading, isTrue);
    final second = h.variation.getAttributeList(context, null, 'en');

    h.service.attributeRequests[1].complete(_ok([
      {'id': 2, 'name': 'Newest'}
    ]));
    await second;
    expect(h.variation.isLoading, isFalse);
    expect(h.variation.hasAttributeLoadError, isFalse);
    expect(h.variation.attributeList!.last.attribute.id, 2);

    var notifications = 0;
    h.variation.addListener(() => notifications++);
    h.service.attributeRequests[0].complete(_ok([
      {'id': 9, 'name': 'Stale'}
    ]));
    await first;
    expect(h.variation.attributeList!.last.attribute.id, 2);
    expect(h.variation.hasAttributeLoadError, isFalse);
    expect(notifications, 0);
  });
}
