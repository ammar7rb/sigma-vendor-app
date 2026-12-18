import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/tax_vat_model.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_media_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/add_auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/services/add_auction_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/auction/widgets/auction_product_video_widget.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/helper/api_checker.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/main.dart';

class AddAuctionProductController extends ChangeNotifier {
  final AddAuctionProductServiceInterface addAuctionProductServiceInterface;

  AddAuctionProductController({required this.addAuctionProductServiceInterface});

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // SEO fields kept in controller for reliable access from parent view
  String? seoMetaIndex;
  String? seoMetaNoFollow; // 'nofollow' or '0'
  String? seoMetaNoImageIndex; // '1' or '0'
  String? seoMetaNoArchive; // '1' or '0'
  String? seoMetaNoSnippet; // '1' or '0'
  String? seoMetaMaxSnippet; // '1' or '0'
  String? seoMetaMaxSnippetValue;
  String? seoMetaMaxVideoPreview; // '1' or '0'
  String? seoMetaMaxVideoPreviewValue;
  String? seoMetaMaxImagePreview; // '1' or '0'
  String? seoMetaMaxImagePreviewValue;
  String? seoMetaImage;
  String? seoMetaTitle;
  String? seoMetaDescription;

  void updateSeoFields({
    String? metaTitle,
    String? metaDescription,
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
  }){
    seoMetaTitle = metaTitle ?? seoMetaTitle;
    seoMetaDescription = metaDescription ?? seoMetaDescription;
    seoMetaIndex = metaIndex ?? seoMetaIndex;
    seoMetaNoFollow = metaNoFollow ?? seoMetaNoFollow;
    seoMetaNoImageIndex = metaNoImageIndex ?? seoMetaNoImageIndex;
    seoMetaNoArchive = metaNoArchive ?? seoMetaNoArchive;
    seoMetaNoSnippet = metaNoSnippet ?? seoMetaNoSnippet;
    seoMetaMaxSnippet = metaMaxSnippet ?? seoMetaMaxSnippet;
    seoMetaMaxSnippetValue = metaMaxSnippetValue ?? seoMetaMaxSnippetValue;
    seoMetaMaxVideoPreview = metaMaxVideoPreview ?? seoMetaMaxVideoPreview;
    seoMetaMaxVideoPreviewValue = metaMaxVideoPreviewValue ?? seoMetaMaxVideoPreviewValue;
    seoMetaMaxImagePreview = metaMaxImagePreview ?? seoMetaMaxImagePreview;
    seoMetaMaxImagePreviewValue = metaMaxImagePreviewValue ?? seoMetaMaxImagePreviewValue;
    seoMetaImage = metaImage ?? seoMetaImage;
    // Debug log to verify updates at runtime
    if (metaIndex != null || metaNoFollow != null || metaMaxSnippetValue != null) {
      // This helps when debugging why values might not be present at submit time
      debugPrint('updateSeoFields: metaIndex=$seoMetaIndex metaNoFollow=$seoMetaNoFollow metaMaxSnippet=$seoMetaMaxSnippet metaMaxSnippetValue=$seoMetaMaxSnippetValue metaMaxVideoPreview=$seoMetaMaxVideoPreview metaMaxVideoPreviewValue=$seoMetaMaxVideoPreviewValue metaMaxImagePreview=$seoMetaMaxImagePreview metaMaxImagePreviewValue=$seoMetaMaxImagePreviewValue');
    }
    notifyListeners();
  }

