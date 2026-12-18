import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_app_bar_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/ai/widgets/genertate_count_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_contoller.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_media_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/auction_ai_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/add_auction_product_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/add_auction_product_seo_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/addAuctionProduct/auction_info_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/auction_list_screen.dart';
import 'package:sixvalley_vendor_app/features/auction/screens/auction_request_list_screen.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import '../../../../main.dart';

enum AddAuctionFromPage { auctionList, auctionRequest, biddingDetails }

typedef _SeoSubmissionPayload = ({
  String? metaIndex,
  String? metaNoFollow,
  String? metaNoImageIndex,
  String? metaNoArchive,
  String? metaNoSnippet,
  String? metaMaxSnippet,
  String? metaMaxSnippetValue,
  String? metaMaxVideoPreview,
  String? metaMaxVideoPreviewValue,
  String? metaMaxImagePreview,
  String? metaMaxImagePreviewValue,
  String? metaImage,
});

class AddAuctionProductTabView extends StatefulWidget {
  final AddAuctionFromPage? fromPage;
  final AuctionProduct? auctionProduct;
  final bool isRelaunch;
  const AddAuctionProductTabView({super.key, this.fromPage, this.auctionProduct, this.isRelaunch = false});

  @override
  State<AddAuctionProductTabView> createState() => _AddAuctionProductTabViewState();
}

