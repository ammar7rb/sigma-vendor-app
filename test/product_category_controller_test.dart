import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/services/category_service_interface.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

class _CategoryService extends Fake implements CategoryServiceInterface {
  ApiResponse response = ApiResponse.withError(null);
  int calls = 0;
  String? lastLanguage;

  @override
  Future<dynamic> getCategoryList(String languageCode) async {
    calls++;
    lastLanguage = languageCode;
    return response;
  }
}

ApiResponse _ok(List<Map<String, dynamic>> data) => ApiResponse.withSuccess(
      Response(
        requestOptions: RequestOptions(path: '/categories'),
        statusCode: 200,
        data: data,
      ),
    );

final List<Map<String, dynamic>> _categoriesPayload = [
  {
    'id': 1,
    'name': 'Cat A',
    'childes': [
      {
        'id': 11,
        'name': 'Sub A1',
        'childes': [
          {'id': 111, 'name': 'SubSub A1a'}
        ]
      },
      {'id': 12, 'name': 'Sub A2', 'childes': []}
    ]
  },
  {'id': 2, 'name': 'Cat B', 'childes': []}
];

void main() {
  testWidgets('getCategoryList parses categories and resets selection state',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      home: const SizedBox(),
    ));
    final context = navigatorKey.currentContext!;
    final service = _CategoryService()..response = _ok(_categoriesPayload);
    final controller = CategoryController(categoryServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getCategoryList(context, null, 'en');

    expect(service.calls, 1);
    expect(service.lastLanguage, 'en');
    expect(controller.categoryList!.map((category) => category.id),
        [1, 2]);
    expect(controller.categoryList!.first.name, 'Cat A');
    expect(controller.categoryList!.first.subCategories!.length, 2);
    expect(controller.categoryList!.first.subCategories!.first.id, 11);
    expect(
        controller
            .categoryList!.first.subCategories!.first.subSubCategories!.single.id,
        111);
    expect(controller.categoryIds, [0, 1, 2]);
    expect(controller.subCategoryIds, [0]);
    expect(controller.subSubCategoryIds, [0]);
    expect(controller.categoryIndex, 0);
    expect(controller.subCategoryIndex, 0);
    expect(controller.subSubCategoryIndex, 0);
    expect(controller.selectedCategory, [false, false]);
    expect(notifications, 1);

    await controller.getCategoryList(context, null, 'ar');
    expect(service.calls, 2);
    expect(service.lastLanguage, 'ar');
    expect(controller.categoryIds, [0, 1, 2]);
    expect(controller.subCategoryIds, [0]);
    expect(controller.subSubCategoryIds, [0]);
    expect(controller.selectedCategory, [false, false]);
  });

  testWidgets('invalid category ids cannot select a previous product category', (tester) async {
    await tester.pumpWidget(MaterialApp(navigatorKey: navigatorKey, home: const SizedBox()));
    final service = _CategoryService()..response = _ok(_categoriesPayload);
    final controller = CategoryController(categoryServiceInterface: service);
    addTearDown(controller.dispose);
    for (final id in ['1', 'missing', '999']) {
      final product = Product(categoryIds: [CategoryIds(id: id, position: 0)]);
      await controller.getCategoryList(navigatorKey.currentContext!, product, 'en');
      expect(controller.categoryIndex, id == '1' ? 1 : 0);
    }
  });

  testWidgets(
      'getCategoryList selects a product category, subcategory and sub-subcategory',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      home: const SizedBox(),
    ));
    final context = navigatorKey.currentContext!;
    final service = _CategoryService()..response = _ok(_categoriesPayload);
    final controller = CategoryController(categoryServiceInterface: service);
    addTearDown(controller.dispose);

    final product = Product(
      id: 10,
      name: 'Product',
      categoryIds: [
        CategoryIds(id: '1', position: 0),
        CategoryIds(id: '11', position: 1),
        CategoryIds(id: '111', position: 2),
      ],
    );
    await controller.getCategoryList(context, product, 'en');

    expect(controller.categoryIndex, 1);
    expect(controller.subCategoryIndex, 1);
    expect(controller.subSubCategoryIndex, 1);
    expect(controller.categoryIds, [0, 1, 2]);
    expect(controller.subCategoryIds, [0, 11, 12]);
    expect(controller.subSubCategoryIds, [0, 111]);
    expect(controller.subCategoryList!.map((sub) => sub.id), [11, 12]);
    expect(controller.subSubCategoryList!.single.id, 111);
  });

  testWidgets('a product that needs category review selects the review state',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      home: const SizedBox(),
    ));
    final context = navigatorKey.currentContext!;
    final service = _CategoryService()..response = _ok(_categoriesPayload);
    final controller = CategoryController(categoryServiceInterface: service);
    addTearDown(controller.dispose);

    final product = Product(id: 11, name: 'Review product')
      ..categoryReviewRequired = true;
    await controller.getCategoryList(context, product, 'en');

    expect(controller.categoryList!.length, 2);
    expect(controller.categoryIndex, -2);
    expect(controller.subCategoryIndex, 0);
    expect(controller.subSubCategoryIndex, 0);
  });

  testWidgets('non-200 category response keeps the controller usable',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      home: const SizedBox(),
    ));
    final context = navigatorKey.currentContext!;
    final service = _CategoryService()
      ..response = ApiResponse.withSuccess(Response(
        requestOptions: RequestOptions(path: '/categories'),
        statusCode: 500,
        data: [],
      ));
    final controller = CategoryController(categoryServiceInterface: service);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.getCategoryList(context, null, 'en');

    expect(controller.categoryList, isNull);
    expect(controller.categoryIds, [0]);
    expect(controller.subCategoryIds, [0]);
    expect(controller.subSubCategoryIds, [0]);
    expect(notifications, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('toggle helpers update category, subcategory and sub-sub state',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      home: const SizedBox(),
    ));
    final context = navigatorKey.currentContext!;
    final service = _CategoryService()..response = _ok(_categoriesPayload);
    final controller = CategoryController(categoryServiceInterface: service);
    addTearDown(controller.dispose);
    await controller.getCategoryList(context, null, 'en');
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.toggleCategoryChecked(0);
    expect(controller.categoryList![0].checked, isTrue);
    expect(notifications, 1);

    controller.toggleSubCategoryChecked(0, 0);
    expect(controller.categoryList![0].subCategories![0].checked, isTrue);
    expect(notifications, 2);

    controller.toggleSubSubCategoryChecked(0, 0, 0, isUpdate: false);
    expect(
        controller
            .categoryList![0].subCategories![0].subSubCategories![0].checked,
        isTrue);
    expect(notifications, 2);

    controller.toggleCategoryChecked(0);
    expect(controller.categoryList![0].checked, isFalse);
    expect(notifications, 3);
  });
}