  bool validateGeneralInfo(
      BuildContext context, {
        required List<TextEditingController> nameController,
        required List<TextEditingController> descriptionController,
        required String? selectedProductType,
        required String? selectedCategory,
        required String? selectedBrand,
        required String? selectedItemCondition,
        required TextEditingController shippingFeeController,
        required TextEditingController returnPolicyController,
        required XFile? thumbnailFile,
        required List<dynamic> additionalImages,
        required AuctionProduct? auctionProduct,
        required TextEditingController videoLinkController,
        VideoUploadType videoUploadType = VideoUploadType.link,
      }) {
    if (nameController.isNotEmpty && nameController[0].text.isEmpty) {
      return _showWarning(context, 'please_enter_product_name');
    }
    if (descriptionController.isNotEmpty && descriptionController[0].text.isEmpty) {
      return _showWarning(context, 'please_input_all_des');
    }
    if (!_isNonEmpty(selectedProductType)) {
      return _showWarning(context, 'please_select_product_type');
    }
    if (!_isNonEmpty(selectedCategory)) {
      return _showWarning(context, 'select_a_category');
    }
    if (!_isNonEmpty(selectedBrand)) {
      return _showWarning(context, 'please_select_brand');
    }
    if (!_isNonEmpty(selectedItemCondition)) {
      return _showWarning(context, 'please_select_item_condition');
    }
    if (shippingFeeController.text.trim().isEmpty) {
      return _showWarning(context, 'enter_shipping_cost');
    }
    if (returnPolicyController.text.trim().isEmpty) {
      return _showWarning(context, 'please_enter_return_policy');
    }
    if (!_hasThumbnail(thumbnailFile, auctionProduct)) {
      return _showWarning(context, 'upload_thumbnail_image');
    }
    if (!_hasAdditionalImages(additionalImages, auctionProduct)) {
      return _showWarning(context, 'upload_product_image');
    }
    if (!_isValidVideoLink(videoLinkController, videoUploadType)) {
      return _showWarning(context, 'provide_embedded_link');
    }
    return true;
  }

  bool validateAuctionInfo(
      BuildContext context, {
        required TextEditingController startPriceController,
        required TextEditingController minimumIncrementController,
        required TextEditingController maximumDecrementController,
        required List<TaxVatModel>? selectedVatTaxRate,
        required DateTime? startTime,
        required DateTime? endTime,
      }) {
    if (!_validatePositiveNumber(context, startPriceController, 'please_enter_start_price', 'please_enter_valid_start_price')) {
      return false;
    }
    if (!_validatePositiveNumber(context, minimumIncrementController, 'please_enter_minimum_increment', 'please_enter_valid_minimum_increment')) {
      return false;
    }
    if (!_validatePositiveNumber(context, maximumDecrementController, 'please_enter_maximum_decrement', 'please_enter_valid_maximum_decrement')) {
      return false;
    }
    if (selectedVatTaxRate == null || selectedVatTaxRate.isEmpty) {
      return _showWarning(context, 'please_add_your_product_tax');
    }
    if (startTime == null) {
      return _showWarning(context, 'please_select_start_time');
    }
    if (endTime == null) {
      return _showWarning(context, 'please_select_end_time');
    }
    if (!endTime.isAfter(startTime)) {
      return _showWarning(context, 'end_time_must_be_after_start_time');
    }
    if (startTime.isBefore(DateTime.now())) {
      return _showWarning(context, 'start_time_must_be_in_future');
    }
    return true;
  }

  bool validateSeoInfo(
      BuildContext context, {
        required TextEditingController metaTitleController,
        required TextEditingController metaDescriptionController,
      }) {
    if (metaTitleController.text.trim().isEmpty) {
      return _showWarning(context, 'please_enter_meta_title');
    }
    if (metaDescriptionController.text.trim().isEmpty) {
      return _showWarning(context, 'please_enter_meta_description');
    }
    return true;
  }


