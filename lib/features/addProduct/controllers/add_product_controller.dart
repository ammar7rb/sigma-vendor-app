import 'package:sixvalley_vendor_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_tax_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/digital_product_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/add_product_model.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/attribute_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/product_image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/variant_type_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/ai/controllers/ai_controller.dart';
import 'package:sixvalley_vendor_app/features/ai/domain/models/ai_meta_seo_model.dart';
import 'package:sixvalley_vendor_app/features/ai/domain/models/genara_setup_model.dart';
import 'package:sixvalley_vendor_app/features/auth/controllers/auth_controller.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/category_controller.dart';
import 'package:sixvalley_vendor_app/features/restock/controllers/restock_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/edt_product_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/helper/api_checker.dart';
import 'package:sixvalley_vendor_app/helper/product_helper.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/main.dart';
import 'package:sixvalley_vendor_app/features/product/controllers/product_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';

enum EditProductLoadState { idle, loading, success, failure }

class AddProductController extends ChangeNotifier {
  final AddProductServiceInterface shopServiceInterface;

  AddProductController({required this.shopServiceInterface});

  final int _totalQuantity = 0;
  int get totalQuantity => _totalQuantity;
  String? _unitValue;
  String? get unitValue => _unitValue;
  int _discountTypeIndex = 0;
  int _taxTypeIndex = -1;
  String _imagePreviewSelectedType = 'large';
  int _unitIndex = 0;

  MetaSeoInfo? _metaSeoInfo = MetaSeoInfo();
  final TextEditingController maxSnippetController =
      TextEditingController(text: '-1');
  final TextEditingController maxImagePreviewController =
      TextEditingController(text: '-1');

  int get unitIndex => _unitIndex;
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isAttributeActive = false;
  bool get isAttributeActive => _isAttributeActive;

  EditProductModel? _editProduct;
  EditProductModel? get editProduct => _editProduct;
  EditProductLoadState _editProductState = EditProductLoadState.idle;
  EditProductLoadState get editProductState => _editProductState;
  String? _editProductError;
  String? get editProductError => _editProductError;
  int _editProductRequestSerial = 0;
  Object? _editProductOwner;
  bool _disposed = false;

  void invalidatePendingEditProductRequest({Object? owner}) {
    if (owner != null &&
        _editProductOwner != null &&
        _editProductOwner != owner) {
      return;
    }
    _editProductRequestSerial++;
    _editProductOwner = null;
    _editProduct = null;
    _editProductState = EditProductLoadState.idle;
    _editProductError = null;
  }
  int get discountTypeIndex => _discountTypeIndex;
  int get taxTypeIndex => _taxTypeIndex;
  String get imagePreviewSelectedType => _imagePreviewSelectedType;

  bool _isMultiply = false;
  bool get isMultiply => _isMultiply;

  final picker = ImagePicker();
  List<TextEditingController> _titleControllerList = [];
  List<TextEditingController> _descriptionControllerList = [];

  List<TextEditingController> get titleControllerList => _titleControllerList;
  List<TextEditingController> get descriptionControllerList =>
      _descriptionControllerList;
  final TextEditingController _productCode = TextEditingController();
  TextEditingController get productCode => _productCode;
  List<FocusNode>? _titleNode;
  List<FocusNode>? _descriptionNode;
  List<FocusNode>? get titleNode => _titleNode;
  List<FocusNode>? get descriptionNode => _descriptionNode;
  int _productTypeIndex = 0;
  int get productTypeIndex => _productTypeIndex;

  int _totalVariantQuantity = 0;
  int get totalVariantQuantity => _totalVariantQuantity;

  List<Map<String, dynamic>>? productReturnImage = [];
  final int _variationTotalQuantity = 0;
  int get variationTotalQuantity => _variationTotalQuantity;
  final bool _isCategoryLoading = false;
  bool get isCategoryLoading => _isCategoryLoading;
  int? _selectedPageIndex = 0;
  int? get selectedPageIndex => _selectedPageIndex;

  MetaSeoInfo? get metaSeoInfo => _metaSeoInfo;

  List<String> pages = ['general_info', 'variation_setup', 'product_seo'];
  List<String> imagePreviewType = ['large', 'medium', 'small'];

  TextEditingController unitPriceController = TextEditingController();
  TextEditingController discountController = TextEditingController();
  TextEditingController shippingCostController = TextEditingController();
  TextEditingController minimumOrderQuantityController =
      TextEditingController();
  TextEditingController youtubeLinkController = TextEditingController();
  final TextEditingController piecesPerUnitController = TextEditingController();
  final TextEditingController lengthController = TextEditingController();
  final TextEditingController widthController = TextEditingController();
  final TextEditingController heightController = TextEditingController();
  final TextEditingController weightController = TextEditingController();
  final TextEditingController productionDateController =
      TextEditingController();
  final TextEditingController expiryDateController = TextEditingController();
  bool noProductionExpiryDates = false;
  void setNoProductionExpiryDates(bool value) {
    noProductionExpiryDates = value;
    if (value) {
      productionDateController.clear();
      expiryDateController.clear();
    }
    notifyListeners();
  }

  String saleUnitType = 'piece';
  String dimensionUnit = 'cm';
  String weightUnit = 'kg';

