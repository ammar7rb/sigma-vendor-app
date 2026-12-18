import 'package:autocomplete_textfield/autocomplete_textfield.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_button_widget.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_tax_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/add_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/widgets/add_product_section_widget.dart';
import 'package:sixvalley_vendor_app/features/ai/controllers/ai_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/shop/controllers/shop_controller.dart';
import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/main.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';
import 'package:sixvalley_vendor_app/utill/styles.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';

class AddProductSeoScreen extends StatefulWidget {
  final ValueChanged<bool>? isSelected;
  final Product? product;
  final int? slotId;
  final String? slotReservationToken;
  final String? unitPrice;
  final String? discount;
  final String? currentStock;
  final String? minimumOrderQuantity;
  final List<int?>? tax;
  final String? shippingCost;
  final String? categoryId;
  final String? subCategoryId;
  final String? subSubCategoryId;
  final String? brandyId;
  final String? brandName;
  final String? unit;
  final String? title;
  final String? description;
  final AddProductModel? addProduct;
  final Function(int) onTabChanged;

  const AddProductSeoScreen(
      {super.key,
      this.isSelected,
      required this.product,
      this.slotId,
      this.slotReservationToken,
      required this.addProduct,
      this.unitPrice,
      this.tax,
      this.discount,
      this.currentStock,
      this.shippingCost,
      this.categoryId,
      this.subCategoryId,
      this.subSubCategoryId,
      this.brandyId,
      this.brandName,
      this.unit,
      this.minimumOrderQuantity,
      this.title,
      this.description,
      required this.onTabChanged});

  @override
  AddProductSeoScreenState createState() => AddProductSeoScreenState();
}