class _AddAuctionProductTabViewState extends State<AddAuctionProductTabView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final GlobalKey<AuctionInfoScreenState> _auctionInfoKey = GlobalKey<AuctionInfoScreenState>();
  final GlobalKey<AddAuctionProductScreenState> _generalInfoKey = GlobalKey<AddAuctionProductScreenState>();
  final GlobalKey<AddAuctionProductSeoScreenState> _seoKey = GlobalKey<AddAuctionProductSeoScreenState>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabChange);
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging || _tabController.index != 1) return;

    final aiController = Provider.of<AuctionAiController>(context, listen: false);
    if (!aiController.autoFillAuctionInfoPending) return;

    aiController.consumeAutoFillAuctionInfoPending();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _auctionInfoKey.currentState?.generateAuctionInfoFromAi();
    });
  }

  void _onGeneralInfoNext() {
    final controller = Provider.of<AddAuctionProductController>(context, listen: false);
    final imageController = Provider.of<AddAuctionProductMediaController>(context, listen: false);
    final state = _generalInfoKey.currentState;

    if (state == null) return;

    if (_isGeneralInfoValid(controller, imageController, state)) {
      _tabController.animateTo(1);
    }
  }

  bool _isGeneralInfoValid(
    AddAuctionProductController controller,
    AddAuctionProductMediaController imageController,
    AddAuctionProductScreenState state,
  ) {
    return controller.validateGeneralInfo(
      context,
      nameController: state.titleControllerList,
      descriptionController: state.descriptionControllerList,
      selectedProductType: state.selectedProductType,
      selectedCategory: state.selectedCategory,
      selectedBrand: state.selectedBrand,
      selectedItemCondition: state.selectedItemCondition,
      shippingFeeController: state.shippingFeeController,
      returnPolicyController: state.returnPolicyController,
      thumbnailFile: imageController.thumbnailFile,
      additionalImages: imageController.productImages,
      auctionProduct: widget.auctionProduct,
      videoLinkController: state.videoLinkController,
      videoUploadType: state.videoUploadType,
    );
  }

  void _onAuctionInfoNext() {
    final controller = Provider.of<AddAuctionProductController>(context, listen: false);
    final state = _auctionInfoKey.currentState;

    if (state == null) return;

    if (_isAuctionInfoValid(controller, state)) {
      _tabController.animateTo(2);
    }
  }

  bool _isAuctionInfoValid(AddAuctionProductController controller, AuctionInfoScreenState state) {
    return controller.validateAuctionInfo(
      context,
      startPriceController: state.startPriceController,
      minimumIncrementController: state.minimumIncrementController,
      maximumDecrementController: state.maximumDecrementController,
      selectedVatTaxRate: state.selectedVatTaxes,
      startTime: state.selectedStartTime,
      endTime: state.selectedEndTime,
    );
  }

  Widget _destinationPage() {
    switch (widget.fromPage) {
      case AddAuctionFromPage.auctionRequest:
      case AddAuctionFromPage.biddingDetails:
        return const AuctionRequestListScreen(fromNotification: true);
      case AddAuctionFromPage.auctionList:
      default:
        return const AuctionListScreen(fromNotification: true);
    }
  }

  void _onSubmit() async {
    final controller = Provider.of<AddAuctionProductController>(context, listen: false);
    if (controller.isLoading) return;
    final imageController = Provider.of<AddAuctionProductMediaController>(context, listen: false);
    final generalState = _generalInfoKey.currentState;
    final auctionState = _auctionInfoKey.currentState;
    final seoState = _seoKey.currentState;
    if (generalState == null) {
      _tabController.animateTo(0);
      return;
    }
    if (auctionState == null) {
      _tabController.animateTo(1);
      return;
    }
    final invalidTab = _validateBeforeSubmit(controller, imageController, generalState, auctionState);
    if (invalidTab != null) {
      _tabController.animateTo(invalidTab);
      return;
    }
    final seo = _resolveSeoPayload(controller);
    final languageList = _resolveLanguageList();
    final tagsCsv = _resolveTagsCsv(auctionState);
    final response = await _submitAuctionProduct(
      controller,
      generalState,
      auctionState,
      seoState,
      languageList: languageList,
      tags: tagsCsv,
      seo: seo,
    );
    if (!mounted) return;
    if (response != null && _isSubmitSuccessful(response)) {
      _navigateToDestination();
    }
  }

  int? _validateBeforeSubmit(
    AddAuctionProductController controller,
    AddAuctionProductMediaController imageController,
    AddAuctionProductScreenState generalState,
    AuctionInfoScreenState auctionState,
  ) {
    if (!_isGeneralInfoValid(controller, imageController, generalState)) return 0;
    if (!_isAuctionInfoValid(controller, auctionState)) return 1;
    return null;
  }

  _SeoSubmissionPayload _resolveSeoPayload(AddAuctionProductController auctionController) {
    return (
      metaIndex: auctionController.seoMetaIndex,
      metaNoFollow: auctionController.seoMetaNoFollow ?? '0',
      metaNoImageIndex: auctionController.seoMetaNoImageIndex ?? '0',
      metaNoArchive: auctionController.seoMetaNoArchive ?? '0',
      metaNoSnippet: auctionController.seoMetaNoSnippet ?? '0',
      metaMaxSnippet: auctionController.seoMetaMaxSnippet ?? '0',
      metaMaxSnippetValue: auctionController.seoMetaMaxSnippetValue,
      metaMaxVideoPreview: auctionController.seoMetaMaxVideoPreview ?? '0',
      metaMaxVideoPreviewValue: auctionController.seoMetaMaxVideoPreviewValue,
      metaMaxImagePreview: auctionController.seoMetaMaxImagePreview ?? '0',
      metaMaxImagePreviewValue: auctionController.seoMetaMaxImagePreviewValue,
      metaImage: auctionController.seoMetaImage,
    );
  }

  String? _resolveCurrencyCode() {
    final splashProvider = Provider.of<SplashController>(context, listen: false);
    return splashProvider.myCurrency?.code;
  }

  List<String> _resolveLanguageList() {
    final splashProvider = Provider.of<SplashController>(context, listen: false);
    List<String> languageList = [];
    final splashConfig = splashProvider.configModel;
    if (splashConfig?.languageList != null && splashConfig!.languageList!.isNotEmpty) {
      for (final lan in splashConfig.languageList!) {
        languageList.add(lan.code ?? '');
      }
    } else {
      languageList = ['en'];
    }
    return languageList;
  }

  String? _resolveTagsCsv(AuctionInfoScreenState auctionState) {
    final List<String> tagList = auctionState.auctionTagsController.getTags ?? const [];
    return tagList.isEmpty ? null : tagList.join(', ');
  }

  Future<ApiResponse?> _submitAuctionProduct(
    AddAuctionProductController controller,
    AddAuctionProductScreenState generalState,
    AuctionInfoScreenState auctionState,
    AddAuctionProductSeoScreenState? seoState, {
    required _SeoSubmissionPayload seo,
    required List<String> languageList,
    required String? tags,
  }) async {
    return controller.addAuctionProduct(
      context,
      nameController: generalState.titleControllerList,
      descriptionController: generalState.descriptionControllerList,
      selectedCategory: generalState.selectedCategory,
      selectedBrand: generalState.selectedBrand,
      selectedProductType: generalState.selectedProductType,
      shippingFeeController: generalState.shippingFeeController,
      returnPolicyController: generalState.returnPolicyController,
      videoLinkController: generalState.videoLinkController,
      videoUploadType: generalState.videoUploadType,
      startPriceController: auctionState.startPriceController,
      minimumIncrementController: auctionState.minimumIncrementController,
      maximumDecrementController: auctionState.maximumDecrementController,
      selectedItemCondition: generalState.selectedItemCondition,
      selectedVatTax: auctionState.selectedVatTaxes,
      startTime: auctionState.selectedStartTime,
      endTime: auctionState.selectedEndTime,
      metaTitleController: seoState?.metaTitleController ?? TextEditingController(),
      metaDescriptionController: seoState?.metaDescriptionController ?? TextEditingController(),
      languageList: languageList,
      metaIndex: seo.metaIndex,
      metaNoFollow: seo.metaNoFollow, metaNoImageIndex: seo.metaNoImageIndex,
      metaNoArchive: seo.metaNoArchive, metaNoSnippet: seo.metaNoSnippet,
      metaMaxSnippet: seo.metaMaxSnippet, metaMaxSnippetValue: seo.metaMaxSnippetValue,
      metaMaxVideoPreview: seo.metaMaxVideoPreview, metaMaxVideoPreviewValue: seo.metaMaxVideoPreviewValue,
      metaMaxImagePreview: seo.metaMaxImagePreview, metaMaxImagePreviewValue: seo.metaMaxImagePreviewValue,
      metaImage: seo.metaImage,
      update: widget.auctionProduct != null, auctionId: widget.auctionProduct?.id,
      currentCurrencyCode: _resolveCurrencyCode(),
      tags: tags,
      isRelaunch: widget.isRelaunch,
    );
  }

  bool _isSubmitSuccessful(ApiResponse? response) {
    if (response?.response?.statusCode != 200) return false;
    final data = response?.response?.data;
    if (data is Map && data.containsKey('errors') && data['errors'] is List) {
      return (data['errors'] as List).isEmpty;
    }
    return true;
  }

  void _navigateToDestination() {
    Navigator.pushAndRemoveUntil(
      Get.context!,
      MaterialPageRoute(builder: (_) => _destinationPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarWidget(
        centerTitle: false,
        title: widget.isRelaunch
            ? (getTranslated('relaunch_auction', context) ?? 'Relaunch Auction')
            : (getTranslated('add_auction_product', context) ?? ""),
        widget: GeneratesLeftCount(isAuction: true),

        isFilter: true,
        isAction: true,
      ),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeDefault,
              vertical: Dimensions.paddingSizeSmall,
            ),
            height: 60,
            child: AddProductTitleBar(
              tabController: _tabController,
              tabs: [
                Tab(text: getTranslated('general_info', context) ?? 'General Info'),
                Tab(text: getTranslated('auction_info', context) ?? 'Auction Info'),
                Tab(text: getTranslated('seo', context) ?? 'SEO'),
              ],
            ),
          ),

          _buildAuctionProductFlexible(),
        ],
      ),
    );
  }

  Flexible _buildAuctionProductFlexible() {
    return Flexible(
      child: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          AddAuctionProductScreen(
            key: _generalInfoKey,
            onNext: _onGeneralInfoNext,
            auctionProduct: widget.auctionProduct,
          ),

          AuctionInfoScreen(
            key: _auctionInfoKey,
            onBack: () => _tabController.animateTo(0),
            onNext: _onAuctionInfoNext,
            auctionProduct: widget.auctionProduct,
            isRelaunch: widget.isRelaunch,
            getProductTitle: () => _generalInfoKey.currentState?.titleControllerList[0].text ?? '',
            getProductDescription: () => _generalInfoKey.currentState?.descriptionControllerList[0].text ?? '',

          ),

          _buildAuctionProductAddAuctionProductSeoScreen(),



        ],
      ),
    );
  }

  AddAuctionProductSeoScreen _buildAuctionProductAddAuctionProductSeoScreen() {
    return AddAuctionProductSeoScreen(
      key: _seoKey,
      isLastTab: true,

      getProductTitle: () => _generalInfoKey.currentState?.titleControllerList[0].text ?? '',
      getProductDescription: () => _generalInfoKey.currentState?.descriptionControllerList[0].text ?? '',

      initialMetaTitle: widget.auctionProduct?.seoInfo?.title ??  '',
      initialMetaDescription: widget.auctionProduct?.seoInfo?.description ?? '',

      initialMetaIndex: widget.auctionProduct?.seoInfo?.index,
      initialMetaNoFollow: widget.auctionProduct?.seoInfo?.noFollow,
      initialMetaNoImageIndex: widget.auctionProduct?.seoInfo?.noImageIndex,
      initialMetaNoArchive: widget.auctionProduct?.seoInfo?.noArchive,
      initialMetaNoSnippet: widget.auctionProduct?.seoInfo?.noSnippet,
      initialMetaMaxSnippet: widget.auctionProduct?.seoInfo?.maxSnippet,
      initialMetaMaxSnippetValue: widget.auctionProduct?.seoInfo?.maxSnippetValue,
      initialMetaMaxVideoPreview: widget.auctionProduct?.seoInfo?.maxVideoPreview,
      initialMetaMaxVideoPreviewValue: widget.auctionProduct?.seoInfo?.maxVideoPreviewValue,
      initialMetaMaxImagePreview: widget.auctionProduct?.seoInfo?.maxImagePreview,
      initialMetaMaxImagePreviewValue: widget.auctionProduct?.seoInfo?.maxImagePreviewValue,
      initialMetaImage: (widget.auctionProduct?.seoInfo?.imageFullUrl?.path ?? '').isNotEmpty
          ? widget.auctionProduct!.seoInfo!.imageFullUrl!.path
          : widget.auctionProduct?.metaImageFullUrl?.path,
       onNext: _onSubmit,
    );
  }
}

class AddProductTitleBar extends StatelessWidget {
  final TabController tabController;
  final List<Tab> tabs;

  const AddProductTitleBar({
    super.key,
    required this.tabController,
    required this.tabs,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: TabBar(
        labelPadding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
        controller: tabController,
        tabs: tabs,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.grey,
        indicatorColor: Theme.of(context).primaryColor,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: EdgeInsets.zero,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
          border: Border.all(color: Theme.of(context).primaryColor),
          color: Theme.of(context).primaryColor,
        ),
      ),
    );
  }
}