  @override
  void dispose() {
    _disposed = true;
    _editProductRequestSerial++;
    unitPriceController.dispose();
    discountController.dispose();
    shippingCostController.dispose();
    minimumOrderQuantityController.dispose();
    youtubeLinkController.dispose();
    piecesPerUnitController.dispose();
    lengthController.dispose();
    widthController.dispose();
    heightController.dispose();
    weightController.dispose();
    productionDateController.dispose();
    expiryDateController.dispose();
    super.dispose();
  }

  void setTitle(int index, String title, {bool isUpdate = false}) {
    _titleControllerList[index].text = title;

    if (isUpdate) {
      notifyListeners();
    }
  }

  void setDescription(int index, String description) {
    _descriptionControllerList[index].text = description;
  }

  void getTitleAndDescriptionList(
      List<Language> languageList, EditProductModel? edtProduct) {
    _titleControllerList = [];
    _descriptionControllerList = [];
    for (int i = 0; i < languageList.length; i++) {
      if (edtProduct != null) {
        if (i == 0) {
          _addPrimaryEditProductControllers(edtProduct);
        } else {
          _addEditProductTranslationControllers(languageList[i], edtProduct);
        }
      } else {
        _titleControllerList.add(TextEditingController());
        _descriptionControllerList.add(TextEditingController());
      }
    }
    if (edtProduct != null) {
      _padEditProductControllers(languageList);
    } else {
      _padDefaultControllers(languageList);
    }
  }

  void _addPrimaryEditProductControllers(EditProductModel edtProduct) {
    String plainProductDetails =
        ProductHelper.htmlToPlainText(edtProduct.details ?? '');
    _titleControllerList
        .insert(0, TextEditingController(text: edtProduct.name));
    _descriptionControllerList
        .add(TextEditingController(text: plainProductDetails));
  }

  void _addEditProductTranslationControllers(
      Language language, EditProductModel edtProduct) {
    for (var lan in edtProduct.translations!) {
      if (lan.locale == language.code && lan.key == 'name') {
        _titleControllerList.add(TextEditingController(text: lan.value));
      }
      if (lan.locale == language.code && lan.key == 'description') {
        String plainText = ProductHelper.htmlToPlainText(lan.value ?? '');
        _descriptionControllerList
            .add(TextEditingController(text: plainText));

        debugPrint('--------description---------${lan.value}');
      }
    }
  }

  void _padEditProductControllers(List<Language> languageList) {
    if (_titleControllerList.length < languageList.length) {
      int l1 = languageList.length - _titleControllerList.length;
      for (int i = 0; i < l1; i++) {
        _titleControllerList
            .add(TextEditingController(text: editProduct!.name));
        debugPrint('--------name---------${editProduct!.name}');
      }
    }
    if (_descriptionControllerList.length < languageList.length) {
      int l0 = languageList.length - _descriptionControllerList.length;
      for (int i = 0; i < l0; i++) {
        _descriptionControllerList
            .add(TextEditingController(text: editProduct!.details));
        debugPrint('--------description---------${editProduct!.details}');
      }
    }
  }

  void _padDefaultControllers(List<Language> languageList) {
    if (_titleControllerList.length < languageList.length) {
      int l = languageList.length - _titleControllerList.length;
      for (int i = 0; i < l; i++) {
        _titleControllerList.add(TextEditingController());
      }
    }
    if (_descriptionControllerList.length < languageList.length) {
      int l2 = languageList.length - _descriptionControllerList.length;
      for (int i = 0; i < l2; i++) {
        _descriptionControllerList.add(TextEditingController());
      }
    }
  }

  void resetDiscountTypeIndex() {
    _discountTypeIndex = 0;
  }

  String discountType = 'percent';

  void setDiscountTypeIndex(int index, bool notify) {
    _discountTypeIndex = index;
    if (_discountTypeIndex == 0) {
      discountType = 'percent';
    } else {
      discountType = 'flat';
    }
    if (notify) {
      notifyListeners();
    }
  }

  void setTaxTypeIndex(int index, bool notify) {
    _taxTypeIndex = index;
    if (notify) {
      notifyListeners();
    }
  }

  void setImagePreviewType(String type, bool notify) {
    _imagePreviewSelectedType = type;
    if (notify) {
      notifyListeners();
    }
  }

  void toggleMultiply(BuildContext context) {
    _isMultiply = !_isMultiply;
    notifyListeners();
  }

  ///Move to Add Product Directory
  String _editProductErrorMessage() {
    final context = Get.context;
    if (context == null) return 'Could not complete operation';
    return getTranslated('vendor_save_error', context) ??
        'Could not complete operation';
  }

