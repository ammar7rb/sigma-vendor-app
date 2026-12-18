import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_contoller.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_media_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/auction_ai_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auctionAi/auction_ai_seo_model.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/product_seo_widget.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/seo_setup_widget.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';

class AddAuctionProductSeoScreen extends StatefulWidget {
  final VoidCallback? onNext;
  final bool isLastTab;


  final String Function()? getProductTitle;
  final String Function()? getProductDescription;

  final String? initialMetaTitle;
  final String? initialMetaDescription;
  final String? initialMetaIndex;
  final String? initialMetaNoFollow;
  final String? initialMetaNoArchive;
  final String? initialMetaNoImageIndex;
  final String? initialMetaNoSnippet;
  final String? initialMetaMaxSnippet;
  final String? initialMetaMaxSnippetValue;
  final String? initialMetaMaxVideoPreview;
  final String? initialMetaMaxVideoPreviewValue;
  final String? initialMetaMaxImagePreview;
  final String? initialMetaMaxImagePreviewValue;
  final String? initialMetaImage;

  const AddAuctionProductSeoScreen({
    super.key,
    this.onNext,
    this.isLastTab = false,
    this.getProductTitle,
    this.getProductDescription,
    this.initialMetaTitle,
    this.initialMetaDescription,
    this.initialMetaIndex,
    this.initialMetaNoFollow,
    this.initialMetaNoArchive,
    this.initialMetaNoImageIndex,
    this.initialMetaNoSnippet,
    this.initialMetaMaxSnippet,
    this.initialMetaMaxSnippetValue,
    this.initialMetaMaxVideoPreview,
    this.initialMetaMaxVideoPreviewValue,
    this.initialMetaMaxImagePreview,
    this.initialMetaMaxImagePreviewValue,
    this.initialMetaImage,
  });

  @override
  AddAuctionProductSeoScreenState createState() => AddAuctionProductSeoScreenState();
}