  /// Submit auction product to the API
  Future<ApiResponse?> addAuctionProduct(
     BuildContext context, {
     required List<TextEditingController> nameController,
     required List<TextEditingController> descriptionController,
     required String? selectedCategory,
     required String? selectedBrand,
     required String? selectedProductType,
     required TextEditingController shippingFeeController,
     required TextEditingController returnPolicyController,
     required TextEditingController videoLinkController,
     VideoUploadType videoUploadType = VideoUploadType.link,
     required TextEditingController startPriceController,
     required TextEditingController minimumIncrementController,
     required TextEditingController maximumDecrementController,
     required String? selectedItemCondition,
     required List<TaxVatModel>? selectedVatTax,
     required DateTime? startTime,
     required DateTime? endTime,
     required TextEditingController metaTitleController,
     required TextEditingController metaDescriptionController,
     required List<String> languageList,

    // New SEO fields: optional strings matching repository expectations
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
    bool update = false,
    int? auctionId,
    String? currentCurrencyCode,
    String? tags,
    bool isRelaunch = false,
   }) async {
    _isLoading = true;
    notifyListeners();

    final mediaController = Provider.of<AddAuctionProductMediaController>(context, listen: false);
    final _AuctionSubmission? submission = _buildSubmission(
      context, mediaController: mediaController,
      nameController: nameController, descriptionController: descriptionController,
      languageList: languageList, selectedCategory: selectedCategory,
      selectedBrand: selectedBrand, selectedProductType: selectedProductType,
      selectedItemCondition: selectedItemCondition,
      shippingFeeController: shippingFeeController, returnPolicyController: returnPolicyController,
      videoLinkController: videoLinkController, videoUploadType: videoUploadType,
      startPriceController: startPriceController,
      minimumIncrementController: minimumIncrementController,
      maximumDecrementController: maximumDecrementController,
      selectedVatTax: selectedVatTax, startTime: startTime, endTime: endTime,
      metaTitleController: metaTitleController, metaDescriptionController: metaDescriptionController,
      update: update, auctionId: auctionId,
      metaIndex: metaIndex, metaNoFollow: metaNoFollow,
      metaNoImageIndex: metaNoImageIndex, metaNoArchive: metaNoArchive,
      metaNoSnippet: metaNoSnippet, metaMaxSnippet: metaMaxSnippet,
      metaMaxSnippetValue: metaMaxSnippetValue,
      metaMaxVideoPreview: metaMaxVideoPreview, metaMaxVideoPreviewValue: metaMaxVideoPreviewValue,
      metaMaxImagePreview: metaMaxImagePreview, metaMaxImagePreviewValue: metaMaxImagePreviewValue,
      metaImage: metaImage, currentCurrencyCode: currentCurrencyCode, tags: tags,
      isRelaunch: isRelaunch,
    );
    if (submission == null) {
      _finishLoading();
      return null;
    }
    return _trySubmitAuctionRequest(
      submission,
      isRelaunch: isRelaunch,
      mediaController: mediaController,
    );
  }

  bool _showWarning(BuildContext context, String messageKey) {
    showCustomSnackBarWidget(getTranslated(messageKey, context), context, sanckBarType: SnackBarType.warning);
    return false;
  }

  bool _isNonEmpty(String? value) => value != null && value.isNotEmpty;

  String? _nonEmptyTrimmedOrNull(String? value) {
    final String trimmed = value?.trim() ?? '';
    return trimmed.isNotEmpty ? trimmed : null;
  }

  double? _parsePrice(TextEditingController controller) =>
      double.tryParse(controller.text.trim());

  bool _validatePositiveNumber(
      BuildContext context, TextEditingController controller, String emptyKey, String invalidKey) {
    if (controller.text.trim().isEmpty) {
      return _showWarning(context, emptyKey);
    }
    final double? value = double.tryParse(controller.text.trim());
    if (value == null || value <= 0) {
      return _showWarning(context, invalidKey);
    }
    return true;
  }

  bool _hasThumbnail(XFile? thumbnailFile, AuctionProduct? auctionProduct) {
    if (thumbnailFile != null) return true;
    if (auctionProduct == null) return false;
    return auctionProduct.thumbnailFullUrl?.path?.trim().isNotEmpty ?? false;
  }

  bool _hasAdditionalImages(List<dynamic> additionalImages, AuctionProduct? auctionProduct) {
    if (additionalImages.isNotEmpty) return true;
    if (auctionProduct == null) return false;
    return auctionProduct.additionalImageFullUrls
            ?.any((image) => image.path?.trim().isNotEmpty ?? false) ??
        false;
  }

  bool _isValidVideoLink(TextEditingController videoLinkController, VideoUploadType videoUploadType) {
    if (videoUploadType != VideoUploadType.link) return true;
    final String videoLink = videoLinkController.text.trim();
    return videoLink.isEmpty || videoLink.contains('youtube.com/embed/');
  }

  String? _missingCreateMediaKey(XFile? thumbnail, List<XFile> images) {
    if (thumbnail == null) return 'upload_thumbnail_image';
    if (images.isEmpty) return 'upload_product_image';
    return null;
  }

  int _resolveCategoryId(CategoryController categoryController, String? selectedCategory) {
    if (selectedCategory == null || categoryController.categoryList == null) return 0;
    final matched = categoryController.categoryList!.where((c) => c.name == selectedCategory).firstOrNull;
    return matched?.id ?? 0;
  }