  Future<void> getEditProduct(BuildContext context, int? id,
      {Object? owner}) async {
    final requestSerial = ++_editProductRequestSerial;
    _editProductOwner = owner;
    _editProduct = null;
    _editProductState = EditProductLoadState.loading;
    _editProductError = null;
    Future.microtask(() {
      if (!_disposed && requestSerial == _editProductRequestSerial) {
        notifyListeners();
      }
    });
    final ApiResponse response = await shopServiceInterface.getEditProduct(id);
    if (requestSerial != _editProductRequestSerial || _disposed) return;
    if (response.response != null && response.response!.statusCode == 200) {
      final ok = _applyEditProductData(requestSerial, id, response.response!.data);
      if (requestSerial != _editProductRequestSerial || _disposed) return;
      if (ok) {
        _editProductState = EditProductLoadState.success;
        _editProductError = null;
      } else {
        _editProductState = EditProductLoadState.failure;
        _editProductError = _editProductErrorMessage();
        ApiChecker.checkApi(ApiResponse.withError(_editProductError));
      }
    } else {
      _editProduct = null;
      _editProductState = EditProductLoadState.failure;
      _editProductError = _editProductErrorMessage();
      ApiChecker.checkApi(response);
    }
    if (requestSerial != _editProductRequestSerial || _disposed) return;
    notifyListeners();
  }

  int? _parsePositiveIntegralId(dynamic rawId) {
    if (rawId is int) return rawId > 0 ? rawId : null;
    if (rawId is double) {
      if (!rawId.isFinite || rawId != rawId.truncateToDouble()) return null;
      final parsed = rawId.toInt();
      return parsed > 0 ? parsed : null;
    }
    if (rawId is String) {
      final trimmed = rawId.trim();
      if (!RegExp(r'^[1-9]\d*$').hasMatch(trimmed)) return null;
      return int.tryParse(trimmed);
    }
    return null;
  }

  bool _applyEditProductData(int requestSerial, int? requestedId, dynamic data) {
    if (data is! Map) return false;
    final map = Map<String, dynamic>.from(data);
    final returnedId = _parsePositiveIntegralId(map['id']);
    if (requestedId == null || returnedId == null || returnedId != requestedId) {
      return false;
    }
    try {
      final model = EditProductModel.fromJson(map);
      if (requestSerial != _editProductRequestSerial) return false;
      if (model.id != null && model.id != requestedId) return false;
      _editProduct = model;
      if (model.seoInfo != null) {
        convertSeoInfoToMetaSeoInfo(model.seoInfo!);
      }
      getTitleAndDescriptionList(
          Provider.of<SplashController>(Get.context!, listen: false)
              .configModel!
              .languageList!,
          model);
      Provider.of<DigitalProductController>(Get.context!, listen: false)
          .initDigitalProductVariation(model);
      return true;
    } catch (_) {
      return false;
    }
  }

  void convertSeoInfoToMetaSeoInfo(SeoInfo seoInfo) {
    _metaSeoInfo = MetaSeoInfo(
        metaIndex: seoInfo.index,
        metaNoFollow: seoInfo.noFollow,
        metaNoImageIndex: seoInfo.noImageIndex,
        metaNoArchive: seoInfo.noArchive,
        metaNoSnippet: seoInfo.noSnippet,
        metaMaxSnippet: seoInfo.maxSnippet,
        metaMaxSnippetValue: seoInfo.maxSnippetValue,
        metaMaxVideoPreview: seoInfo.maxVideoPreview,
        metaMaxVideoPreviewValue: seoInfo.maxVideoPreviewValue,
        metaMaxImagePreview: seoInfo.maxImagePreview,
        metaMaxImagePreviewValue: seoInfo.maxImagePreviewValue,
        imageFullUrl: seoInfo.imageFullUrl);
  }

  void setUnitIndex(int index, bool notify) {
    _unitIndex = index;
    if (notify) {
      notifyListeners();
    }
  }

  int totalUploaded = 0;
  void initUpload() {
    totalUploaded = 0;
    notifyListeners();
  }