class AddAuctionProductSeoScreenState extends State<AddAuctionProductSeoScreen> with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  TabController? _tabController;
  int _pendingSeoAiRequests = 0;
  bool _disposed = false;
  final TextEditingController metaTitleController = TextEditingController();
  final TextEditingController metaDescriptionController = TextEditingController();

  // New dynamic meta fields
  String? metaIndex = 'index';
  bool metaNoFollow = false;
  bool metaNoArchive = false;
  bool metaNoImageIndex = false;
  bool metaNoSnippet = false;

  bool metaMaxSnippet = false;
  final TextEditingController metaMaxSnippetValueController = TextEditingController();

  bool metaMaxVideoPreview = false;
  final TextEditingController metaMaxVideoPreviewValueController = TextEditingController();

  bool metaMaxImagePreview = false;
  String metaMaxImagePreviewValue = '2';

  @override
  void initState() {
    super.initState();

    final languages = Provider.of<SplashController>(context, listen: false).configModel?.languageList ?? [];
    _tabController = TabController(
      length: languages.isNotEmpty ? languages.length : 1,
      initialIndex: 0,
      vsync: this,
    );
    final auctionController = Provider.of<AddAuctionProductController>(context, listen: false);
    _applyInitialLocalFields();
    _addSeoControllerListeners(auctionController);

    final aiController = Provider.of<AuctionAiController>(context, listen: false);
    final requestTypeImage = aiController.requestTypeImage;
    if (!requestTypeImage) {
      aiController.setRequestType(false, willUpdate: false);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncInitialSeoFields(auctionController);
      if (requestTypeImage) _loadData();
    });
  }

  bool _isInitialFlagActive(String? value, [String? keyword]) {
    return value == '1' || (keyword != null && value == keyword) || value?.toLowerCase() == 'true';
  }

  void _applyInitialLocalFields() {
    _applyInitialTextFields();
    _applyInitialIndexAndFlagFields();
    _applyInitialValueFields();
  }

  void _applyInitialTextFields() {
    if (widget.initialMetaTitle != null && widget.initialMetaTitle!.isNotEmpty) {
      metaTitleController.text = widget.initialMetaTitle!;
    }
    if (widget.initialMetaDescription != null && widget.initialMetaDescription!.isNotEmpty) {
      metaDescriptionController.text = widget.initialMetaDescription!;
    }
  }

  void _applyInitialIndexAndFlagFields() {
    if (widget.initialMetaIndex != null) {
      metaIndex = widget.initialMetaIndex;
    }
    if (widget.initialMetaNoFollow != null) {
      metaNoFollow = _isInitialFlagActive(widget.initialMetaNoFollow, 'nofollow');
    }
    if (widget.initialMetaNoArchive != null) {
      metaNoArchive = _isInitialFlagActive(widget.initialMetaNoArchive, 'noarchive');
    }
    if (widget.initialMetaNoImageIndex != null) {
      metaNoImageIndex = _isInitialFlagActive(widget.initialMetaNoImageIndex, 'noimageindex');
    }
    if (widget.initialMetaNoSnippet != null) {
      metaNoSnippet = _isInitialFlagActive(widget.initialMetaNoSnippet, 'nosnippet');
    }
    if (widget.initialMetaMaxSnippet != null) {
      metaMaxSnippet = _isInitialFlagActive(widget.initialMetaMaxSnippet);
    }
  }

  void _applyInitialValueFields() {
    if (widget.initialMetaMaxSnippetValue != null) {
      metaMaxSnippetValueController.text = widget.initialMetaMaxSnippetValue!;
    }
    if (widget.initialMetaMaxVideoPreview != null) {
      metaMaxVideoPreview = _isInitialFlagActive(widget.initialMetaMaxVideoPreview);
    }
    if (widget.initialMetaMaxVideoPreviewValue != null) {
      metaMaxVideoPreviewValueController.text = widget.initialMetaMaxVideoPreviewValue!;
    }
    if (widget.initialMetaMaxImagePreview != null) {
      metaMaxImagePreview = _isInitialFlagActive(widget.initialMetaMaxImagePreview);
    }
    if (widget.initialMetaMaxImagePreviewValue != null) {
      final stored = widget.initialMetaMaxImagePreviewValue ?? '';
      metaMaxImagePreviewValue = ['0', '1', '2'].contains(stored) ? stored : '2';
    }
  }

  void _addSeoControllerListeners(AddAuctionProductController auctionController) {
    metaTitleController.addListener(() {
      auctionController.updateSeoFields(metaTitle: metaTitleController.text);
    });
    metaDescriptionController.addListener(() {
      auctionController.updateSeoFields(metaDescription: metaDescriptionController.text);
    });
    metaMaxSnippetValueController.addListener(() {
      auctionController.updateSeoFields(metaMaxSnippetValue: metaMaxSnippetValueController.text);
    });
    metaMaxVideoPreviewValueController.addListener(() {
      auctionController.updateSeoFields(metaMaxVideoPreviewValue: metaMaxVideoPreviewValueController.text);
    });
  }

  void _syncInitialSeoFields(AddAuctionProductController auctionController) {
    _syncInitialTextFieldValues(auctionController);
    _syncInitialIndexAndFlagValues(auctionController);
    _syncInitialValueAndPreviewFields(auctionController);
  }

  void _syncInitialTextFieldValues(AddAuctionProductController auctionController) {
    if (widget.initialMetaTitle != null && widget.initialMetaTitle!.isNotEmpty) {
      auctionController.updateSeoFields(metaTitle: widget.initialMetaTitle);
    }
    if (widget.initialMetaDescription != null && widget.initialMetaDescription!.isNotEmpty) {
      auctionController.updateSeoFields(metaDescription: widget.initialMetaDescription);
    }
  }

  void _syncInitialIndexAndFlagValues(AddAuctionProductController auctionController) {
    if (widget.initialMetaIndex != null) {
      auctionController.updateSeoFields(metaIndex: widget.initialMetaIndex);
    }
    if (widget.initialMetaNoFollow != null) {
      auctionController.updateSeoFields(metaNoFollow: metaNoFollow ? 'nofollow' : '0');
    }
    if (widget.initialMetaNoArchive != null) {
      auctionController.updateSeoFields(metaNoArchive: metaNoArchive ? '1' : '0');
    }
    if (widget.initialMetaNoImageIndex != null) {
      auctionController.updateSeoFields(metaNoImageIndex: metaNoImageIndex ? '1' : '0');
    }
    if (widget.initialMetaNoSnippet != null) {
      auctionController.updateSeoFields(metaNoSnippet: metaNoSnippet ? '1' : '0');
    }
    if (widget.initialMetaMaxSnippet != null) {
      auctionController.updateSeoFields(metaMaxSnippet: metaMaxSnippet ? '1' : '0');
    }
  }

  void _syncInitialValueAndPreviewFields(AddAuctionProductController auctionController) {
    if (widget.initialMetaMaxSnippetValue != null) {
      auctionController.updateSeoFields(metaMaxSnippetValue: widget.initialMetaMaxSnippetValue);
    }
    if (widget.initialMetaMaxVideoPreview != null) {
      auctionController.updateSeoFields(metaMaxVideoPreview: metaMaxVideoPreview ? '1' : '0');
    }
    if (widget.initialMetaMaxVideoPreviewValue != null) {
      auctionController.updateSeoFields(metaMaxVideoPreviewValue: widget.initialMetaMaxVideoPreviewValue);
    }
    if (widget.initialMetaMaxImagePreview != null) {
      auctionController.updateSeoFields(metaMaxImagePreview: metaMaxImagePreview ? '1' : '0');
    }
    if (widget.initialMetaMaxImagePreviewValue != null) {
      auctionController.updateSeoFields(metaMaxImagePreviewValue: metaMaxImagePreviewValue);
    }
    if (widget.initialMetaImage != null) {
      auctionController.updateSeoFields(metaImage: widget.initialMetaImage);
    }
  }

  void _disposeTextControllers() {
    metaTitleController.dispose();
    metaDescriptionController.dispose();
    metaMaxSnippetValueController.dispose();
    metaMaxVideoPreviewValueController.dispose();
  }

  @override
  void dispose() {
    _disposed = true;
    _tabController?.dispose();
    if (_pendingSeoAiRequests == 0) {
      _disposeTextControllers();
    }
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;


  Future<void> _loadData() async {
    final aiController = Provider.of<AuctionAiController>(context, listen: false);

    final title = widget.getProductTitle?.call() ?? '';
    final description = widget.getProductDescription?.call() ?? '';

    if (aiController.requestTypeImage) {
      await _requestAiSeo(title, description, formInit: true);
    }
    aiController.setRequestType(false, willUpdate: false);
  }

  Future<void> _requestAiSeo(String title, String description, {bool formInit = false}) async {
    final aiController = Provider.of<AuctionAiController>(context, listen: false);
    _pendingSeoAiRequests++;
    try {
      await aiController.generateMetaSeoSetup(
        title: title,
        description: description,
        seoTitleController: metaTitleController,
        seoDescriptionController: metaDescriptionController,
        formInit: formInit,
      );
    } finally {
      _pendingSeoAiRequests--;
      if (_disposed && _pendingSeoAiRequests == 0) {
        _disposeTextControllers();
      }
    }
    if (!mounted) return;
    _applyAiSeoFields(aiController);
  }


  @override
  Widget build(BuildContext context) {
    super.build(context);
    final mediaController = Provider.of<AddAuctionProductMediaController>(context);
    final bool aiEnabled = Provider.of<SplashController>(context, listen: false).configModel?.isAiFeatureActive == 1;

    return Consumer<AuctionAiController>(
      builder: (context, aiController, _) => _buildScreen(context, mediaController, aiController, aiEnabled),
    );
  }

  Scaffold _buildScreen(
    BuildContext context,
    AddAuctionProductMediaController mediaController,
    AuctionAiController aiController,
    bool aiEnabled,
  ) {
    return Scaffold(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          Expanded(
            child: SingleChildScrollView(
              child: _buildSeoContent(context, mediaController, aiController, aiEnabled),
            ),
          ),
          _buildBottomSection(aiController),
        ],
      ),
    );
  }

  Column _buildSeoContent(
    BuildContext context,
    AddAuctionProductMediaController mediaController,
    AuctionAiController aiController,
    bool aiEnabled,
  ) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMediaControllerProductSeoWidget(mediaController, aiController, aiEnabled),
        const SizedBox(height: Dimensions.paddingSizeDefault),
        _buildSeoSetupWidget(context, aiController, aiEnabled),
      ],
    );
  }

  Consumer2<ThemeController, AddAuctionProductController> _buildBottomSection(AuctionAiController aiController) {
    return Consumer2<ThemeController, AddAuctionProductController>(
      builder: (context, themeController, auctionController, _) {
        return _buildThemeControllerContainer(context, themeController, aiController, auctionController);
      },
    );
  }

  SeoSetupWidget _buildSeoSetupWidget(BuildContext context, AuctionAiController aiController, bool aiEnabled) {
    return SeoSetupWidget(
      onAiTap: aiEnabled ? _onSeoAiTap : null,
      isAiGenerating: aiController.metaSeoLoading,
      metaIndex: metaIndex,
      onMetaIndexChanged: _onMetaIndexChanged,
      metaNoFollow: metaNoFollow,
      onMetaNoFollowChanged: _onMetaNoFollowChanged,
      metaNoArchive: metaNoArchive,
      onMetaNoArchiveChanged: _onMetaNoArchiveChanged,
      metaNoImageIndex: metaNoImageIndex,
      onMetaNoImageIndexChanged: _onMetaNoImageIndexChanged,
      metaNoSnippet: metaNoSnippet,
      onMetaNoSnippetChanged: _onMetaNoSnippetChanged,
      metaMaxSnippet: metaMaxSnippet,
      onMetaMaxSnippetChanged: _onMetaMaxSnippetChanged,
      metaMaxSnippetValueController: metaMaxSnippetValueController,
      metaMaxVideoPreview: metaMaxVideoPreview,
      onMetaMaxVideoPreviewChanged: _onMetaMaxVideoPreviewChanged,
      metaMaxVideoPreviewValueController: metaMaxVideoPreviewValueController,
      metaMaxImagePreview: metaMaxImagePreview,
      onMetaMaxImagePreviewChanged: _onMetaMaxImagePreviewChanged,
      metaMaxImagePreviewValue: metaMaxImagePreviewValue,
      onMetaMaxImagePreviewValueChanged: (val) => _handleUpdateSeoFieldsMetaMaxImagePreviewValueChanged(val, context),
    );
  }

  void _onMetaIndexChanged(String? val) {
    setState(() => metaIndex = val);
    Provider.of<AddAuctionProductController>(context, listen: false).updateSeoFields(metaIndex: val);
  }

  void _onMetaNoFollowChanged(bool? val) {
    setState(() => metaNoFollow = val == true);
    Provider.of<AddAuctionProductController>(context, listen: false).updateSeoFields(metaNoFollow: val == true ? 'nofollow' : '0');
  }

  void _onMetaNoArchiveChanged(bool? val) {
    setState(() => metaNoArchive = val == true);
    Provider.of<AddAuctionProductController>(context, listen: false).updateSeoFields(metaNoArchive: val == true ? '1' : '0');
  }

  void _onMetaNoImageIndexChanged(bool? val) {
    setState(() => metaNoImageIndex = val == true);
    Provider.of<AddAuctionProductController>(context, listen: false).updateSeoFields(metaNoImageIndex: val == true ? '1' : '0');
  }

  void _onMetaNoSnippetChanged(bool? val) {
    setState(() => metaNoSnippet = val == true);
    Provider.of<AddAuctionProductController>(context, listen: false).updateSeoFields(metaNoSnippet: val == true ? '1' : '0');
  }

  void _onMetaMaxSnippetChanged(bool val) {
    setState(() => metaMaxSnippet = val);
    Provider.of<AddAuctionProductController>(context, listen: false).updateSeoFields(metaMaxSnippet: val ? '1' : '0');
  }

  void _onMetaMaxVideoPreviewChanged(bool val) {
    setState(() => metaMaxVideoPreview = val);
    Provider.of<AddAuctionProductController>(context, listen: false).updateSeoFields(metaMaxVideoPreview: val ? '1' : '0');
  }

  void _onMetaMaxImagePreviewChanged(bool val) {
    setState(() => metaMaxImagePreview = val);
    Provider.of<AddAuctionProductController>(context, listen: false).updateSeoFields(metaMaxImagePreview: val ? '1' : '0');
  }

  void _handleUpdateSeoFieldsMetaMaxImagePreviewValueChanged(String? val, BuildContext context) {
    if (val != null) {
      setState(() => metaMaxImagePreviewValue = val);
      Provider.of<AddAuctionProductController>(context, listen: false).updateSeoFields(metaMaxImagePreviewValue: val);
    }
  }

  ProductSeoWidget _buildMediaControllerProductSeoWidget(AddAuctionProductMediaController mediaController, AuctionAiController aiController, bool aiEnabled) {
    return ProductSeoWidget(
      nameController: metaTitleController,
      descriptionController: metaDescriptionController,
      image: mediaController.metaImageFile,
      existingImageUrl: mediaController.existingMetaImageUrl,
      onImagePick: mediaController.pickMetaImage,
      onImageRemove: mediaController.removeMetaImage,
      onRemoveExistingImage: mediaController.clearExistingMetaImage,
      isAiGenerating: aiController.metaSeoLoading,
      onAiTap: aiEnabled ? _onSeoAiTap : null,
    );
  }

  Container _buildThemeControllerContainer(BuildContext context, ThemeController themeController, AuctionAiController aiController, AddAuctionProductController auctionController) {
    return Container(
      padding:
      const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.grey[
            themeController.darkTheme ? 800 : 200]!,
            spreadRadius: 0.5,
            blurRadius: 0.3,
          ),
        ],
      ),
      child: aiController.addProductMetaScreenLoading
          ? Container(
        width: double.infinity,
        height: 50,
        padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.paddingSizeDefault),
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor.withValues(alpha: 0.30),
          borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall)),
        child: _buildAiIsGeneratingProductDetailsRow(context),
      ) : SizedBox(
        height: 50,
        child: _buildSubmitInkWell(auctionController, context),
      ),
    );
  }

  Row _buildAiIsGeneratingProductDetailsRow(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            getTranslated('ai_is_generating_product_details', context) ?? 'AI is generating product details…',
            style: robotoMedium.copyWith(
              color: Theme.of(context).textTheme.bodyLarge?.color,
              fontSize: Dimensions.fontSizeSmall,
            ),
            maxLines: 2,
          ),
        ),
        const SizedBox(
            width: Dimensions.paddingSizeExtraSmall),
        Shimmer.fromColors(
          baseColor: Theme.of(context).hintColor.withValues(alpha: 0.18),
          highlightColor: Theme.of(context).hintColor.withValues(alpha: 0.06),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome, color: Theme.of(context).primaryColor),
              const SizedBox(width: Dimensions.paddingSizeExtraSmall),
              Text(
                getTranslated('generating', context) ?? 'Generating…',
                style: robotoBold.copyWith(color: Theme.of(context).primaryColor),
              ),
            ],
          ),
        ),
      ],
    );
  }

  InkWell _buildSubmitInkWell(AddAuctionProductController auctionController, BuildContext context) {
    return InkWell(
      onTap: auctionController.isLoading ? null : widget.onNext,
      child: Container(
        width: double.infinity,
        height: 40,
        decoration: BoxDecoration(
          color: auctionController.isLoading
              ? Theme.of(context).primaryColor.withValues(alpha: 0.6)
              : Theme.of(context).primaryColor,
          borderRadius: BorderRadius.circular(
              Dimensions.paddingSizeExtraSmall),
        ),
        child: Center(
          child: auctionController.isLoading
              ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).cardColor),
                  ),
                )
              : Text(
                  widget.isLastTab ? getTranslated('submit', context) ?? 'Submit' : getTranslated('next', context) ?? 'Next',
                  style: titilliumBold.copyWith(color: Colors.white)),
        ),
      ),
    );
  }

  void _applyAiSeoFields(AuctionAiController aiController) {
    if (!mounted) return;
    final seoData = aiController.metaSeoInfo?.data?.data;
    if (seoData == null) return;
    final auctionController = Provider.of<AddAuctionProductController>(context, listen: false);
    setState(() {
      _applyAiSeoIndexAndFlags(seoData, auctionController);
      _applyAiSeoPreviewFields(seoData, auctionController);
    });
  }

  void _applyAiSeoIndexAndFlags(AuctionSEO seoData, AddAuctionProductController auctionController) {
    if (seoData.metaIndex != null && seoData.metaIndex!.isNotEmpty) {
      metaIndex = seoData.metaIndex;
      auctionController.updateSeoFields(metaIndex: seoData.metaIndex);
    }
    if (seoData.metaNoFollow != null) {
      metaNoFollow = seoData.metaNoFollow == 1;
      auctionController.updateSeoFields(metaNoFollow: metaNoFollow ? 'nofollow' : '0');
    }
    if (seoData.metaNoArchive != null) {
      metaNoArchive = seoData.metaNoArchive == 1;
      auctionController.updateSeoFields(metaNoArchive: metaNoArchive ? '1' : '0');
    }
    if (seoData.metaNoImageIndex != null) {
      metaNoImageIndex = seoData.metaNoImageIndex == 1;
      auctionController.updateSeoFields(metaNoImageIndex: metaNoImageIndex ? '1' : '0');
    }
    if (seoData.metaNoSnippet != null) {
      metaNoSnippet = seoData.metaNoSnippet == 1;
      auctionController.updateSeoFields(metaNoSnippet: metaNoSnippet ? '1' : '0');
    }
    if (seoData.metaMaxSnippet != null) {
      metaMaxSnippet = seoData.metaMaxSnippet == 1;
      auctionController.updateSeoFields(metaMaxSnippet: metaMaxSnippet ? '1' : '0');
    }
  }

  void _applyAiSeoPreviewFields(AuctionSEO seoData, AddAuctionProductController auctionController) {
    if (seoData.metaMaxSnippetValue != null) {
      metaMaxSnippetValueController.text = seoData.metaMaxSnippetValue.toString();
      auctionController.updateSeoFields(metaMaxSnippetValue: seoData.metaMaxSnippetValue.toString());
    }
    if (seoData.metaMaxVideoPreview != null) {
      metaMaxVideoPreview = seoData.metaMaxVideoPreview == 1;
      auctionController.updateSeoFields(metaMaxVideoPreview: metaMaxVideoPreview ? '1' : '0');
    }
    if (seoData.metaMaxVideoPreviewValue != null) {
      metaMaxVideoPreviewValueController.text = seoData.metaMaxVideoPreviewValue.toString();
      auctionController.updateSeoFields(metaMaxVideoPreviewValue: seoData.metaMaxVideoPreviewValue.toString());
    }
    if (seoData.metaMaxImagePreview != null) {
      metaMaxImagePreview = seoData.metaMaxImagePreview == 1;
      auctionController.updateSeoFields(metaMaxImagePreview: metaMaxImagePreview ? '1' : '0');
    }
    if (seoData.metaMaxImagePreviewValue != null && seoData.metaMaxImagePreviewValue!.isNotEmpty) {
      final aiVal = seoData.metaMaxImagePreviewValue!;
      metaMaxImagePreviewValue = ['0', '1', '2'].contains(aiVal) ? aiVal : '2';
      auctionController.updateSeoFields(metaMaxImagePreviewValue: metaMaxImagePreviewValue);
    }
  }

  Future<void> _onSeoAiTap() async {
    final title = widget.getProductTitle?.call() ?? '';
    final description = widget.getProductDescription?.call() ?? '';

    if (title.isEmpty) {
      showCustomSnackBarWidget(getTranslated('product_name_required', context) ?? 'Please enter a product name first', context);
      return;
    }
    if (description.isEmpty) {
      showCustomSnackBarWidget(getTranslated('please_input_all_des', context) ?? 'Please enter a product description first', context);
      return;
    }

    await _requestAiSeo(title, description);
  }

}