  int? _resolveBrandId(ProductController productController, String? selectedBrand) {
    if (selectedBrand == null || productController.brandList == null) return null;
    final matched = productController.brandList!.where((b) => b.name == selectedBrand).firstOrNull;
    return matched?.id;
  }

  AddAuctionProductModel _buildAuctionModel({
    required List<TextEditingController> nameController,
    required List<TextEditingController> descriptionController,
    required List<String> languageList,
    required TextEditingController videoLinkController,
    required VideoUploadType videoUploadType,
  }) {
    final List<String> titleList = [];
    final List<String> descriptionList = [];
    for (final TextEditingController textEditingController in nameController) {
      titleList.add(textEditingController.text.trim());
    }
    for (final description in descriptionController) {
      descriptionList.add(description.text.trim());
    }
    final String selectedVideoType = videoUploadType == VideoUploadType.link ? 'youtube_link' : 'custom_video';
    final String videoText = videoLinkController.text.trim();
    return AddAuctionProductModel(
      titleList: titleList,
      descriptionList: descriptionList,
      languageList: languageList,
      videoUrl: videoText.isNotEmpty ? videoText : null,
      videoType: selectedVideoType,
    );
  }

  ({String startTime, String endTime, int duration}) _formatAuctionTimeline(DateTime? startTime, DateTime? endTime) {
    final DateFormat formatter = DateFormat('yyyy-MM-dd HH:mm:ss');
    final String start = formatter.format(startTime!);
    final String end = formatter.format(endTime!);
    final int days = endTime.difference(startTime).inDays;
    return (startTime: start, endTime: end, duration: days > 0 ? days : 1);
  }

  List<int>? _collectTaxIds(List<TaxVatModel>? selectedVatTax) {
    if (selectedVatTax == null || selectedVatTax.isEmpty) return null;
    final List<int> taxIds = [];
    for (final tax in selectedVatTax) {
      if (tax.id != null) {
        taxIds.add(tax.id!);
      }
    }
    return taxIds;
  }

  String? _resolveYoutubeVideo(
      String? videoType, TextEditingController videoLinkController, bool isUpdateRequest) {
    final String link = videoLinkController.text.trim();
    if ((videoType == 'youtube_link' || isUpdateRequest) && link.isNotEmpty) {
      return link;
    }
    return null;
  }

  XFile? _resolveCustomerVideo(String? videoType, AddAuctionProductMediaController mediaController) {
    if (videoType == 'custom_video' && mediaController.pickedMediaFile != null) {
      return mediaController.pickedMediaFile!.file;
    }
    return null;
  }

  _AuctionMedia? _resolveCreateMedia(
    BuildContext context, {
    required AddAuctionProductMediaController mediaController,
    required String? videoType,
    required TextEditingController videoLinkController,
    required bool update,
    required int? auctionId,
    required String? metaImage,
  }) {
    final XFile? thumbnail = mediaController.thumbnailFile;
    final List<XFile> images = mediaController.productImages;
    final bool isUpdateRequest = update || auctionId != null;
    if (!isUpdateRequest) {
      final String? missingMediaKey = _missingCreateMediaKey(thumbnail, images);
      if (missingMediaKey != null) {
        showCustomSnackBarWidget(getTranslated(missingMediaKey, context), context, sanckBarType: SnackBarType.warning);
        return null;
      }
    }
    return _AuctionMedia(
      thumbnail: thumbnail,
      images: images.isNotEmpty ? images : null,
      youtubeVideo: _resolveYoutubeVideo(videoType, videoLinkController, isUpdateRequest),
      customerVideo: _resolveCustomerVideo(videoType, mediaController),
      metaImageFile: mediaController.metaImageFile,
      metaImage: mediaController.metaImageFile?.path ?? metaImage,
      isUpdateRequest: isUpdateRequest,
      retainedImages: isUpdateRequest ? mediaController.retainedImageNames : null,
    );
  }