class AddProductSeoScreenState extends State<AddProductSeoScreen>
    with AutomaticKeepAliveClientMixin {
  bool isSelected = false;
  final TextEditingController _seoTitleController = TextEditingController();
  final TextEditingController _seoDescriptionController =
      TextEditingController();
  AutoCompleteTextField? searchTextField;
  GlobalKey<AutoCompleteTextFieldState<String>> key = GlobalKey();
  SimpleAutoCompleteTextField? textField;
  bool showWhichErrorText = false;
  late bool _update;
  Product? _product;
  AddProductModel? _addProduct;
  String? thumbnailImage = '', metaImage = '';
  int addColor = 0;
  List<String> tagList = [];
  final categoryController =
      Provider.of<CategoryController>(Get.context!, listen: false);

  @override
  void dispose() {
    _seoTitleController.dispose();
    _seoDescriptionController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _update = widget.product != null;
    _addProduct = widget.addProduct;
    if (_update) {
      _applyExistingProductFields();
    } else {
      _applyNewProductDefaults();
    }
    _applySearchTagSuggestions();
    _loadData();
  }

  void _applyExistingProductFields() {
    if (_product!.tags != null) {
      for (int i = 0; i < _product!.tags!.length; i++) {
        tagList.add(_product!.tags![i].tag!);
      }
    }
    _seoTitleController.text = _product!.metaSeoInfo != null
        ? _product!.metaSeoInfo?.metaTitle ?? ''
        : _product!.metaTitle ?? '';
    _seoDescriptionController.text = _product!.metaSeoInfo != null
        ? _product!.metaSeoInfo?.metaDescription ?? ''
        : _product!.metaDescription ?? '';
    thumbnailImage = _product!.thumbnail;
    metaImage = _product!.metaImage;

    if (_product?.imagesFullUrl != null) {
      List<Map<String, dynamic>>? productImages = [];
      for (int i = 0; i < _product!.imagesFullUrl!.length; i++) {
        productImages.add({
          "image_name": _product?.imagesFullUrl?[i].key ?? '',
          "storage": null,
        });
      }
      // Provider.of<AddProductController>(context,listen: false).productReturnImage = productImages;
    }
  }

  void _applyNewProductDefaults() {
    AddProductController addProductController =
        Provider.of<AddProductController>(context, listen: false);
    _seoTitleController.text =
        addProductController.titleControllerList[0].text;
    _product = Product();
    _addProduct = AddProductModel();
    Provider.of<AddProductController>(Get.context!, listen: false)
        .resetMetaSeoInfo();
  }

  void _applySearchTagSuggestions() {
    final searchTags = Provider.of<AiController>(context, listen: false)
            .generalSetupModel
            ?.data
            ?.searchTags ??
        const <String>[];
    for (final tag in searchTags) {
      if (tag.isNotEmpty && !tagList.contains(tag)) {
        tagList.add(tag);
      }
    }
  }

  Future<void> _loadData() async {
    final ai = context.read<AiController>();
    if (!ai.requestTypeImage) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await ai.generateMetaSeoSetup(
        title: widget.title ?? '',
        description: widget.description ?? '',
        seoTitleController: _seoTitleController,
        seoDescriptionController: _seoDescriptionController,
        isActive: () => mounted,
        formInit: true);
    if (mounted) ai.setRequestType(false, willUpdate: false);
  }

  // @override
  // void didUpdateWidget(AddProductSeoScreen oldWidget) {
  //   super.didUpdateWidget(oldWidget);
  //
  //   // Check if the product/unitPrice changed
  //   if (widget.unitPrice != oldWidget.unitPrice) {
  //     // Force update your local controllers or variables here
  //     print("SEO Screen Updated with Price: ${widget.unitPrice}");
  //
  //     // Example: if you have a controller
  //     // _unitPriceController.text = widget.unitPrice ?? '';
  //
  //     // If you are just using variables, call setState to refresh the UI
  //     setState(() {});
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, result) async {
        Provider.of<AddProductController>(context, listen: false)
            .setSelectedPageIndex(1, isUpdate: true);
      },
      child: Scaffold(
        body: SafeArea(
          child: Consumer<VariationController>(
            builder: (context, variationController, _) =>
                Consumer<AddProductController>(
              builder: (context, resProvider, _) => Column(
                children: [
                  Expanded(
                    child: _buildVariationControllerSingleChildScrollView(
                        variationController, context),
                  ),
                  _buildBottomSubmitBar(
                      context, resProvider, variationController),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSubmitBar(
    BuildContext context,
    AddProductController resProvider,
    VariationController variationController,
  ) {
    return Consumer<AiController>(
      builder: (context, aiController, _) =>
          Consumer<AddProductImageController>(
        builder: (context, imageController, _) => Container(
          height: 80,
          padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: [
              BoxShadow(
                color: Colors.grey[
                    Provider.of<ThemeController>(context).darkTheme
                        ? 800
                        : 200]!,
                spreadRadius: 0.5,
                blurRadius: 0.3,
              ),
            ],
          ),
          child: _buildSubmitBarContent(
              context, resProvider, variationController, aiController, imageController),
        ),
      ),
    );
  }

  Widget _buildSubmitBarContent(
    BuildContext context,
    AddProductController resProvider,
    VariationController variationController,
    AiController aiController,
    AddProductImageController imageController,
  ) {
    if (aiController.addProductMetaScreenLoading) {
      return _buildAiIsGeneratingProductDetailsContainer(context);
    }
    if (resProvider.isLoading || imageController.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Row(
      children: [
        Expanded(child: _buildGoBackInkWell(resProvider, context)),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Expanded(
          child: CustomButtonWidget(
            btnTxt: _update
                ? getTranslated('update', context)
                : getTranslated('seller_product_save', context),
            buttonHeight: 55,
            onTap: () => _handleSubmitProduct(
                context, resProvider, variationController, imageController),
          ),
        ),
      ],
    );
  }

  Future<void> _handleSubmitProduct(
    BuildContext context,
    AddProductController resProvider,
    VariationController variationController,
    AddProductImageController imageController,
  ) async {
    if (resProvider.isLoading || imageController.isLoading) return;
    resProvider.initUpload();
    if (!_validateBeforeSubmit(
        context, resProvider, variationController, imageController)) {
      return;
    }
    _syncShopSetupGuide(context);
    _populateProductForSubmission(context, resProvider, variationController);
    if (context.mounted) {
      await resProvider.addProduct(
        context,
        _product!,
        _addProduct!,
        thumbnailImage,
        metaImage,
        !_update,
        tagList,
      );
    }
  }

  bool _validateBeforeSubmit(
    BuildContext context,
    AddProductController resProvider,
    VariationController variationController,
    AddProductImageController imageController,
  ) {
    final categoryCtrl = Provider.of<CategoryController>(context, listen: false);
    final digitalCtrl =
        Provider.of<DigitalProductController>(context, listen: false);
    final taxCtrl = Provider.of<AddProductTaxController>(context, listen: false);
    final configModel =
        Provider.of<SplashController>(context, listen: false).configModel;
    final isGeneralValid = resProvider.validateGeneralInfo(
      context,
      categoryController: categoryCtrl,
      imageController: imageController,
      existingProduct: widget.product,
      youtubeLink: resProvider.youtubeLinkController.text.trim(),
    );
    if (!isGeneralValid) {
      widget.onTabChanged(0);
      return false;
    }
    final isVariationValid = resProvider.validateVariations(
      context,
      digitalProductController: digitalCtrl,
      variationController: variationController,
      taxController: taxCtrl,
      imageController: imageController,
      configModel: configModel,
      unitPrice: resProvider.unitPriceController.text.trim(),
      currentStock: variationController.totalQuantityController.text.trim(),
      orderQuantity: resProvider.minimumOrderQuantityController.text.trim(),
      shippingCost: resProvider.shippingCostController.text.trim(),
      isUpdate: widget.product != null,
    );
    if (!isVariationValid) {
      widget.onTabChanged(1);
      return false;
    }
    return _validateRequiredProductImages(
        context, variationController, imageController);
  }

  bool _validateRequiredProductImages(
    BuildContext context,
    VariationController variationController,
    AddProductImageController imageController,
  ) {
    if (!_hasMissingRequiredImages(variationController, imageController)) {
      return true;
    }
    showCustomSnackBarWidget(
      getTranslated('upload_product_image', context),
      context,
      sanckBarType: SnackBarType.warning,
    );
    widget.onTabChanged(0);
    return false;
  }

  bool _hasMissingRequiredImages(
    VariationController variationController,
    AddProductImageController imageController,
  ) {
    final colorActive = (variationController.attributeList?.isNotEmpty ?? false) &&
        variationController.attributeList!.first.active;
    if (colorActive || imageController.withoutColor.isNotEmpty) return false;
    if (!_update) return true;
    return (widget.product?.imagesFullUrl ?? const []).isEmpty &&
        imageController.imagesWithoutColor.isEmpty;
  }

  void _syncShopSetupGuide(BuildContext context) {
    final shopController = Provider.of<ShopController>(context, listen: false);
    final guide = shopController.shopModel?.setupGuideApp;
    if (guide != null && guide['add_new_product'] != 1) {
      shopController.updateTutorialFlow('add_new_product');
      shopController.updateSetupGuideApp('add_new_product', 1);
    }
  }

  void _populateProductForSubmission(
    BuildContext context,
    AddProductController resProvider,
    VariationController variationController,
  ) {
    final titleList = <String>[
      resProvider.titleControllerList.first.text.trim(),
    ];
    final descriptionList = <String>[
      resProvider.descriptionControllerList.first.text.trim(),
    ];
    final unit = (widget.unit == null ||
            widget.unit!.isEmpty ||
            widget.unit == 'select_unit')
        ? null
        : widget.unit;
    final parsedBrandId = int.tryParse(widget.brandyId ?? '');
    final parsedUnitPrice = double.tryParse(
            (widget.unitPrice ?? resProvider.unitPriceController.text).trim()) ??
        0;
    final stockText = (widget.currentStock ?? '').trim();
    final minQtyText = (widget.minimumOrderQuantity ?? '').trim();
    _addProduct = AddProductModel()
      ..slotId = widget.slotId
      ..slotReservationToken = widget.slotReservationToken
      ..titleList = titleList
      ..descriptionList = descriptionList
      ..videoUrl = null
      ..brandName = widget.brandName
      ..colorCodeList = List<String?>.from(variationController.colorCodeList);
    _addProduct!.languageList = ['ar'];
    _populateProductFields(
      context,
      resProvider,
      unit: unit,
      parsedBrandId: parsedBrandId,
      parsedUnitPrice: parsedUnitPrice,
      parsedStock: stockText.isEmpty ? 999999 : (int.tryParse(stockText) ?? 999999),
      parsedMinQty: int.tryParse(minQtyText) ?? 1,
    );
  }

  void _populateProductFields(
    BuildContext context,
    AddProductController resProvider, {
    required String? unit,
    required int? parsedBrandId,
    required double parsedUnitPrice,
    required int parsedStock,
    required int parsedMinQty,
  }) {
    final digitalCtrl =
        Provider.of<DigitalProductController>(context, listen: false);
    final categoryCtrl = Provider.of<CategoryController>(context, listen: false);
    _product!.discount = 0;
    _product!.discountType = 'percent';
    _product!.productType = 'physical';
    _product!.shippingCost = 0;
    _product!
      ..taxIds = widget.tax
      ..taxModel = resProvider.taxTypeIndex == 0 ? 'include' : 'exclude'
      ..unitPrice = PriceConverter.systemCurrencyToDefaultCurrency(
          parsedUnitPrice, context)
      ..unit = unit
      ..code = resProvider.productCode.text
      ..multiplyWithQuantity = 0
      ..brandId = (parsedBrandId != null && parsedBrandId > 0) ? parsedBrandId : null
      ..metaTitle = null
      ..metaDescription = null
      ..currentStock = parsedStock
      ..minimumOrderQty = parsedMinQty;
    _populateCatalogFields(resProvider, digitalCtrl, categoryCtrl);
  }

  void _populateCatalogFields(
    AddProductController resProvider,
    DigitalProductController digitalCtrl,
    CategoryController categoryCtrl,
  ) {
    _product!
      ..digitalProductType =
          digitalCtrl.digitalProductTypeIndex == 0 ? 'ready_after_sell' : 'ready_product'
      ..saleUnitType = resProvider.saleUnitType
      ..piecesPerUnit = resProvider.saleUnitType == 'package'
          ? int.tryParse(resProvider.piecesPerUnitController.text.trim())
          : null
      ..length = double.tryParse(resProvider.lengthController.text.trim())
      ..width = double.tryParse(resProvider.widthController.text.trim())
      ..height = double.tryParse(resProvider.heightController.text.trim())
      ..dimensionUnit = resProvider.dimensionUnit
      ..weight = double.tryParse(resProvider.weightController.text.trim())
      ..weightUnit = resProvider.weightUnit
      ..noProductionExpiryDates = resProvider.noProductionExpiryDates
      ..productionDate = resProvider.productionDateController.text.trim()
      ..expiryDate = resProvider.expiryDateController.text.trim()
      ..categoryIds = [
        CategoryIds(id: widget.categoryId),
        if (categoryCtrl.subCategoryIndex != 0)
          CategoryIds(id: widget.subCategoryId),
      ];
  }

  SingleChildScrollView _buildVariationControllerSingleChildScrollView(VariationController variationController, BuildContext context) {
    return SingleChildScrollView(
      child: (variationController.attributeList != null &&
              variationController.attributeList!.isNotEmpty &&
              categoryController.categoryList != null &&
              Provider.of<SplashController>(context,
                          listen: false)
                      .colorList !=
                  null)
          ? _buildColumn(context)
          : const Padding(
              padding: EdgeInsets.only(top: 300.0),
              child: Center(child: CircularProgressIndicator()),
            ),
    );
  }

  Column _buildColumn(BuildContext context) {
    return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: 0),
          child: Column(
            children: [
              const SizedBox(
                  height:
                      Dimensions.paddingSizeSmall),
              _buildSellerProductReviewSubmitAddProductSectionWidget(context),
              const SizedBox(
                  height:
                      Dimensions.paddingSizeDefault),
              const SizedBox(
                  height:
                      Dimensions.paddingSizeDefault),
              const SizedBox(
                  height:
                      Dimensions.paddingSizeDefault),
            ],
          ),
        ),
        const SizedBox(
            height: Dimensions.paddingSizeExtraLarge),
      ]);
  }

  AddProductSectionWidget _buildSellerProductReviewSubmitAddProductSectionWidget(BuildContext context) {
    return AddProductSectionWidget(
      childrenPadding:
          Dimensions.paddingSizeMedium,
      title: getTranslated(
          'seller_product_review_submit',
          context)!,
      subTitle: getTranslated(
          'seller_product_review_hint',
          context)!,
      childrens: [
        const SizedBox(
            height: Dimensions
                .paddingSizeDefault),
        _buildProductNameReviewRow(context),
        _buildUnitPriceReviewRow(context),
        _ReviewRow(
          icon: Icons.inventory_outlined,
          label: getTranslated(
                  'current_stock',
                  context) ??
              '',
          value: (widget.currentStock ?? '').trim().isEmpty ||
                  (int.tryParse(widget.currentStock!) ?? 0) >= 999999
              ? 'غير محدد'
              : widget.currentStock!,
        ),
        const SizedBox(
            height: Dimensions
                .paddingSizeMedium),
      ],
    );
  }

  _ReviewRow _buildProductNameReviewRow(BuildContext context) {
    return _ReviewRow(
      icon: Icons.inventory_2_outlined,
      label: getTranslated(
              'product_name',
              context) ??
          '',
      value: widget.title ??
          getTranslated(
              'finance_not_set',
              context) ??
          '',
    );
  }

  _ReviewRow _buildUnitPriceReviewRow(BuildContext context) {
    return _ReviewRow(
      icon: Icons.payments_outlined,
      label: getTranslated(
              'unit_price', context) ??
          '',
      value: widget.unitPrice == null
          ? getTranslated(
                  'finance_not_set',
                  context) ??
              ''
          : PriceConverter.convertPrice(
              context,
              double.tryParse(
                  widget.unitPrice!)),
    );
  }

  Container _buildAiIsGeneratingProductDetailsContainer(BuildContext context) {
    return Container(
    width: MediaQuery.of(context).size.width,
    height: 40,
    margin: EdgeInsets.symmetric(
        vertical: Dimensions.paddingSizeSmall),
    padding: EdgeInsets.symmetric(
        horizontal:
            Dimensions.paddingSizeDefault),
    decoration: BoxDecoration(
      color: Theme.of(context)
          .primaryColor
          .withValues(alpha: 0.30),
      borderRadius: BorderRadius.circular(
          Dimensions.paddingSizeExtraSmall),
    ),
    child: Row(
      children: [
        Expanded(
            child: Text(
          getTranslated(
                  'ai_is_generating_product_details',
                  context) ??
              '',
          style: robotoMedium.copyWith(
              color: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.color,
              fontSize: Dimensions.fontSizeSmall),
          maxLines: 2,
        )),
        SizedBox(
            width:
                Dimensions.paddingSizeExtraSmall),
        _buildGeneratingShimmer(context),
      ],
    ));
  }

  Shimmer _buildGeneratingShimmer(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Theme.of(context)
          .hintColor
          .withValues(alpha: 0.18),
      highlightColor: Theme.of(context)
          .hintColor
          .withValues(alpha: 0.06),
      child: Row(children: [
        Icon(Icons.auto_awesome,
            color: Theme.of(context)
                .primaryColor),
        const SizedBox(
            width: Dimensions
                .paddingSizeExtraSmall),
        Text(
            getTranslated(
                    'generating', context) ??
                '',
            style: robotoBold.copyWith(
                color: Theme.of(context)
                    .primaryColor)),
      ]),
    );
  }

  InkWell _buildGoBackInkWell(AddProductController resProvider, BuildContext context) {
    return InkWell(
      splashColor: Colors.transparent,
      onTap: () {
        widget.onTabChanged(1);
        resProvider.setSelectedPageIndex(1,
            isUpdate: true);
      },
      child: CustomButtonWidget(
        isColor: true,
        btnTxt:
            '${getTranslated('go_back', context)}',
        backgroundColor: Theme.of(context)
            .hintColor
            .withValues(alpha: .6),
        buttonHeight: 55,
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}

class _ReviewRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ReviewRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
      child: Row(children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
          ),
          child: Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Expanded(
            child: Text(label,
                style: robotoRegular.copyWith(
                    color: Theme.of(context).hintColor))),
        Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: robotoBold.copyWith(
                    color: Theme.of(context).textTheme.bodyLarge?.color))),
      ]),
    );
  }
}