  Future<void> addProduct(
      BuildContext context,
      Product product,
      AddProductModel addProduct,
      String? thumbnail,
      String? metaImage,
      bool isAdd,
      List<String?> tags) async {
    _isLoading = true;
    notifyListeners();
    try {
      final request =
          _prepareAddProductRequest(context, product, addProduct, isAdd);
      ApiResponse response = await shopServiceInterface.addProduct(
          product,
          addProduct,
          request.variationFields,
          request.productReturnImages,
          thumbnail,
          metaImage,
          isAdd,
          request.isActiveColor,
          request.colorImageObjects,
          tags,
          isAdd ? null : product.digitalFileReady,
          request.digitalVariationModel,
          request.isDigitalVariationEmpty,
          request.token);
      if (response.response != null && response.response?.statusCode == 200) {
        _productCode.clear();
        if (context.mounted) _completeAddProductSuccess(context, isAdd);
      } else {
        _isLoading = false;
        // Keep the backend's specific entitlement reason visible to the seller.
        ApiChecker.checkApi(response);
      }
    } catch (_) {
      if (context.mounted) _showAddProductFailedSnackBar(context);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  ({
    Map<String, dynamic> variationFields,
    List<Map<String, dynamic>>? productReturnImages,
    List<ColorImage> colorImageObjects,
    DigitalVariationModel digitalVariationModel,
    bool isDigitalVariationEmpty,
    bool isActiveColor,
    String? token,
  }) _prepareAddProductRequest(
      BuildContext context, Product product, AddProductModel addProduct, bool isAdd) {
    final addProductImageController =
        Provider.of<AddProductImageController>(context, listen: false);
    bool isDigitalVariationEmpty = Provider.of<DigitalProductController>(
        context,
        listen: false).selectedDigitalVariation.isNotEmpty;
    List<AttributeModel>? attributeList =
        Provider.of<VariationController>(context, listen: false).attributeList;
    Map<String, dynamic> variationFields =
        Provider.of<VariationController>(context, listen: false)
            .processVariantData(context);
    Provider.of<VariationController>(context, listen: false)
        .onClearColorVariations(addProduct);
    List<Map<String, dynamic>>? productReturnImages =
        addProductImageController.productReturnImageListFor(
            isAdd ? null : product.id);
    List<ColorImage> colorImageObjects =
        addProductImageController.colorImageObjectFor(isAdd ? null : product.id);
    addProduct.mediaUploads = _buildProductMediaUploads(
      context,
      addProductImageController: addProductImageController,
      product: product,
      hasDigitalVariationSelection: isDigitalVariationEmpty,
    );
    final digitalVariationModel = _resolveDigitalVariationModel(context);
    final token =
        Provider.of<AuthController>(context, listen: false).getUserToken();
    setMetaSeoData(product);
    return (
      variationFields: variationFields,
      productReturnImages: productReturnImages,
      colorImageObjects: colorImageObjects,
      digitalVariationModel: digitalVariationModel,
      isDigitalVariationEmpty: isDigitalVariationEmpty,
      isActiveColor: attributeList?.firstOrNull?.active ?? false,
      token: token,
    );
  }

  Map<String, XFile> _buildProductMediaUploads(
    BuildContext context, {
    required AddProductImageController addProductImageController,
    required Product product,
    required bool hasDigitalVariationSelection,
  }) {
    final digitalFile = Provider.of<DigitalProductController>(
      context,
      listen: false,
    ).selectedFileForImport;
    final media = <String, XFile>{};
    final thumbnailFile = addProductImageController.selectedLogoFile;
    final metaFile = addProductImageController.selectedMetaImageFile;
    if (thumbnailFile != null) media['thumbnail_file'] = thumbnailFile;
    if (metaFile != null) media['meta_image_file'] = metaFile;
    for (final entry in addProductImageController.withoutColor.asMap().entries) {
      final file = entry.value.image;
      if (file != null) media['product_images[${entry.key}]'] = file;
    }
    for (final image in addProductImageController.imagesWithColor) {
      final file = image.image;
      final color = image.color?.replaceAll('#', '');
      if (file != null && color != null && color.isNotEmpty) {
        media['product_color_images[$color]'] = file;
      }
    }
    if (product.productType == 'digital' &&
        product.digitalProductType == 'ready_product' &&
        !hasDigitalVariationSelection &&
        digitalFile != null) {
      media['digital_file_upload'] = XFile(digitalFile.path);
    }
    return media;
  }

  DigitalVariationModel _resolveDigitalVariationModel(BuildContext context) {
    if (_productTypeIndex == 1) {
      return Provider.of<DigitalProductController>(context, listen: false)
          .getDigitalVariationModel();
    }
    return DigitalVariationModel();
  }

  void _completeAddProductSuccess(BuildContext context, bool isAdd) {
    showCustomSnackBarWidget(
      isAdd
          ? getTranslated(
              'seller_product_uploaded_under_review', Get.context!)
          : getTranslated('product_updated_successfully', Get.context!),
      Get.context!,
      isError: false,
    );
    titleControllerList.clear();
    descriptionControllerList.clear();
    Provider.of<AddProductImageController>(Get.context!, listen: false)
        .removeProductImage();
    emptyDigitalProductData();
    _isLoading = false;
    _metaSeoInfo = MetaSeoInfo();
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(true);
    } else {
      navigator.pushReplacement(
          MaterialPageRoute(builder: (_) => const DashboardScreen()));
    }
  }

  void _showAddProductFailedSnackBar(BuildContext context) {
    showCustomSnackBarWidget(
        getTranslated('product_upload_failed', context) ??
            'تعذر حفظ المنتج. حاول مرة أخرى.',
        context);
  }

  void setMetaSeoData(Product product) {
    metaSeoInfo?.metaMaxImagePreviewValue = _imagePreviewSelectedType;
    product.metaSeoInfo = metaSeoInfo;
  }

  void loadingFalse() {
    _isLoading = false;
    notifyListeners();
  }

  void setValueForUnit(String? setValue) {
    if (kDebugMode) {
      debugPrint('------$setValue====$_unitValue');
    }
    _unitValue = setValue;
  }

  void setProductTypeIndex(int index, bool notify) {
    _productTypeIndex = index;
    if (notify) {
      notifyListeners();
    }
  }

  void setTotalVariantTotalQuantity(int total) {
    _totalVariantQuantity = total;
  }

  Future<void> updateProductQuantity(BuildContext context, int? productId,
      int currentStock, List<Variation> variations) async {
    if (kDebugMode) {
      debugPrint("variation======>${variations.length}/${variations.toList()}");
    }
    List<Variation> updatedVariations = [];
    for (int i = 0; i < variations.length; i++) {
      updatedVariations.add(Variation(
          type: variations[i].type,
          sku: variations[i].sku,
          price: variations[i].price,
          qty: int.parse(
              Provider.of<VariationController>(context, listen: false)
                  .variantTypeList[i]
                  .qtyController
                  .text)));
    }
    _isLoading = true;
    notifyListeners();
    ApiResponse apiResponse = await shopServiceInterface.updateProductQuantity(
        productId, currentStock, updatedVariations);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _isLoading = false;
      Navigator.pop(Get.context!);
      showCustomSnackBarWidget(
          getTranslated('quantity_updated_successfully', Get.context!),
          Get.context!,
          isError: false);
      Provider.of<ProductController>(Get.context!, listen: false)
          .getStockOutProductList(1, 'en');
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }

  Future<void> updateRestockProductQuantity(BuildContext context,
      int? productId, int currentStock, List<Variation> variations,
      {int? index}) async {
    if (kDebugMode) {
      debugPrint("variation======>${variations.length}/${variations.toList()}");
    }
    List<Variation> updatedVariations = [];
    for (int i = 0; i < variations.length; i++) {
      updatedVariations.add(Variation(
          type: variations[i].type,
          sku: variations[i].sku,
          price: variations[i].price,
          qty: int.parse(
              Provider.of<VariationController>(context, listen: false)
                  .variantTypeList[i]
                  .qtyController
                  .text)));
    }
    _isLoading = true;
    notifyListeners();
    ApiResponse apiResponse =
        await shopServiceInterface.updateRestockProductQuantity(
            productId, currentStock, updatedVariations);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _isLoading = false;
      Navigator.pop(Get.context!);
      showCustomSnackBarWidget(
          getTranslated('quantity_updated_successfully', Get.context!),
          Get.context!,
          isError: false);
      await Provider.of<RestockController>(Get.context!, listen: false)
          .getRestockProductList(1);
      // Provider.of<RestockController>(Get.context!, listen: false).removeItem(index);
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }

  List<String> imagesWithoutColor = [];
  List<String> imagesWithColorForUpdate = [];
  ProductImagesModel? productImagesModel;

  void setSelectedPageIndex(int index, {bool isUpdate = true}) {
    _selectedPageIndex = index;
    if (isUpdate) {
      notifyListeners();
    }
  }

  List<String> processList(List<String> inputList) {
    return inputList.map((str) => str.toLowerCase().trim()).toList();
  }

  void updateState() {
    notifyListeners();
  }

  void emptyDigitalProductData() {
    Provider.of<DigitalProductController>(Get.context!, listen: false)
        .emptyDigitalProductData();
  }

  Future<void> generateAndSetOtherData(
      {String? title, String? description, String? langCode}) async {
    AiController aiController =
        Provider.of<AiController>(Get.context!, listen: false);

    await aiController.generateGeneralSetup(
      title: title ?? '',
      description: description ?? '',
      langCode: langCode ?? '',
    );
    _applyGeneralSetupData(aiController);
  }

  void _applyGeneralSetupData(AiController aiController) {
    GeneralSetupModel? generalSetupModel = aiController.generalSetupModel;
    if (generalSetupModel != null) {
      _applyGeneralSetupBrandAndCategory(generalSetupModel);
      _applyGeneralSetupUnitAndType(generalSetupModel);
    }
    notifyListeners();
  }

  void _applyGeneralSetupBrandAndCategory(GeneralSetupModel generalSetupModel) {
    //Set brand
    ProductController productController =
        Provider.of<ProductController>(Get.context!, listen: false);
    productController.setAiBrandIndex(generalSetupModel.data?.brandId ?? 0);

    //Set category
    CategoryController categoryController =
        Provider.of<CategoryController>(Get.context!, listen: false);
    categoryController.setAiCategoryIndex(
        generalSetupModel.data?.categoryId,
        generalSetupModel.data?.subCategoryId,
        generalSetupModel.data?.subSubCategoryId);
  }

  void _applyGeneralSetupUnitAndType(GeneralSetupModel generalSetupModel) {
    if (generalSetupModel.data?.unitName != null &&
        generalSetupModel.data!.unitName!.isNotEmpty) {
      _unitValue = generalSetupModel.data?.unitName;
    }

    if (generalSetupModel.data?.productType != null) {
      _productTypeIndex =
          generalSetupModel.data?.productType == 'physical' ? 0 : 1;
    }

    if (generalSetupModel.data?.productType != null &&
        generalSetupModel.data?.productType == 'digital' &&
        generalSetupModel.data?.deliveryType != null) {
      Provider.of<DigitalProductController>(Get.context!, listen: false)
          .setDigitalProductTypeIndex(
              generalSetupModel.data?.deliveryType == 'ready_product' ? 1 : 0,
              true);
    }
  }

  void updateMetaSeoInfo(AiMetaSEOModel? aiMetaSeoModel) {
    if (aiMetaSeoModel != null) {
      _metaSeoInfo?.metaIndex =
          aiMetaSeoModel.data?.metaIndex == '0' ? '0' : '1';
      _metaSeoInfo?.metaNoFollow =
          aiMetaSeoModel.data?.metaNoFollow == 0 ? '0' : 'nofollow';
      _metaSeoInfo?.metaNoIndex =
          aiMetaSeoModel.data?.metaNoImageIndex == 0 ? '0' : '1';
      _metaSeoInfo?.metaNoArchive =
          aiMetaSeoModel.data?.metaNoArchive == 0 ? '0' : '1';
      _metaSeoInfo?.metaNoSnippet =
          aiMetaSeoModel.data?.metaNoSnippet == 0 ? '0' : '1';
      _metaSeoInfo?.metaMaxSnippet =
          aiMetaSeoModel.data?.metaMaxSnippet == 0 ? '0' : '1';
      _metaSeoInfo?.metaMaxVideoPreview =
          aiMetaSeoModel.data?.metaMaxVideoPreview == 0 ? '0' : '1';
      _metaSeoInfo?.metaMaxImagePreview =
          aiMetaSeoModel.data?.metaMaxImagePreview == 0 ? '0' : '1';

      _metaSeoInfo?.metaMaxSnippetValue =
          aiMetaSeoModel.data?.metaMaxSnippetValue.toString();
      _metaSeoInfo?.metaMaxVideoPreviewValue =
          aiMetaSeoModel.data?.metaMaxVideoPreviewValue.toString();
      _metaSeoInfo?.metaMaxImagePreviewValue =
          aiMetaSeoModel.data?.metaMaxImagePreviewValue.toString();
      notifyListeners();
    }
  }

  void setIsAttributeActive(bool isActive, {bool notify = false}) {
    _isAttributeActive = isActive;
    if (notify) {
      notifyListeners();
    }
  }

  // Inside AddProductController class
  bool validateGeneralInfo(
    BuildContext context, {
    required CategoryController categoryController,
    required AddProductImageController imageController,
    required Product? existingProduct, // For update checks/ For update checks
    required String? youtubeLink,
  }) {
    if (!_validateGeneralTitleAndDescription(context)) return false;
    if (!_validateGeneralCategory(context, categoryController)) return false;
    if (!_validateGeneralProductCode(context)) return false;
    if (!_validateGeneralUnitAndDates(context)) return false;
    if (!_validateGeneralMeasurementsAndVideo(context, youtubeLink)) {
      return false;
    }
    return true;
  }

  bool _showGeneralInfoWarning(BuildContext context, String key) {
    showCustomSnackBarWidget(getTranslated(key, context), context,
        sanckBarType: SnackBarType.warning);
    return false;
  }

  bool _validateGeneralTitleAndDescription(BuildContext context) {
    // 1. Check Titles
    if (titleControllerList.isNotEmpty && titleControllerList[0].text.isEmpty) {
      return _showGeneralInfoWarning(context, 'please_input_all_title');
    }

    // 2. Check Description and seller identity/contact policy before upload.
    if (descriptionControllerList.isNotEmpty &&
        descriptionControllerList[0].text.isEmpty) {
      return _showGeneralInfoWarning(context, 'please_input_all_des');
    }

    final restrictedText = <String>[
      ...titleControllerList.map((controller) => controller.text),
      ...descriptionControllerList.map((controller) => controller.text),
    ].join(' ');
    if (_containsRestrictedSellerIdentityData(restrictedText)) {
      return _showGeneralInfoWarning(
          context, 'seller_product_description_policy_warning');
    }
    return true;
  }

  bool _validateGeneralCategory(
      BuildContext context, CategoryController categoryController) {
    if (categoryController.categoryIndex == null ||
        categoryController.categoryIndex == 0) {
      return _showGeneralInfoWarning(context, 'choose_category_or_other');
    }
    return true;
  }

  bool _validateGeneralProductCode(BuildContext context) {
    // Unit and measurements are optional for seller products.

    // 4. Check Product Code
    if (productCode.text.isEmpty) {
      return _showGeneralInfoWarning(context, 'product_code_is_required');
    }
    if (productCode.text.length < 6 || productCode.text == '000000') {
      return _showGeneralInfoWarning(context, 'product_code_minimum_6_digit');
    }
    return true;
  }

  bool _validateGeneralUnitAndDates(BuildContext context) {
    if (saleUnitType == 'package' &&
        (int.tryParse(piecesPerUnitController.text.trim()) ?? 0) < 1) {
      return _showGeneralInfoWarning(
          context, 'seller_product_pieces_per_unit_required');
    }

    if (!noProductionExpiryDates) {
      final productionDate =
          DateTime.tryParse(productionDateController.text.trim());
      final expiryDate = DateTime.tryParse(expiryDateController.text.trim());
      final today = DateTime.now();
      final todayOnly = DateTime(today.year, today.month, today.day);
      if (productionDate == null || expiryDate == null) {
        return _showGeneralInfoWarning(context, 'product_dates_are_required');
      }
      if (expiryDate.isBefore(productionDate) ||
          !expiryDate.isAfter(todayOnly)) {
        return _showGeneralInfoWarning(
            context, 'product_expiry_date_is_invalid');
      }
    }
    return true;
  }

  bool _validateGeneralMeasurementsAndVideo(
      BuildContext context, String? youtubeLink) {
    final optionalMeasurements = [
      lengthController.text,
      widthController.text,
      heightController.text,
      weightController.text
    ].where((value) => value.trim().isNotEmpty);
    if (optionalMeasurements
        .any((value) => (double.tryParse(value.trim()) ?? 0) <= 0)) {
      return _showGeneralInfoWarning(
          context, 'seller_product_measurement_invalid');
    }

    if (youtubeLink != null &&
        youtubeLink.trim().isNotEmpty &&
        !youtubeLink.contains('youtube.com/embed/')) {
      return _showGeneralInfoWarning(context, 'provide_embedded_link');
    }
    return true;
  }

  bool _containsRestrictedSellerIdentityData(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return false;

    final hasPhone = RegExp(
            r'(?:\+?20|0?1[0125])(?:[\s-]?\d){8,10}|(?:٠١|01)[٠-٩0-9\s-]{8,12}')
        .hasMatch(normalized);
    final hasDirectContact = RegExp(
            r'\b(?:https?://|www\.|[\w.+-]+@[\w-]+\.[\w.-]+|whatsapp|telegram|contact\s+us)\b|(?:واتساب|تليجرام|تواصل\s*معنا|اتصل\s*بنا|العنوان|شارع)',
            caseSensitive: false)
        .hasMatch(normalized);
    return hasPhone || hasDirectContact;
  }

  void initializeProductSpecifications(Product? product) {
    saleUnitType = product?.saleUnitType == 'box'
        ? 'package'
        : (product?.saleUnitType ?? 'piece');
    piecesPerUnitController.text = saleUnitType == 'package'
        ? (product?.piecesPerUnit?.toString() ?? '')
        : '';
    lengthController.text = product?.length?.toString() ?? '';
    widthController.text = product?.width?.toString() ?? '';
    heightController.text = product?.height?.toString() ?? '';
    weightController.text = product?.weight?.toString() ?? '';
    dimensionUnit = product?.dimensionUnit ?? 'cm';
    weightUnit = product?.weightUnit ?? 'kg';
    noProductionExpiryDates = product?.noProductionExpiryDates ?? false;
    productionDateController.text = product?.productionDate ?? '';
    expiryDateController.text = product?.expiryDate ?? '';
  }

  void setSaleUnitType(String value) {
    saleUnitType = value == 'box' ? 'package' : value;
    if (value == 'piece') piecesPerUnitController.clear();
    notifyListeners();
  }

  void setDimensionUnit(String value) {
    dimensionUnit = value;
    notifyListeners();
  }

  void setWeightUnit(String value) {
    weightUnit = value;
    notifyListeners();
  }

  // Inside AddProductController class

  bool validateVariations(
    BuildContext context, {
    required DigitalProductController digitalProductController,
    required VariationController variationController,
    required AddProductTaxController taxController,
    required AddProductImageController imageController,
    required ConfigModel? configModel, // Pass ConfigModel from SplashController

    // Pass the text values from your UI TextControllers
    required String unitPrice,
    required String currentStock,
    required String orderQuantity,
    required String shippingCost,
    required bool isUpdate,
  }) {
    final preconditionMessage =
        _variationPreconditionMessage(variationController);
    if (preconditionMessage != null) {
      showCustomSnackBarWidget(preconditionMessage, context,
          sanckBarType: SnackBarType.warning);
      return false;
    }
    final digitalProductVariationEmpty =
        _hasEmptyDigitalVariationExtension(digitalProductController);
    final digitalVariantFileChecks =
        _inspectDigitalVariantFiles(digitalProductController);
    final haveBlankVariant =
        _hasBlankActiveAttribute(variationController.attributeList);
    final variantTypeChecks =
        _inspectVariantTypes(variationController.variantTypeList);
    final errorKey = _firstVariationValidationErrorKey(
      digitalProductController: digitalProductController,
      taxController: taxController,
      configModel: configModel,
      unitPrice: unitPrice,
      orderQuantity: orderQuantity,
      isUpdate: isUpdate,
      digitalProductVariationEmpty: digitalProductVariationEmpty,
      digitalVariantFileChecks: digitalVariantFileChecks,
      haveBlankVariant: haveBlankVariant,
      variantTypeChecks: variantTypeChecks,
    );
    if (errorKey != null) {
      showCustomSnackBarWidget(getTranslated(errorKey, context), context,
          sanckBarType: SnackBarType.warning);
      return false;
    }
    return true; // Validation Passed
  }

  String? _variationPreconditionMessage(
      VariationController variationController) {
    if (_editProductState == EditProductLoadState.loading ||
        _editProductState == EditProductLoadState.failure) {
      return _editProductError ?? _editProductErrorMessage();
    }
    if (variationController.hasAttributeLoadError) {
      return variationController.attributeLoadError ??
          'Could not load attributes';
    }
    return null;
  }

  bool _hasEmptyDigitalVariationExtension(
      DigitalProductController digitalProductController) {
    for (int index = 0;
        index < digitalProductController.selectedDigitalVariation.length;
        index++) {
      if (digitalProductController.digitalVariationExtantion[index].isEmpty) {
        return true;
      }
    }
    return false;
  }

  ({bool isFileEmpty, bool isPriceEmpty, bool isSKUEmpty})
      _inspectDigitalVariantFiles(
          DigitalProductController digitalProductController) {
    bool isFileEmpty = false;
    bool isPriceEmpty = false;
    bool isSKUEmpty = false;

    for (int index = 0;
        index < digitalProductController.selectedDigitalVariation.length;
        index++) {
      for (int i = 0;
          i < digitalProductController.variationFileList[index].length;
          i++) {
        if (digitalProductController.variationFileList[index][i].fileName ==
            null) {
          isFileEmpty = true;
          break;
        }
        if (digitalProductController
                .variationFileList[index][i].priceController?.text
                .trim() ==
            '') {
          isPriceEmpty = true;
          break;
        }
        if (digitalProductController
                .variationFileList[index][i].skuController?.text
                .trim() ==
            '') {
          isSKUEmpty = true;
          break;
        }
      }
    }
    return (
      isFileEmpty: isFileEmpty,
      isPriceEmpty: isPriceEmpty,
      isSKUEmpty: isSKUEmpty,
    );
  }

  bool _hasBlankActiveAttribute(List<AttributeModel>? attributeList) {
    if (attributeList != null) {
      for (AttributeModel attr in attributeList) {
        if (attr.active && attr.variants.isEmpty) {
          return true;
        }
      }
    }
    return false;
  }

  ({bool blankVariantPrice, bool blankVariantQuantity})
      _inspectVariantTypes(List<VariantTypeModel> variantTypeList) {
    bool blankVariantPrice = false;
    bool blankVariantQuantity = false;

    for (VariantTypeModel variantType in variantTypeList) {
      if (variantType.controller.text.isEmpty) {
        blankVariantPrice = true;
        break;
      }
      if (variantType.qtyController.text.isEmpty) {
        blankVariantQuantity = true;
        break;
      }
    }
    return (
      blankVariantPrice: blankVariantPrice,
      blankVariantQuantity: blankVariantQuantity,
    );
  }

  String? _firstVariationValidationErrorKey({
    required DigitalProductController digitalProductController,
    required AddProductTaxController taxController,
    required ConfigModel? configModel,
    required String unitPrice,
    required String orderQuantity,
    required bool isUpdate,
    required bool digitalProductVariationEmpty,
    required bool haveBlankVariant,
    required ({bool isFileEmpty, bool isPriceEmpty, bool isSKUEmpty})
        digitalVariantFileChecks,
    required ({bool blankVariantPrice, bool blankVariantQuantity})
        variantTypeChecks,
  }) {
    // 4. MAIN VALIDATIONS
    if (unitPrice.isEmpty) {
      return 'enter_unit_price';
    }
    // Stock is optional (same as the website): empty publishes the product as available.
    if (orderQuantity.isEmpty) {
      return 'enter_minimum_order_quantity';
    }
    if (haveBlankVariant) {
      return 'add_at_least_one_variant_for_every_attribute';
    }
    if (variantTypeChecks.blankVariantPrice) {
      return 'enter_price_for_every_variant';
    }
    if (variantTypeChecks.blankVariantQuantity) {
      return 'enter_quantity_for_every_variant';
    }
    return _digitalVariationValidationErrorKey(
      digitalProductController: digitalProductController,
      taxController: taxController,
      configModel: configModel,
      isUpdate: isUpdate,
      digitalProductVariationEmpty: digitalProductVariationEmpty,
      digitalVariantFileChecks: digitalVariantFileChecks,
    );
  }

  String? _digitalVariationValidationErrorKey({
    required DigitalProductController digitalProductController,
    required AddProductTaxController taxController,
    required ConfigModel? configModel,
    required bool isUpdate,
    required bool digitalProductVariationEmpty,
    required ({bool isFileEmpty, bool isPriceEmpty, bool isSKUEmpty})
        digitalVariantFileChecks,
  }) {
    // Shipping validation is intentionally omitted because admin owns delivery pricing.
    if ((isUpdate || !isUpdate) &&
        productTypeIndex == 1 &&
        digitalProductController.digitalProductTypeIndex == 1 &&
        digitalVariantFileChecks.isFileEmpty) {
      return 'digital_product_file_empty';
    } else if (productTypeIndex == 1 &&
        digitalVariantFileChecks.isPriceEmpty) {
      return 'digital_product_price_empty';
    } else if (productTypeIndex == 1 && digitalVariantFileChecks.isSKUEmpty) {
      return 'digital_product_sku_empty';
    } else if (productTypeIndex == 1 && digitalProductVariationEmpty) {
      return 'digital_product_variation_empty';
    } else if (!isUpdate &&
        (productTypeIndex == 1 &&
            digitalProductController.digitalProductTypeIndex == 1 &&
            digitalProductController.selectedFileForImport == null) &&
        digitalProductController.selectedDigitalVariation.isEmpty) {
      return 'please_choose_digital_product';
    } else if (configModel?.systemTaxType == 'product_wise' &&
        configModel?.systemTaxIncludeStatus == 0 &&
        taxController.selectedTaxList.isEmpty) {
      return 'please_add_your_product_tax';
    }
    return null;
  }

  void resetMetaSeoInfo({bool isUpdate = false}) {
    _metaSeoInfo = MetaSeoInfo();
    if (isUpdate) {
      notifyListeners();
    }
  }
}