  _AuctionSubmission? _buildSubmission(
    BuildContext context, {
    required AddAuctionProductMediaController mediaController,
    required List<TextEditingController> nameController,
    required List<TextEditingController> descriptionController,
    required List<String> languageList,
    required String? selectedCategory,
    required String? selectedBrand,
    required String? selectedProductType,
    required String? selectedItemCondition,
    required TextEditingController shippingFeeController,
    required TextEditingController returnPolicyController,
    required TextEditingController videoLinkController,
    VideoUploadType videoUploadType = VideoUploadType.link,
    required TextEditingController startPriceController,
    required TextEditingController minimumIncrementController,
    required TextEditingController maximumDecrementController,
    required List<TaxVatModel>? selectedVatTax,
    required DateTime? startTime,
    required DateTime? endTime,
    required TextEditingController metaTitleController,
    required TextEditingController metaDescriptionController,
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
    bool update = false,
    int? auctionId,
    String? currentCurrencyCode,
    String? tags,
    bool isRelaunch = false,
  }) {
    final _AuctionCore? core = _buildAuctionCore(
      context,
      mediaController: mediaController,
      nameController: nameController, descriptionController: descriptionController,
      languageList: languageList, videoLinkController: videoLinkController,
      videoUploadType: videoUploadType,
      selectedCategory: selectedCategory, selectedBrand: selectedBrand,
      selectedProductType: selectedProductType, selectedItemCondition: selectedItemCondition,
      shippingFeeController: shippingFeeController, returnPolicyController: returnPolicyController,
      startPriceController: startPriceController,
      minimumIncrementController: minimumIncrementController,
      maximumDecrementController: maximumDecrementController,
      selectedVatTax: selectedVatTax, startTime: startTime, endTime: endTime,
      metaTitleController: metaTitleController, metaDescriptionController: metaDescriptionController,
      update: update, auctionId: auctionId, metaImage: metaImage,
    );
    if (core == null) return null;
    return _AuctionSubmission(
      core: core,
      metaIndex: metaIndex, metaNoFollow: metaNoFollow,
      metaNoImageIndex: metaNoImageIndex, metaNoArchive: metaNoArchive,
      metaNoSnippet: metaNoSnippet, metaMaxSnippet: metaMaxSnippet,
      metaMaxSnippetValue: metaMaxSnippetValue,
      metaMaxVideoPreview: metaMaxVideoPreview, metaMaxVideoPreviewValue: metaMaxVideoPreviewValue,
      metaMaxImagePreview: metaMaxImagePreview, metaMaxImagePreviewValue: metaMaxImagePreviewValue,
      currentCurrencyCode: currentCurrencyCode, tags: tags, isRelaunch: isRelaunch,
    );
  }

  _AuctionCore? _buildAuctionCore(
    BuildContext context, {
    required AddAuctionProductMediaController mediaController,
    required List<TextEditingController> nameController,
    required List<TextEditingController> descriptionController,
    required List<String> languageList,
    required String? selectedCategory,
    required String? selectedBrand,
    required String? selectedProductType,
    required String? selectedItemCondition,
    required TextEditingController shippingFeeController,
    required TextEditingController returnPolicyController,
    required TextEditingController videoLinkController,
    VideoUploadType videoUploadType = VideoUploadType.link,
    required TextEditingController startPriceController,
    required TextEditingController minimumIncrementController,
    required TextEditingController maximumDecrementController,
    required List<TaxVatModel>? selectedVatTax,
    required DateTime? startTime,
    required DateTime? endTime,
    required TextEditingController metaTitleController,
    required TextEditingController metaDescriptionController,
    required bool update,
    required int? auctionId,
    required String? metaImage,
  }) {
    final AddAuctionProductModel model = _buildAuctionModel(
      nameController: nameController, descriptionController: descriptionController,
      languageList: languageList, videoLinkController: videoLinkController,
      videoUploadType: videoUploadType,
    );
    final CategoryController categoryController = Provider.of<CategoryController>(context, listen: false);
    final ProductController productController = Provider.of<ProductController>(context, listen: false);
    final _AuctionMedia? media = _resolveCreateMedia(
      context, mediaController: mediaController,
      videoType: model.videoType, videoLinkController: videoLinkController,
      update: update, auctionId: auctionId, metaImage: metaImage,
    );
    if (media == null) return null;
    final timeline = _formatAuctionTimeline(startTime, endTime);
    return _AuctionCore(
      model: model,
      categoryId: _resolveCategoryId(categoryController, selectedCategory),
      brandId: _resolveBrandId(productController, selectedBrand),
      productType: selectedProductType?.toLowerCase() ?? 'physical',
      itemCondition: _nonEmptyTrimmedOrNull(selectedItemCondition) ?? '',
      startingPrice: _parsePrice(startPriceController) ?? 0,
      minimumIncrementAmount: _parsePrice(minimumIncrementController) ?? 0,
      maximumDecrementAmount: _parsePrice(maximumDecrementController) ?? 0,
      startTime: timeline.startTime, endTime: timeline.endTime, duration: timeline.duration,
      shippingFee: _parsePrice(shippingFeeController) ?? 0,
      returnPolicy: returnPolicyController.text.trim(),
      thumbnail: media.thumbnail, images: media.images,
      videoType: model.videoType, youtubeVideo: media.youtubeVideo,
      customerVideo: media.customerVideo, taxIds: _collectTaxIds(selectedVatTax),
      metaTitle: _nonEmptyTrimmedOrNull(metaTitleController.text),
      metaDescription: _nonEmptyTrimmedOrNull(metaDescriptionController.text),
      metaImageFile: media.metaImageFile, metaImage: media.metaImage,
      isUpdateRequest: media.isUpdateRequest, retainedImages: media.retainedImages,
      update: update, auctionId: auctionId,
    );
  }

