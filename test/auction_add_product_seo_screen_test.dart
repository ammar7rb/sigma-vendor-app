import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/add_auction_product_seo_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/seo_setup_widget.dart';

import 'auction_test_support.dart';

Map<String, dynamic> _aiSeoPayload({String imagePreviewValue = '1'}) => {
      'success': true,
      'message': 'ok',
      'data': {
        'data': {
          'meta_title': 'AI Title',
          'meta_description': 'AI Description',
          'meta_index': 'noindex',
          'meta_no_follow': 1,
          'meta_no_image_index': 1,
          'meta_no_archive': 0,
          'meta_no_snippet': 1,
          'meta_max_snippet': 1,
          'meta_max_snippet_value': 160,
          'meta_max_video_preview': 1,
          'meta_max_video_preview_value': 30,
          'meta_max_image_preview': 1,
          'meta_max_image_preview_value': imagePreviewValue,
        },
        'remaining_count': 3,
      },
    };

void main() {
  testWidgets('prefills meta fields and normalizes initial flag values',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    await host.pump(
      tester,
      const AddAuctionProductSeoScreen(
        isLastTab: true,
        initialMetaTitle: 'Initial title',
        initialMetaDescription: 'Initial description',
        initialMetaIndex: 'noindex',
        initialMetaNoFollow: 'true',
        initialMetaNoArchive: '1',
        initialMetaNoImageIndex: '0',
        initialMetaNoSnippet: 'nosnippet',
        initialMetaMaxSnippet: '1',
        initialMetaMaxSnippetValue: '155',
        initialMetaMaxVideoPreview: 'true',
        initialMetaMaxVideoPreviewValue: '25',
        initialMetaMaxImagePreview: '1',
        initialMetaMaxImagePreviewValue: 'not-valid',
        initialMetaImage: 'stored/meta.png',
      ),
    );
    await tester.pump();

    final state = tester.state<AddAuctionProductSeoScreenState>(
        find.byType(AddAuctionProductSeoScreen));
    expect(state.metaTitleController.text, 'Initial title');
    expect(state.metaDescriptionController.text, 'Initial description');
    expect(state.metaIndex, 'noindex');
    expect(state.metaNoFollow, isTrue);
    expect(state.metaNoArchive, isTrue);
    expect(state.metaNoImageIndex, isFalse);
    expect(state.metaNoSnippet, isTrue);
    expect(state.metaMaxSnippet, isTrue);
    expect(state.metaMaxSnippetValueController.text, '155');
    expect(state.metaMaxVideoPreview, isTrue);
    expect(state.metaMaxVideoPreviewValueController.text, '25');
    expect(state.metaMaxImagePreview, isTrue);
    expect(state.metaMaxImagePreviewValue, '2');

    final add = host.addController;
    expect(add.seoMetaTitle, 'Initial title');
    expect(add.seoMetaDescription, 'Initial description');
    expect(add.seoMetaIndex, 'noindex');
    expect(add.seoMetaNoFollow, 'nofollow');
    expect(add.seoMetaNoArchive, '1');
    expect(add.seoMetaNoImageIndex, '0');
    expect(add.seoMetaNoSnippet, '1');
    expect(add.seoMetaMaxSnippet, '1');
    expect(add.seoMetaMaxSnippetValue, '155');
    expect(add.seoMetaMaxVideoPreview, '1');
    expect(add.seoMetaMaxVideoPreviewValue, '25');
    expect(add.seoMetaMaxImagePreview, '1');
    expect(add.seoMetaMaxImagePreviewValue, '2');
    expect(add.seoMetaImage, 'stored/meta.png');

    // Unmount disposes the state controllers.
    await tester.pumpWidget(const SizedBox());
    expect(() => state.metaTitleController.addListener(() {}),
        throwsFlutterError);
  });

  testWidgets('defaults keep index and do not push seo flags to controller',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    await host.pump(tester, const AddAuctionProductSeoScreen());
    await tester.pump();

    final state = tester.state<AddAuctionProductSeoScreenState>(
        find.byType(AddAuctionProductSeoScreen));
    expect(state.metaIndex, 'index');
    expect(state.metaNoFollow, isFalse);
    expect(state.metaNoArchive, isFalse);
    expect(state.metaNoImageIndex, isFalse);
    expect(state.metaNoSnippet, isFalse);
    expect(state.metaMaxSnippet, isFalse);
    expect(state.metaMaxVideoPreview, isFalse);
    expect(state.metaMaxImagePreview, isFalse);
    expect(state.metaMaxImagePreviewValue, '2');
    expect(state.metaTitleController.text, isEmpty);
    expect(state.metaDescriptionController.text, isEmpty);
    expect(host.addController.seoMetaIndex, isNull);
    expect(host.addController.seoMetaNoFollow, isNull);
    expect(host.addController.seoMetaMaxImagePreviewValue, isNull);
  });

  testWidgets('text listeners and seo callbacks update state and controller',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    await host.pump(tester, const AddAuctionProductSeoScreen());
    await tester.pump();

    final state = tester.state<AddAuctionProductSeoScreenState>(
        find.byType(AddAuctionProductSeoScreen));
    state.metaTitleController.text = 'Typed title';
    state.metaDescriptionController.text = 'Typed description';
    state.metaMaxSnippetValueController.text = '120';
    state.metaMaxVideoPreviewValueController.text = '15';
    await tester.pump();
    expect(host.addController.seoMetaTitle, 'Typed title');
    expect(host.addController.seoMetaDescription, 'Typed description');
    expect(host.addController.seoMetaMaxSnippetValue, '120');
    expect(host.addController.seoMetaMaxVideoPreviewValue, '15');

    final seo = tester.widget<SeoSetupWidget>(find.byType(SeoSetupWidget));
    seo.onMetaIndexChanged!('noindex');
    seo.onMetaNoFollowChanged!(true);
    seo.onMetaNoArchiveChanged!(true);
    seo.onMetaNoImageIndexChanged!(true);
    seo.onMetaNoSnippetChanged!(true);
    seo.onMetaMaxSnippetChanged!(true);
    seo.onMetaMaxVideoPreviewChanged!(true);
    seo.onMetaMaxImagePreviewChanged!(true);
    seo.onMetaMaxImagePreviewValueChanged!('0');
    await tester.pump();

    expect(state.metaIndex, 'noindex');
    expect(state.metaNoFollow, isTrue);
    expect(state.metaNoArchive, isTrue);
    expect(state.metaNoImageIndex, isTrue);
    expect(state.metaNoSnippet, isTrue);
    expect(state.metaMaxSnippet, isTrue);
    expect(state.metaMaxVideoPreview, isTrue);
    expect(state.metaMaxImagePreview, isTrue);
    expect(state.metaMaxImagePreviewValue, '0');
    expect(host.addController.seoMetaIndex, 'noindex');
    expect(host.addController.seoMetaNoFollow, 'nofollow');
    expect(host.addController.seoMetaNoArchive, '1');
    expect(host.addController.seoMetaNoImageIndex, '1');
    expect(host.addController.seoMetaNoSnippet, '1');
    expect(host.addController.seoMetaMaxSnippet, '1');
    expect(host.addController.seoMetaMaxVideoPreview, '1');
    expect(host.addController.seoMetaMaxImagePreview, '1');
    expect(host.addController.seoMetaMaxImagePreviewValue, '0');

    final seoAgain =
        tester.widget<SeoSetupWidget>(find.byType(SeoSetupWidget));
    seoAgain.onMetaNoFollowChanged!(false);
    seoAgain.onMetaNoArchiveChanged!(false);
    seoAgain.onMetaNoImageIndexChanged!(false);
    seoAgain.onMetaNoSnippetChanged!(false);
    seoAgain.onMetaMaxSnippetChanged!(false);
    seoAgain.onMetaMaxVideoPreviewChanged!(false);
    seoAgain.onMetaMaxImagePreviewChanged!(false);
    seoAgain.onMetaMaxImagePreviewValueChanged!(null);
    await tester.pump();

    expect(state.metaNoFollow, isFalse);
    expect(state.metaNoArchive, isFalse);
    expect(state.metaNoImageIndex, isFalse);
    expect(state.metaNoSnippet, isFalse);
    expect(state.metaMaxSnippet, isFalse);
    expect(state.metaMaxVideoPreview, isFalse);
    expect(state.metaMaxImagePreview, isFalse);
    expect(state.metaMaxImagePreviewValue, '0');
    expect(host.addController.seoMetaNoFollow, '0');
    expect(host.addController.seoMetaNoArchive, '0');
    expect(host.addController.seoMetaNoImageIndex, '0');
    expect(host.addController.seoMetaNoSnippet, '0');
    expect(host.addController.seoMetaMaxSnippet, '0');
    expect(host.addController.seoMetaMaxVideoPreview, '0');
    expect(host.addController.seoMetaMaxImagePreview, '0');
    expect(host.addController.seoMetaMaxImagePreviewValue, '0');
  });

  testWidgets('image-driven AI request fills meta fields from AI response',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    host.aiService.metaSeoResponse = ok(_aiSeoPayload());
    host.aiController.setRequestType(true, willUpdate: false);

    await host.pump(
      tester,
      AddAuctionProductSeoScreen(
        getProductTitle: _title,
        getProductDescription: _description,
      ),
    );
    await tester.pump();
    await tester.pump();

    final state = tester.state<AddAuctionProductSeoScreenState>(
        find.byType(AddAuctionProductSeoScreen));
    expect(host.aiService.metaSeoCalls.single,
        {'title': 'Product title', 'description': 'Product description'});
    expect(state.metaTitleController.text, 'AI Title');
    expect(state.metaDescriptionController.text, 'AI Description');
    expect(state.metaIndex, 'noindex');
    expect(state.metaNoFollow, isTrue);
    expect(state.metaNoArchive, isFalse);
    expect(state.metaNoImageIndex, isTrue);
    expect(state.metaNoSnippet, isTrue);
    expect(state.metaMaxSnippet, isTrue);
    expect(state.metaMaxSnippetValueController.text, '160');
    expect(state.metaMaxVideoPreview, isTrue);
    expect(state.metaMaxVideoPreviewValueController.text, '30');
    expect(state.metaMaxImagePreview, isTrue);
    expect(state.metaMaxImagePreviewValue, '1');

    final add = host.addController;
    expect(add.seoMetaTitle, 'AI Title');
    expect(add.seoMetaDescription, 'AI Description');
    expect(add.seoMetaIndex, 'noindex');
    expect(add.seoMetaNoFollow, 'nofollow');
    expect(add.seoMetaNoArchive, '0');
    expect(add.seoMetaNoImageIndex, '1');
    expect(add.seoMetaNoSnippet, '1');
    expect(add.seoMetaMaxSnippet, '1');
    expect(add.seoMetaMaxSnippetValue, '160');
    expect(add.seoMetaMaxVideoPreview, '1');
    expect(add.seoMetaMaxVideoPreviewValue, '30');
    expect(add.seoMetaMaxImagePreview, '1');
    expect(add.seoMetaMaxImagePreviewValue, '1');
    expect(host.aiController.requestTypeImage, isFalse);
    expect(host.aiController.metaSeoLoading, isFalse);
  });

  testWidgets('AI image preview value outside allowed set falls back to 2',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    host.aiService.metaSeoResponse =
        ok(_aiSeoPayload(imagePreviewValue: '9'));
    await host.pump(
      tester,
      AddAuctionProductSeoScreen(
        getProductTitle: _title,
        getProductDescription: _description,
      ),
    );
    await tester.pump();
    tester.widget<SeoSetupWidget>(find.byType(SeoSetupWidget)).onAiTap!();
    await tester.pump();
    await tester.pump();
    final state = tester.state<AddAuctionProductSeoScreenState>(
        find.byType(AddAuctionProductSeoScreen));
    expect(state.metaMaxImagePreviewValue, '2');
    expect(host.addController.seoMetaMaxImagePreviewValue, '2');
  });

  testWidgets('AI tap validates title/description then applies generated SEO',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    var title = '';
    var description = '';
    host.aiService.metaSeoResponse = ok(_aiSeoPayload());
    await host.pump(
      tester,
      AddAuctionProductSeoScreen(
        getProductTitle: () => title,
        getProductDescription: () => description,
      ),
    );
    await tester.pump();

    final seo = tester.widget<SeoSetupWidget>(find.byType(SeoSetupWidget));
    expect(seo.onAiTap, isNotNull);
    seo.onAiTap!();
    await tester.pump();
    expect(host.aiService.metaSeoCalls, isEmpty);

    title = 'Title';
    tester.widget<SeoSetupWidget>(find.byType(SeoSetupWidget)).onAiTap!();
    await tester.pump();
    expect(host.aiService.metaSeoCalls, isEmpty);

    description = 'Description';
    tester.widget<SeoSetupWidget>(find.byType(SeoSetupWidget)).onAiTap!();
    await tester.pump();
    await tester.pump();
    expect(host.aiService.metaSeoCalls, [
      {'title': 'Title', 'description': 'Description'}
    ]);
    final state = tester.state<AddAuctionProductSeoScreenState>(
        find.byType(AddAuctionProductSeoScreen));
    expect(state.metaIndex, 'noindex');
    expect(state.metaMaxSnippetValueController.text, '160');
    expect(host.addController.seoMetaMaxImagePreviewValue, '1');
  });

  testWidgets('AI taps are disabled when AI feature is off', (tester) async {
    final host = AuctionHost(aiEnabled: false);
    addTearDown(host.dispose);
    await host.pump(tester, const AddAuctionProductSeoScreen());
    await tester.pump();
    final seo = tester.widget<SeoSetupWidget>(find.byType(SeoSetupWidget));
    expect(seo.onAiTap, isNull);
  });

  testWidgets('submit button label, tap and loading state',
      (tester) async {
    final host = AuctionHost();
    addTearDown(host.dispose);
    var nextTaps = 0;
    final controllers = <TextEditingController>[];
    TextEditingController tc([String text = '']) {
      final c = TextEditingController(text: text);
      controllers.add(c);
      return c;
    }

    addTearDown(() {
      for (final c in controllers) {
        c.dispose();
      }
    });

    await host.pump(
      tester,
      AddAuctionProductSeoScreen(
        isLastTab: false,
        onNext: () => nextTaps++,
      ),
    );
    await tester.pump();
    expect(find.text('next'), findsOneWidget);
    expect(find.text('submit'), findsNothing);
    await tester.tap(find.text('next'));
    await tester.pump();
    expect(nextTaps, 1);

    await tester.pumpWidget(const SizedBox());
    await host.pump(
      tester,
      AddAuctionProductSeoScreen(
        isLastTab: true,
        onNext: () => nextTaps++,
      ),
    );
    await tester.pump();
    expect(find.text('submit'), findsOneWidget);

    final context =
        tester.element(find.byType(AddAuctionProductSeoScreen));
    host.addService.completer = Completer<ApiResponse>();
    final pending = host.addController.addAuctionProduct(
      context,
      nameController: [tc('Name')],
      descriptionController: [tc('Desc')],
      selectedCategory: null,
      selectedBrand: null,
      selectedProductType: 'Physical',
      shippingFeeController: tc('5'),
      returnPolicyController: tc('Policy'),
      videoLinkController: tc(),
      startPriceController: tc('100'),
      minimumIncrementController: tc('5'),
      maximumDecrementController: tc('10'),
      selectedItemCondition: null,
      selectedVatTax: null,
      startTime: DateTime(2027, 1, 1),
      endTime: DateTime(2027, 1, 3),
      metaTitleController: tc('Meta'),
      metaDescriptionController: tc('Meta desc'),
      languageList: const ['en'],
      update: true,
    );
    await tester.pump();
    expect(host.addController.isLoading, isTrue);
    expect(find.text('submit'), findsNothing);
    final spinnerInk = find.ancestor(
        of: find.byType(CircularProgressIndicator),
        matching: find.byType(InkWell));
    expect(spinnerInk, findsOneWidget);
    expect(tester.widget<InkWell>(spinnerInk).onTap, isNull);
    await tester.tap(spinnerInk, warnIfMissed: false);
    await tester.pump();
    expect(nextTaps, 1);

    host.addService.completer!.complete(ok({'status': 200}));
    await pending;
    await tester.pump();
    expect(host.addController.isLoading, isFalse);
    expect(find.text('submit'), findsOneWidget);
    await tester.tap(find.text('submit'));
    await tester.pump();
    expect(nextTaps, 2);
  });

  testWidgets('shows AI generating banner while meta screen is loading',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    host.aiController.addMetaScreenLoading = true;
    await host.pump(tester, const AddAuctionProductSeoScreen(isLastTab: true));
    await tester.pump();
    expect(find.text('ai_is_generating_product_details'), findsOneWidget);
    expect(find.text('submit'), findsNothing);

    host.aiController.addMetaScreenLoading = false;
    host.aiController.emit();
    await tester.pump();
    expect(find.text('ai_is_generating_product_details'), findsNothing);
    expect(find.text('submit'), findsOneWidget);
  });

  testWidgets('pending initial AI request completing after dispose is safe',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    host.aiService.metaSeoCompleter = Completer<ApiResponse>();
    host.aiController.setRequestType(true, willUpdate: false);
    await host.pump(
      tester,
      AddAuctionProductSeoScreen(
        getProductTitle: _title,
        getProductDescription: _description,
      ),
    );
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    host.aiService.metaSeoCompleter!.complete(ok(_aiSeoPayload()));
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending AI tap request completing after dispose is safe',
      (tester) async {
    final host = AuctionHost(aiEnabled: true);
    addTearDown(host.dispose);
    host.aiService.metaSeoCompleter = Completer<ApiResponse>();
    await host.pump(
      tester,
      AddAuctionProductSeoScreen(
        getProductTitle: _title,
        getProductDescription: _description,
      ),
    );
    await tester.pump();
    tester.widget<SeoSetupWidget>(find.byType(SeoSetupWidget)).onAiTap!();
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    host.aiService.metaSeoCompleter!.complete(ok(_aiSeoPayload()));
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

String _title() => 'Product title';
String _description() => 'Product description';
