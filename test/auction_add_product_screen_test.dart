import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/brand_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/category_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/add_auction_product_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_product_video_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_shipping_return_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/basic_setup_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/general_setup_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/product_additional_image_widget.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart'
    show Brand, Category;
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart' as cfg;

import 'auction_test_support.dart';

Future<void> _clearSnackBars(WidgetTester tester) async {
  final messenger = tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first);
  messenger.clearSnackBars();
  await tester.pumpAndSettle();
}

Map<String, dynamic> _generalPayload({
  String productType = 'physical',
  int categoryId = 5,
  int brandId = 7,
  String itemCondition = 'NEW',
}) =>
    {
      'success': true,
      'message': 'ok',
      'data': {
        'data': {
          'product_type': productType,
          'category_id': categoryId,
          'brand_id': brandId,
          'item_condition': itemCondition,
        },
        'remaining_count': 1,
      },
    };

Map<String, dynamic> _shippingPayload({
  double? shippingFee = 25.5,
  String? returnPolicy = '3 days',
}) =>
    {
      'success': true,
      'message': 'ok',
      'data': {
        'data': {
          'shipping_fee': shippingFee,
          'return_policy': returnPolicy,
        },
        'remaining_count': 1,
      },
    };

CategoryModel _cat(int id, String name) => CategoryModel(id: id, name: name);