  Future<ApiResponse?> _trySubmitAuctionRequest(
    _AuctionSubmission submission, {
    required bool isRelaunch,
    required AddAuctionProductMediaController mediaController,
  }) async {
    ApiResponse? response;
    try {
      response = await _sendAddAuctionRequest(submission);
      await _handleAddAuctionResponse(
        response,
        isRelaunch: isRelaunch,
        mediaController: mediaController,
      );
    } catch (e) {
      _showAddAuctionFailure();
    }
    return response;
  }

  Future<dynamic> _sendAddAuctionRequest(_AuctionSubmission submission) {
    final _AuctionCore c = submission.core;
    return addAuctionProductServiceInterface.addAuctionProduct(
      addAuctionProduct: c.model,
      categoryId: c.categoryId, brandId: c.brandId,
      productType: c.productType, itemCondition: c.itemCondition,
      entryFee: 0,
      startingPrice: c.startingPrice,
      minimumIncrementAmount: c.minimumIncrementAmount,
      maximumDecrementAmount: c.maximumDecrementAmount,
      startTime: c.startTime, endTime: c.endTime, duration: c.duration,
      status: 1,
      shippingFee: c.shippingFee, returnPolicy: c.returnPolicy,
      thumbnail: c.thumbnail, images: c.images,
      videoType: c.videoType, youtubeVideo: c.youtubeVideo,
      customerVideo: c.customerVideo, taxIds: c.taxIds,
      metaTitle: c.metaTitle, metaDescription: c.metaDescription,
      metaIndex: submission.metaIndex, metaNoFollow: submission.metaNoFollow,
      metaNoImageIndex: submission.metaNoImageIndex, metaNoArchive: submission.metaNoArchive,
      metaNoSnippet: submission.metaNoSnippet, metaMaxSnippet: submission.metaMaxSnippet,
      metaMaxSnippetValue: submission.metaMaxSnippetValue,
      metaMaxVideoPreview: submission.metaMaxVideoPreview,
      metaMaxVideoPreviewValue: submission.metaMaxVideoPreviewValue,
      metaMaxImagePreview: submission.metaMaxImagePreview,
      metaMaxImagePreviewValue: submission.metaMaxImagePreviewValue,
      metaImageFile: c.metaImageFile, metaImage: c.metaImage,
      update: c.update, auctionId: c.auctionId,
      retainedImages: c.retainedImages,
      currentCurrencyCode: submission.currentCurrencyCode,
      tags: submission.tags,
      isRelaunch: submission.isRelaunch,
    );
  }