// AddProductSectionWidget(
//                                 title: getTranslated('product_video_image', context)!,
//                                 childrens: [
//                                   Padding(
//                                     padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeMedium, vertical: Dimensions.paddingSizeSmall),
//                                     child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                                       Row(
//                                         children: [
//                                           Image.asset(Images.alertCircle, width: Dimensions.paddingSizeDefault),
//                                           const SizedBox(width: Dimensions.paddingSizeSmall),
//
//                                           Text(getTranslated('provide_embedded_link', context)!,
//                                             style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: ColorHelper.blendColors(Colors.white, Theme.of(context).textTheme.bodyLarge!.color!, 0.7)),
//                                           ),
//                                         ],
//                                       ),
//                                       const SizedBox(height: Dimensions.paddingSizeMedium),
//
//                                       CustomTextFieldWidget(
//                                         border: true,
//                                         maxLine: 1,
//                                         textInputType: TextInputType.text,
//                                         controller: _youtubeLinkController,
//                                         focusNode: _youtubeLinkNode,
//                                         textInputAction: TextInputAction.done,
//                                         hintText: getTranslated('youtube_video_link', context)!,
//                                       ),
//                                       const SizedBox(height: Dimensions.paddingSizeExtraLarge),
//
//                                       Text(getTranslated('upload_thumbnail', context)!,
//                                           style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: ColorHelper.blendColors(Colors.white, Theme.of(context).textTheme.bodyLarge!.color!, 0.7))),
//                                       const SizedBox(height: Dimensions.paddingSizeSmall),
//
//                                       Consumer<AddProductImageController>(
//                                         builder: (context, addProductImageController, child){
//                                           return Container(
//                                             width: double.infinity,
//                                             padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
//                                             decoration: BoxDecoration(
//                                               color: Theme.of(context).primaryColor.withValues(alpha:0.10),
//                                               borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
//                                             ),
//                                             child: Align(alignment: Alignment.center, child: Stack(children: [
//                                               Padding(
//                                                 padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
//                                                 child: ClipRRect(
//                                                   borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
//                                                   child: addProductImageController.selectedLogoFile != null ?  Image.file(File(addProductImageController.selectedLogoFile!.path),
//                                                     width: 150, height: 160, fit: BoxFit.cover,
//                                                   ) : widget.product != null ? FadeInImage.assetNetwork(
//                                                     placeholder: Images.placeholderImage,
//                                                     image: _product!.thumbnailFullUrl?.path ?? '',
//                                                     height: 160, width: 150, fit: BoxFit.cover,
//                                                     imageErrorBuilder: (c, o, s) => Image.asset(Images.placeholderImage,
//                                                         height: 160, width: 150, fit: BoxFit.cover, color: Theme.of(context).highlightColor),
//                                                   ) : Image.asset(Images.placeholderImage, height: 160,
//                                                     width: 150, fit: BoxFit.cover, color: Theme.of(context).highlightColor,),
//                                                 ),
//                                               ),
//                                               Positioned( bottom: 0, right: 0, top: 0, left: 0,
//                                                 child: InkWell(
//                                                   splashColor: Colors.transparent,
//                                                   onTap: () => addProductImageController.pickImage(true,false, false, null, isAddProduct: widget.product == null),
//                                                   child: DottedBorder(
//                                                     options: RoundedRectDottedBorderOptions (
//                                                       dashPattern: const [4,5],
//                                                       color: Theme.of(context).hintColor,
//                                                       radius: const Radius.circular(Dimensions.paddingEye),
//                                                     ),
//                                                     child: Container(
//                                                       width: double.infinity,
//                                                       decoration: BoxDecoration(
//                                                         borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
//                                                       ),
//                                                       child: (addProductImageController.selectedLogoFile == null && (_product!.thumbnailFullUrl?.path == null || _product!.thumbnailFullUrl?.path == '')) ?
//                                                       Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//                                                         Image.asset(Images.uploadImageIcon, width: 40,),
//
//                                                         Text(getTranslated('upload_file', context)!, style: robotoRegular.copyWith(color: Theme.of(context).primaryColor.withValues(alpha: .7),))
//                                                       ],) : const SizedBox.shrink(),
//                                                     ),
//                                                   ),
//                                                 ),
//                                               ),
//                                             ])),
//                                           );
//                                         }
//                                       ),
//
//
//                                       const SizedBox(height: Dimensions.paddingSizeDefault),
//
//
//
//                                       const SizedBox(height: Dimensions.paddingSizeDefault),
//                                       Text(getTranslated('additional_product_images', context)!,
//                                           style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: ColorHelper.blendColors(Colors.white, Theme.of(context).textTheme.bodyLarge!.color!, 0.7))),
//                                       const SizedBox(height: Dimensions.paddingSizeDefault),
//
//                                       if(variationController.attributeList![0].active && variationController.attributeList![0].variants.isNotEmpty)
//                                         Consumer<AddProductImageController>(
//                                           builder: (context, addProductImageController, child) {
//                                             return GridView.builder(
//                                                 gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                                                   childAspectRatio: 1,
//                                                   crossAxisCount: 2,
//                                                   crossAxisSpacing: 10,
//                                                   mainAxisSpacing: 10,
//                                                 ),
//                                                 shrinkWrap: true,
//                                                 physics: const NeverScrollableScrollPhysics(),
//                                                 itemCount: addProductImageController.imagesWithColor.length,
//                                                 itemBuilder: (context, index){
//                                                   String colorString = '0xff000000';
//                                                   if(addProductImageController.imagesWithColor[index].color != null){
//                                                     if(addProductImageController.imagesWithColor[index].color != null){
//                                                       colorString = '0xff${addProductImageController.imagesWithColor[index].color!.substring(1, 7)}';
//                                                     }
//                                                   }
//
//                                                   Brightness brightness = ThemeData.estimateBrightnessForColor(Color(int.parse(colorString)));
//
//
// // Pick icon color based on brightness
//                                                   Color iconColor = (brightness == Brightness.dark) ? Colors.white : Colors.black;
//
//                                                   return Padding(
//                                                     padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
//                                                     child: (addProductImageController.imagesWithColor[index].color != null && addProductImageController.imagesWithColor[index].image == null) ?
//                                                     GestureDetector(
//                                                       onTap: () async {
//                                                         addProductImageController.pickImage(false, false, false, index, update: _update);
//
//                                                       },
//                                                       child: Stack(children: [
//                                                         DottedBorder(
//                                                           options: RoundedRectDottedBorderOptions (
//                                                             dashPattern: const [4,5],
//                                                             color: Theme.of(context).hintColor,
//                                                             radius: const Radius.circular(15),
//                                                           ),
//                                                           child: ClipRRect(
//                                                                 borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
//                                                                 child: (_update) ? CustomImageWidget(image: addProductImageController.imagesWithColor[index].colorImage?.imageName?.path ?? "",
//                                                                     width: MediaQuery.of(context).size.width/2.3,
//                                                                     height: MediaQuery.of(context).size.width/2.3,
//                                                                     fit: BoxFit.cover):
//                                                                 Image.asset(Images.placeholderImage, height: MediaQuery.of(context).size.width/2.3,
//                                                                     width: MediaQuery.of(context).size.width/2.3, fit: BoxFit.cover),
//                                                             ),
//                                                         ),
//                                                         Positioned(bottom: 0, right: 0, top: 0, left: 0,
//                                                           child: Align(alignment: Alignment.center,
//                                                           child: Icon(Icons.camera_alt, color: Colors.black.withValues(alpha:.5), size: 40))
//                                                         ),
//
//                                                         Positioned(right: 5,top: 5,
//                                                           child: Container(width: 30,height: 30,
//                                                           decoration: BoxDecoration(color: Color(int.parse(colorString)),
//                                                               borderRadius: BorderRadius.circular(20)),
//                                                           child: Padding(padding: const EdgeInsets.all(8.0),
//                                                               child: Image.asset(Images.edit, color: iconColor,))))
//                                                       ],
//                                                       ),
//                                                     ) :
//
//                                                     Stack(children: [
//                                                       DottedBorder(
//                                                           options: RoundedRectDottedBorderOptions (
//                                                             dashPattern: const [4,5],
//                                                             color: Theme.of(context).hintColor,
//                                                             radius: const Radius.circular(15),
//                                                           ),
//                                                           child: Container(decoration: const BoxDecoration(color: Colors.white,
//                                                             borderRadius: BorderRadius.all(Radius.circular(20)),),
//                                                               child: ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(Dimensions.paddingSizeSmall)),
//                                                                   child: Image.file(File(addProductImageController.imagesWithColor[index].image!.path),
//                                                                       width: MediaQuery.of(context).size.width/2.3,
//                                                                       height: MediaQuery.of(context).size.width/2.3,
//                                                                       fit: BoxFit.cover)))),
//
//                                                       Positioned(top:5,right:5,
//                                                         child: InkWell(
//                                                           splashColor: Colors.transparent,
//                                                           onTap: (){
//                                                             addProductImageController.pickImage(false, false, false, index);
//                                                             // log("=update=>$_update");
//                                                             // resProvider.removeImage(index, true);
//                                                             // if(_update && resProvider.withColor[index].imageString != null &&  resProvider.withColor[index].imageString!.isNotEmpty){
//                                                             //   resProvider.deleteProductImage(_product!.id.toString(), resProvider.withColorKeys[index].toString(), resProvider.withColor[index].color.toString().replaceAll("#",''));
//                                                             // }
//                                                           },
//                                                           child: Container(width: 30,height: 30,
//                                                             decoration: BoxDecoration(
//                                                               color: Color(int.parse(colorString)),
//                                                               borderRadius: BorderRadius.circular(20)),
//                                                             child: Padding(padding: const EdgeInsets.all(8.0),
//                                                               child: Image.asset(Images.edit, color: iconColor))))
//                                                       ),
//
//                                                     ],
//                                                     ),
//                                                   );
//                                                 });
//                                           }
//                                         ),
//
//
//
//
//                                       if(_update)
//                                         Consumer<AddProductImageController>(
//                                           builder: (context, addProductImageController, _) {
//                                             return GridView.builder(
//                                                 gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                                                     childAspectRatio: 1,
//                                                     crossAxisCount: 2,
//                                                     crossAxisSpacing: 10,
//                                                     mainAxisSpacing: 10),
//                                                 shrinkWrap: true,
//                                                 physics: const NeverScrollableScrollPhysics(),
//                                                 itemCount: addProductImageController.imagesWithoutColor.length,
//                                                 itemBuilder: (BuildContext context, index){
//                                                   return Stack(children: [
//                                                     DottedBorder(
//                                                       options: RoundedRectDottedBorderOptions (
//                                                         dashPattern: const [4,5],
//                                                         color: Theme.of(context).hintColor,
//                                                         radius: const Radius.circular(15),
//                                                       ),
//                                                       child: Container(
//                                                         decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(20))),
//                                                         child: ClipRRect(
//                                                           borderRadius: const BorderRadius.all(Radius.circular(Dimensions.paddingSizeSmall)),
//                                                           child: CustomImageWidget(
//                                                             image: addProductImageController.imagesWithoutColor[index],
//                                                             width: MediaQuery.of(context).size.width/2.3,
//                                                             height: MediaQuery.of(context).size.width/2.3,
//                                                             fit: BoxFit.cover,
//                                                           ),
//                                                         ),
//                                                       ),
//                                                     ),
//
//                                                     Positioned(top: 5, right : 5, child: InkWell(
//                                                       splashColor: Colors.transparent,
//                                                       onTap : () => addProductImageController.deleteProductImage(
//                                                         '${_product?.id}',
//                                                         _getFilenameFromFullImagePath(addProductImageController.imagesWithoutColor[index]),
//                                                         null,
//                                                       ),
//                                                       child: Container(
//                                                         decoration: BoxDecoration(
//                                                           color: Colors.white,
//                                                           boxShadow: [BoxShadow(
//                                                             color: Theme.of(context).hintColor.withValues(alpha:.25),
//                                                             blurRadius: 1,
//                                                             spreadRadius: 1,
//                                                             offset: const Offset(0,0),
//                                                           )],
//                                                           borderRadius: const BorderRadius.all(Radius.circular(Dimensions.paddingSizeDefault)),
//                                                         ),
//                                                         child: const Padding(
//                                                           padding: EdgeInsets.all(4.0),
//                                                           child: Icon(Icons.delete_forever_rounded,color: Colors.red,size: 25,),
//                                                         ),
//                                                       ),
//                                                     )),
//                                                   ]);
//                                                 });
//                                           }
//                                         ),
//
//
//                                       (_update && addProductImageController.imagesWithoutColor.isNotEmpty) ? const SizedBox(height: Dimensions.paddingSizeSmall) : const SizedBox(),
//
//                                       Consumer<AddProductImageController>(
//                                         builder: (context, addProductImageController, child) {
//                                           return GridView.builder(
//                                               gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                                                 childAspectRatio: 1,
//                                                 crossAxisCount: 2,
//                                                 crossAxisSpacing: 10,
//                                                 mainAxisSpacing: 10,
//                                               ),
//                                               shrinkWrap: true,
//                                               physics: const NeverScrollableScrollPhysics(),
//                                               itemCount: addProductImageController.withoutColor.length + 1,
//                                               itemBuilder: (BuildContext context, index){
//                                                 return index == addProductImageController.withoutColor.length ?
//                                                 GestureDetector(
//                                                   onTap: ()=> addProductImageController.pickImage(false, false, false, null),
//                                                   child: Stack(children: [
//                                                     DottedBorder(
//                                                       options: RoundedRectDottedBorderOptions (
//                                                         dashPattern: const [4,5],
//                                                         color: Theme.of(context).hintColor,
//                                                         radius: const Radius.circular(15),
//                                                       ),
//                                                       child: ClipRRect(
//                                                         borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
//                                                         child:  Image.asset(Images.placeholderImage, height: MediaQuery.of(context).size.width/2.3,
//                                                             width: MediaQuery.of(context).size.width/2.3, fit: BoxFit.cover, color: Theme.of(context).highlightColor,),
//                                                       ),
//                                                     ),
//                                                     Positioned(bottom: 0, right: 0, top: 0, left: 0,
//                                                       child: Align(
//                                                         alignment: Alignment.center,
//                                                         child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//                                                           Image.asset(Images.uploadImageIcon, width: 40,),
//
//                                                           Text(getTranslated('upload_file', context)!, style: robotoRegular.copyWith(color: Theme.of(context).primaryColor.withValues(alpha: .7)),)
//                                                         ],),
//                                                       ),
//                                                     ),
//                                                   ],
//                                                   ),
//                                                 ) :
//                                                 Stack(children: [
//                                                   DottedBorder(
//                                                     options: RoundedRectDottedBorderOptions (
//                                                       dashPattern: const [4,5],
//                                                       color: Theme.of(context).hintColor,
//                                                       radius: const Radius.circular(15),
//                                                     ),
//                                                     child: Container(
//                                                       decoration: const BoxDecoration(color: Colors.white,
//                                                         borderRadius: BorderRadius.all(Radius.circular(20)),),
//                                                       child: ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(Dimensions.paddingSizeSmall)),
//                                                         child: Image.file(File(addProductImageController.withoutColor[index].image!.path),
//                                                           width: MediaQuery.of(context).size.width/2.3,
//                                                           height: MediaQuery.of(context).size.width/2.3,
//                                                           fit: BoxFit.cover,),) ,),
//                                                   ),
//
//                                                   Positioned(top: 5, right : 5,
//                                                     child: InkWell(
//                                                       splashColor: Colors.transparent,
//                                                       onTap :() => addProductImageController.removeImage(index, false),
//                                                       child: Container(decoration: BoxDecoration(
//                                                           color: Colors.white,
//                                                           boxShadow: [BoxShadow(color: Theme.of(context).hintColor.withValues(alpha:.25), blurRadius: 1,spreadRadius: 1,offset: const Offset(0,0))],
//                                                           borderRadius: const BorderRadius.all(Radius.circular(Dimensions.paddingSizeDefault))),
//                                                           child: const Padding(
//                                                             padding: EdgeInsets.all(4.0),
//                                                             child: Icon(Icons.delete_forever_rounded,color: Colors.red,size: 25,),)),
//                                                     ),
//                                                   ),
//                                                 ],
//                                                 );
//                                               });
//                                         }
//                                       ),
//
//
//                                       const SizedBox(height: 25),
//                                     ],),
//                                   )
//                                 ],
//                             )