void main() {
  testWidgets('new product initializes controllers and loads dependencies',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    var nextTaps = 0;
    await host.pump(
      tester,
      AddAuctionProductScreen(onNext: () => nextTaps++),
    );
    await tester.pump();

    final state = tester.state<AddAuctionProductScreenState>(
        find.byType(AddAuctionProductScreen));
    expect(state.titleControllerList.length, 1);
    expect(state.descriptionControllerList.length, 1);
    expect(state.titleControllerList[0].text, isEmpty);
    expect(state.descriptionControllerList[0].text, isEmpty);
    expect(state.selectedProductType, 'Physical');
    expect(state.selectedCategory, isNull);
    expect(state.selectedBrand, isNull);
    expect(state.selectedItemCondition, isNull);
    expect(state.videoUploadType, VideoUploadType.link);
    expect(state.productTypeList, ['Physical']);

    expect(host.product.calls, ['en']);
    expect(host.category.calls, ['en']);
    expect(host.tax.getCalls, 1);
    expect(host.aiService.limitCheckCalls, 1);
    expect(host.aiController.requestTypeImage, isFalse);
    expect(host.mediaController.existingThumbnailUrl, isNull);

    expect(find.byType(BasicSetupWidget), findsOneWidget);
    expect(find.byType(GeneralSetupWidget), findsOneWidget);
    expect(find.byType(AuctionShippingReturnWidget), findsOneWidget);
    expect(find.byType(ProductAdditionalImageWidget), findsOneWidget);
    final video = tester.widget<AuctionProductVideoWidget>(
        find.byType(AuctionProductVideoWidget));
    expect(video.initialType, VideoUploadType.link);
    expect(find.text('next'), findsOneWidget);
    await tester.tap(find.text('next'));
    await tester.pump();
    expect(nextTaps, 1);

    final general =
        tester.widget<GeneralSetupWidget>(find.byType(GeneralSetupWidget));
    general.onProductTypeChanged('Physical');
    general.onCategoryChanged('ManualCat');
    general.onBrandChanged('ManualBrand');
    general.onItemConditionChanged('Good');
    await tester.pump();
    expect(state.selectedProductType, 'Physical');
    expect(state.selectedCategory, 'ManualCat');
    expect(state.selectedBrand, 'ManualBrand');
    expect(state.selectedItemCondition, 'Good');
    expect(state.itemConditionController.text, isEmpty);
  });

  testWidgets('AI feature disabled skips limit check and hides AI taps',
      (tester) async {
    final host = AuctionHost(aiEnabled: false);
    addTearDown(host.dispose);
    await host.pump(tester, const AddAuctionProductScreen());
    await tester.pump();

    expect(host.aiService.limitCheckCalls, 0);
    expect(find.text('ai_is_generating_product_details'), findsNothing);
    final general =
        tester.widget<GeneralSetupWidget>(find.byType(GeneralSetupWidget));
    final shipping = tester
        .widget<AuctionShippingReturnWidget>(find.byType(AuctionShippingReturnWidget));
    expect(general.onAiTap, isNull);
    expect(shipping.onAiTap, isNull);
  });

  testWidgets('existing product prefills fields, translations and selections',
      (tester) async {
    final product = AuctionProduct(
      id: 12,
      name: 'Name',
      details: 'Details',
      shippingFee: 15.5,
      returnPolicy: '7 days',
      videoUrl: 'https://video',
      videoProvider: 'custom_video',
      productType: 'physical',
      itemCondition: 'NEW',
      thumbnail: 'thumb.png',
      thumbnailFullUrl:
          ImageFullUrl(key: 't', path: 'http://img/thumb.png', status: 200),
      category: Category(id: 5, name: 'Cat'),
      brand: Brand(id: 7, name: 'Brand'),
      translations: [
        Translations(locale: 'ar', key: 'name', value: 'اسم'),
        Translations(locale: 'ar', key: 'description', value: 'وصف'),
        Translations(locale: 'en', key: 'name', value: 'EnName'),
        Translations(locale: 'fr', key: 'name', value: 'Ignore'),
      ],
    );
    final host = AuctionHost(
      languages: [
        cfg.Language(code: 'ar', name: 'Arabic'),
        cfg.Language(code: 'en', name: 'English'),
      ],
      categories: [_cat(5, 'Cat')],
      brands: [BrandModel(id: 7, name: 'Brand')],
    );
    addTearDown(host.dispose);
    host.auctionService.detailsResponse = ok({
      'product': {
        'id': 12,
        'name': 'Name',
        'details': 'Details',
        'thumbnail_full_url': {'key': 'k', 'path': 'http://img', 'status': 200},
        'translations': [
          {'locale': 'ar', 'key': 'name', 'value': 'API AR'},
          {'locale': 'en', 'key': 'name', 'value': 'API EN'},
          {'locale': 'en', 'key': 'description', 'value': 'API EN DESC'},
        ],
      }
    });

    await host.pump(tester, AddAuctionProductScreen(auctionProduct: product));
    await tester.pump();
    await tester.pump();

    final state = tester.state<AddAuctionProductScreenState>(
        find.byType(AddAuctionProductScreen));
    expect(state.titleControllerList.length, 2);
    expect(state.descriptionControllerList.length, 2);
    expect(state.titleControllerList[0].text, 'API AR');
    expect(state.titleControllerList[1].text, 'API EN');
    expect(state.descriptionControllerList[0].text, 'وصف');
    expect(state.descriptionControllerList[1].text, 'API EN DESC');
    expect(state.shippingFeeController.text, '15.5');
    expect(state.returnPolicyController.text, '7 days');
    expect(state.videoLinkController.text, 'https://video');
    expect(state.videoUploadType, VideoUploadType.file);
    expect(state.selectedProductType, 'Physical');
    expect(state.selectedItemCondition, 'New');
    expect(state.selectedCategory, 'Cat');
    expect(state.selectedBrand, 'Brand');
    expect(host.mediaController.existingThumbnailUrl, 'http://img/thumb.png');
    expect(host.auctionService.detailsCalls.any((c) => c['id'] == 12), isTrue);

    final video = tester.widget<AuctionProductVideoWidget>(
        find.byType(AuctionProductVideoWidget));
    expect(video.initialType, VideoUploadType.file);
  });

  testWidgets('existing product normalizes condition and video link',
      (tester) async {
    final cases = <String, String?>{
      'Like New': 'Like_New',
      'EXCELLENT': 'Excellent',
      'BROKEN': null,
    };
    for (final entry in cases.entries) {
      final host = AuctionHost();
      addTearDown(host.dispose);
      final product = AuctionProduct(
        id: 3,
        name: 'P',
        details: 'D',
        itemCondition: entry.key,
        productType: 'Physical',
        youtubeVideoUrl: 'https://youtu.be/abc',
        videoProvider: 'youtube',
        thumbnail: 't.png',
        thumbnailFullUrl: ImageFullUrl(path: 'http://t', status: 200),
      );
      await host.pump(tester, AddAuctionProductScreen(auctionProduct: product));
      await tester.pump();
      await tester.pump();
      final state = tester.state<AddAuctionProductScreenState>(
          find.byType(AddAuctionProductScreen));
      expect(state.selectedItemCondition, entry.value,
          reason: 'condition ${entry.key}');
      expect(state.videoUploadType, VideoUploadType.link);
      expect(state.videoLinkController.text, 'https://youtu.be/abc');
      expect(state.selectedProductType, 'Physical');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('AI general setup validates input then applies supported values',
      (tester) async {
    final host = AuctionHost(
      aiEnabled: true,
      categories: [_cat(5, 'Cat')],
      brands: [BrandModel(id: 7, name: 'Brand')],
    );
    addTearDown(host.dispose);
    host.aiService.generalResponse = ok(_generalPayload());
    await host.pump(tester, const AddAuctionProductScreen());
    await tester.pump();

    final state = tester.state<AddAuctionProductScreenState>(
        find.byType(AddAuctionProductScreen));
    state.titleControllerList[0].text = '  Title  ';
    state.descriptionControllerList[0].text = '  Desc  ';
    await tester.pump();

    var general =
        tester.widget<GeneralSetupWidget>(find.byType(GeneralSetupWidget));
    expect(general.onAiTap, isNotNull);
    general.onAiTap!();
    await tester.pump();
    await tester.pump();
    expect(host.aiService.generalCalls, [
      {'title': 'Title', 'description': 'Desc', 'langCode': 'en'}
    ]);
    expect(state.selectedProductType, 'Physical');
    expect(state.selectedCategory, 'Cat');
    expect(state.selectedBrand, 'Brand');
    expect(state.selectedItemCondition, 'New');
    expect(host.aiService.limitCheckCalls, greaterThanOrEqualTo(2));

    host.aiService.generalResponse = ok(_generalPayload(
        productType: 'digital', categoryId: 999, brandId: 999, itemCondition: 'BROKEN'));
    general =
        tester.widget<GeneralSetupWidget>(find.byType(GeneralSetupWidget));
    general.onAiTap!();
    await tester.pump();
    await tester.pump();
    expect(state.selectedProductType, 'Physical');
    expect(state.selectedCategory, 'Cat');
    expect(state.selectedBrand, 'Brand');
    expect(state.selectedItemCondition, 'New');

    state.titleControllerList[0].text = '   ';
    state.descriptionControllerList[0].text = 'Desc';
    await tester.pump();
    general =
        tester.widget<GeneralSetupWidget>(find.byType(GeneralSetupWidget));
    general.onAiTap!();
    await tester.pump();
    expect(host.aiService.generalCalls.length, 2);
    expect(find.text('product_name_required'), findsOneWidget);
    await _clearSnackBars(tester);

    state.titleControllerList[0].text = 'Title';
    state.descriptionControllerList[0].text = '   ';
    await tester.pump();
    general =
        tester.widget<GeneralSetupWidget>(find.byType(GeneralSetupWidget));
    general.onAiTap!();
    await tester.pump();
    expect(host.aiService.generalCalls.length, 2);
    expect(find.text('please_input_all_des'), findsOneWidget);
    await _clearSnackBars(tester);
  });

  testWidgets('AI shipping setup validates input and fills shipping fields',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    host.aiService.shippingResponse = ok(_shippingPayload());
    await host.pump(tester, const AddAuctionProductScreen());
    await tester.pump();

    final state = tester.state<AddAuctionProductScreenState>(
        find.byType(AddAuctionProductScreen));
    var shipping = tester.widget<AuctionShippingReturnWidget>(
        find.byType(AuctionShippingReturnWidget));
    expect(shipping.onAiTap, isNotNull);
    shipping.onAiTap!();
    await tester.pump();
    expect(host.aiService.shippingCalls, isEmpty);
    expect(find.text('product_name_required'), findsOneWidget);
    await _clearSnackBars(tester);

    state.titleControllerList[0].text = 'Title';
    await tester.pump();
    shipping = tester.widget<AuctionShippingReturnWidget>(
        find.byType(AuctionShippingReturnWidget));
    shipping.onAiTap!();
    await tester.pump();
    expect(host.aiService.shippingCalls, isEmpty);
    expect(find.text('please_input_all_des'), findsOneWidget);
    await _clearSnackBars(tester);

    state.descriptionControllerList[0].text = '  Desc  ';
    await tester.pump();
    shipping = tester.widget<AuctionShippingReturnWidget>(
        find.byType(AuctionShippingReturnWidget));
    shipping.onAiTap!();
    await tester.pump();
    await tester.pump();
    expect(host.aiService.shippingCalls, [
      {'title': 'Title', 'description': 'Desc', 'langCode': 'en'}
    ]);
    expect(state.shippingFeeController.text, '25.5');
    expect(state.returnPolicyController.text, '3 days');

    host.aiService.shippingResponse =
        ok(_shippingPayload(shippingFee: null, returnPolicy: ''));
    shipping = tester.widget<AuctionShippingReturnWidget>(
        find.byType(AuctionShippingReturnWidget));
    shipping.onAiTap!();
    await tester.pump();
    await tester.pump();
    expect(state.shippingFeeController.text, '25.5');
    expect(state.returnPolicyController.text, '3 days');
  });

  testWidgets('AI loading flags show generating container instead of Next',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    await host.pump(tester, const AddAuctionProductScreen());
    await tester.pump();
    expect(find.text('next'), findsOneWidget);

    host.aiController.basicLoading = true;
    host.aiController.emit();
    await tester.pump();
    expect(find.text('ai_is_generating_product_details'), findsOneWidget);
    expect(find.text('next'), findsNothing);

    host.aiController.basicLoading = false;
    host.aiController.generalLoading = true;
    host.aiController.emit();
    await tester.pump();
    expect(find.text('ai_is_generating_product_details'), findsOneWidget);

    host.aiController.generalLoading = false;
    host.aiController.shippingLoading = true;
    host.aiController.emit();
    await tester.pump();
    expect(find.text('ai_is_generating_product_details'), findsOneWidget);

    host.aiController.shippingLoading = false;
    host.aiController.descLoadingFlag = true;
    host.aiController.emit();
    await tester.pump();
    expect(find.text('ai_is_generating_product_details'), findsOneWidget);

    host.aiController.descLoadingFlag = false;
    host.aiController.emit();
    await tester.pump();
    expect(find.text('ai_is_generating_product_details'), findsNothing);
    expect(find.text('next'), findsOneWidget);
  });

  testWidgets('general AI response completing after dispose is safe',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    host.aiService.generalCompleter = Completer<ApiResponse>();
    await host.pump(tester, const AddAuctionProductScreen());
    await tester.pump();
    final state = tester.state<AddAuctionProductScreenState>(
        find.byType(AddAuctionProductScreen));
    state.titleControllerList[0].text = 'Title';
    state.descriptionControllerList[0].text = 'Desc';
    await tester.pump();
    tester
        .widget<GeneralSetupWidget>(find.byType(GeneralSetupWidget))
        .onAiTap!();
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    host.aiService.generalCompleter!.complete(ok(_generalPayload()));
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('shipping AI response completing after dispose is safe',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    host.aiService.shippingCompleter = Completer<ApiResponse>();
    await host.pump(tester, const AddAuctionProductScreen());
    await tester.pump();
    final state = tester.state<AddAuctionProductScreenState>(
        find.byType(AddAuctionProductScreen));
    state.titleControllerList[0].text = 'Title';
    state.descriptionControllerList[0].text = 'Desc';
    await tester.pump();
    tester
        .widget<AuctionShippingReturnWidget>(
            find.byType(AuctionShippingReturnWidget))
        .onAiTap!();
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    host.aiService.shippingCompleter!.complete(ok(_shippingPayload()));
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