  Future<void> _handleAddAuctionResponse(
    ApiResponse? response, {
    required bool isRelaunch,
    required AddAuctionProductMediaController mediaController,
  }) async {
    if (response?.response != null && response!.response!.statusCode == 200) {
      dynamic responseData = response.response?.data;
      if (responseData is Map && responseData.containsKey('errors')) {
        final errors = responseData['errors'];
        if (errors != null && errors is! List) {
          _showAddAuctionFailure();
          return;
        }
        if (errors is List && errors.isNotEmpty) {
          final first = errors.first;
          if (first is! Map) {
            _showAddAuctionFailure();
            return;
          }
          final errorMessage = first['message']?.toString() ?? 'Error occurred';
          _finishLoading();
          showCustomSnackBarWidget(errorMessage, Get.context!, isError: true, sanckBarType: SnackBarType.error);
          return;
        }
      }
      _finishLoading();
      mediaController.reset();
      showCustomSnackBarWidget(
        getTranslated(isRelaunch ? 'auction_relaunched_successfully' : 'product_added_successfully', Get.context!),
        Get.context!,
        isError: false,
      );
    } else {
      _finishLoading();
      ApiChecker.checkApi(response!);
    }
  }

  void _finishLoading() {
    _isLoading = false;
    notifyListeners();
  }

  void _showAddAuctionFailure() {
    _finishLoading();
    showCustomSnackBarWidget(getTranslated('product_add_failed', Get.context!), Get.context!, sanckBarType: SnackBarType.error);
  }
}

class _AuctionMedia {
  const _AuctionMedia({
    required this.thumbnail,
    required this.images,
    required this.youtubeVideo,
    required this.customerVideo,
    required this.metaImageFile,
    required this.metaImage,
    required this.isUpdateRequest,
    required this.retainedImages,
  });

  final XFile? thumbnail;
  final List<XFile>? images;
  final String? youtubeVideo;
  final XFile? customerVideo;
  final XFile? metaImageFile;
  final String? metaImage;
  final bool isUpdateRequest;
  final List<String>? retainedImages;
}

class _AuctionCore {
  const _AuctionCore({
    required this.model,
    required this.categoryId,
    required this.brandId,
    required this.productType,
    required this.itemCondition,
    required this.startingPrice,
    required this.minimumIncrementAmount,
    required this.maximumDecrementAmount,
    required this.startTime,
    required this.endTime,
    required this.duration,
    required this.shippingFee,
    required this.returnPolicy,
    required this.thumbnail,
    required this.images,
    required this.videoType,
    required this.youtubeVideo,
    required this.customerVideo,
    required this.taxIds,
    required this.metaTitle,
    required this.metaDescription,
    required this.metaImageFile,
    required this.metaImage,
    required this.isUpdateRequest,
    required this.retainedImages,
    required this.update,
    required this.auctionId,
  });

  final AddAuctionProductModel model;
  final int categoryId;
  final int? brandId;
  final String productType;
  final String itemCondition;
  final double startingPrice;
  final double minimumIncrementAmount;
  final double maximumDecrementAmount;
  final String startTime;
  final String endTime;
  final int duration;
  final double shippingFee;
  final String returnPolicy;
  final XFile? thumbnail;
  final List<XFile>? images;
  final String? videoType;
  final String? youtubeVideo;
  final XFile? customerVideo;
  final List<int>? taxIds;
  final String? metaTitle;
  final String? metaDescription;
  final XFile? metaImageFile;
  final String? metaImage;
  final bool isUpdateRequest;
  final List<String>? retainedImages;
  final bool update;
  final int? auctionId;
}

class _AuctionSubmission {
  const _AuctionSubmission({
    required this.core,
    this.metaIndex,
    this.metaNoFollow,
    this.metaNoImageIndex,
    this.metaNoArchive,
    this.metaNoSnippet,
    this.metaMaxSnippet,
    this.metaMaxSnippetValue,
    this.metaMaxVideoPreview,
    this.metaMaxVideoPreviewValue,
    this.metaMaxImagePreview,
    this.metaMaxImagePreviewValue,
    this.currentCurrencyCode,
    this.tags,
    this.isRelaunch = false,
  });

  final _AuctionCore core;
  final String? metaIndex;
  final String? metaNoFollow;
  final String? metaNoImageIndex;
  final String? metaNoArchive;
  final String? metaNoSnippet;
  final String? metaMaxSnippet;
  final String? metaMaxSnippetValue;
  final String? metaMaxVideoPreview;
  final String? metaMaxVideoPreviewValue;
  final String? metaMaxImagePreview;
  final String? metaMaxImagePreviewValue;
  final String? currentCurrencyCode;
  final String? tags;
  final bool isRelaunch;
}
