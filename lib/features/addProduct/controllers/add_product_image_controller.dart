import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/addProduct/controllers/variation_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/product_image_model.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/services/add_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/helper/api_checker.dart';
import 'package:sixvalley_vendor_app/helper/image_size_checker.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/main.dart';


class AddProductImageController extends ChangeNotifier {
  final AddProductServiceInterface shopServiceInterface;

  AddProductImageController({required this.shopServiceInterface});

  XFile? _selectedLogoFile;
  XFile? _selectedCoverFile;
  XFile? _selectedMetaImageFile;
  XFile? _selectedCoveredImageFile;
  List <XFile>_productImage = [];
  final bool _isMultiply = false;
  bool get isMultiply => _isMultiply;
  XFile? get selectedLogoFile => _selectedLogoFile;
  XFile? get selectedCoverFile => _selectedCoverFile;
  XFile? get selectedMetaImageFile => _selectedMetaImageFile;
  XFile? get selectedCoveredImageFile => _selectedCoveredImageFile;
  List<XFile> get productImage => _productImage;



  late ImageModel thumbnailImageModel;
  late ImageModel metaImageModel;
  List<ImageModel> imagesWithColor = [];
  List<ColorImage> previousColorImage = [];
  List<ImageModel> withoutColor = [];
  List<String> imageKeysWithColor = [];
  List<String> imageKeysWithoutColor = [];
  List<ColorImage> colorImageObject = [];
  int totalSelectedImages = 0;


  final Set<Object> _activeOperations = {};
  bool get isLoading => _activeOperations.isNotEmpty;
  void _beginOperation(Object token) => _activeOperations.add(token);
  void _endOperation(Object token) => _activeOperations.remove(token);
  List<Map<String, dynamic>>? productReturnImageList  = [];
  List<String> imagesWithColorForUpdate = [];


  void pickImage(bool isLogo,bool isMeta, bool isRemove, int? index, {bool update = false, bool isAddProduct = false}) async {
    if(isRemove) {
      totalSelectedImages--;
      _selectedLogoFile = null;
      _selectedCoverFile = null;
      _selectedMetaImageFile = null;
      _selectedCoveredImageFile = null;
      _productImage = [];
      imagesWithColor =[];
      withoutColor =[];
    }else {

      totalSelectedImages ++;
      if (isLogo) {
        _selectedLogoFile =  await ImageValidationHelper.validateAndPickImage(
          source: ImageSource.gallery,
          context: Get.context!,
        );

        if(_selectedLogoFile != null) {
          thumbnailImageModel = ImageModel(type: 'thumbnail', color: '', image: _selectedLogoFile);
          if(isAddProduct){
            metaImageModel = ImageModel(type: 'meta', color: '', image: _selectedLogoFile);
            _selectedMetaImageFile = selectedLogoFile;
          }
        }
      } else if(isMeta) {
        _selectedMetaImageFile =  await ImageValidationHelper.validateAndPickImage(
          source: ImageSource.gallery,
          context: Get.context!,
        );

        if(_selectedMetaImageFile != null) {
          metaImageModel = ImageModel(type: 'meta', color: '', image: _selectedMetaImageFile);
        }
      } else {
        _selectedCoveredImageFile = await ImageValidationHelper.validateAndPickImage(
          source: ImageSource.gallery,
          context: Get.context!
        );

        if (_selectedCoveredImageFile != null && index != null) {
          if(update) {
            totalSelectedImages --;
          }
          imagesWithColor[index].image =  _selectedCoveredImageFile;
          imagesWithColor[index].type =  'product';
        } else if(_selectedCoveredImageFile != null) {
          withoutColor.add(ImageModel(image: _selectedCoveredImageFile, type: 'product',color: ''));
        }
      }
    }
    notifyListeners();
  }

  Future<void> pickAdditionalImages({
    required int existingCount,
    required int colorImageCount,
    int maxCount = 5,
    bool hasExistingThumbnail = false,
  }) async {
    final availableSlots = maxCount - existingCount - colorImageCount - withoutColor.length;
    final needsThumbnail = _selectedLogoFile == null && !hasExistingThumbnail;

    if (availableSlots <= 0 && !needsThumbnail) {
      showCustomSnackBarWidget(
        '${getTranslated('can_not_select_more_than', Get.context!)} $maxCount',
        Get.context!,
        sanckBarType: SnackBarType.warning,
      );
      return;
    }

    final selectedImages = List<XFile>.of(await ImageValidationHelper.validateAndPickMultipleImages(
      context: Get.context!,
    ));

    if (selectedImages.isEmpty) {
      return;
    }

    // One step for up to 6 photos: the first becomes the product thumbnail
    // when none is set yet, the rest fill the additional slots (max 5).
    if (needsThumbnail) {
      final first = selectedImages.removeAt(0);
      _selectedLogoFile = first;
      thumbnailImageModel = ImageModel(type: 'thumbnail', color: '', image: first);
      if (_selectedMetaImageFile == null) {
        _selectedMetaImageFile = first;
        metaImageModel = ImageModel(type: 'meta', color: '', image: first);
      }
      totalSelectedImages++;
    }

    final imagesToAdd = selectedImages.take(availableSlots < 0 ? 0 : availableSlots).toList();
    withoutColor.addAll(imagesToAdd.map(
      (image) => ImageModel(image: image, type: 'product', color: ''),
    ));
    totalSelectedImages += imagesToAdd.length;

    if (selectedImages.length > imagesToAdd.length) {
      showCustomSnackBarWidget(
        '${getTranslated('can_not_select_more_than', Get.context!)} $maxCount',
        Get.context!,
        sanckBarType: SnackBarType.warning,
      );
    }

    notifyListeners();
  }



  bool _canWriteProductImage({int? productId, Object? owner}) {
    if (_activeProductImageId != null &&
        productId?.toString() != _activeProductImageId) {
      return false;
    }
    if (owner != null &&
        _activeProductImageOwner != null &&
        _activeProductImageOwner != owner) {
      return false;
    }
    return true;
  }

  Future<bool> addProductImage(BuildContext context, ImageModel imageForUpload, Function callback, {bool update =false, int? index, int? productId, Object? owner}) async {

    bool isColorVariationActive = Provider.of<VariationController>(context, listen: false).attributeList![0].active;

    final operation = Object();
    _beginOperation(operation);
    notifyListeners();
    try {
      ApiResponse response;
      try {
        response = await shopServiceInterface.addImage(context, imageForUpload, isColorVariationActive);
      } catch (_) {
        if (context.mounted) showCustomSnackBarWidget(getTranslated('image_upload_failed', context), context);
        return false;
      }
      if (context.mounted) {
        return await _handleProductImageUploadResponse(
            context, response, callback,
            update: update,
            index: index,
            isColorVariationActive: isColorVariationActive,
            productId: productId,
            owner: owner);
      }
      return await _handleProductImageUploadResponse(
          null, response, callback,
          update: update,
          index: index,
          isColorVariationActive: isColorVariationActive,
          productId: productId,
          owner: owner);
    } finally {
      _endOperation(operation);
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> _handleProductImageUploadResponse(
    BuildContext? context,
    ApiResponse response,
    Function callback, {
    required bool update,
    required int? index,
    required bool isColorVariationActive,
    int? productId,
    Object? owner,
  }) async {
    if (response.response == null || response.response!.statusCode != 200) {
      ApiChecker.checkApi(response);
      showCustomSnackBarWidget(
          getTranslated('image_upload_failed', Get.context!), Get.context!);
      return false;
    }
    totalUploaded++;
    final map = _decodeUploadedImageMap(response);
    if (map == null) {
      if (context != null && context.mounted) {
        showCustomSnackBarWidget(
            getTranslated('image_upload_failed', context), context);
      }
      return false;
    }
    if (!_canWriteProductImage(productId: productId, owner: owner)) {
      return false;
    }
    final name = map["image_name"];
    final type = map["type"];
    if (name is! String || name.trim().isEmpty || type is! String) {
      if (context != null && context.mounted) {
        showCustomSnackBarWidget(
            getTranslated('image_upload_failed', context), context);
      }
      return false;
    }
    try {
      _applyUploadedImageMap(map, name: name, type: type, update: update,
          index: index, isColorVariationActive: isColorVariationActive);
    } catch (_) {
      if (context != null && context.mounted) {
        showCustomSnackBarWidget(
            getTranslated('image_upload_failed', context), context);
      }
      return false;
    }
    callback(true, name, type,
        map['color_image'] is Map ? map['color_image']['color'] : null);
    notifyListeners();
    return true;
  }

  Map<String, dynamic>? _decodeUploadedImageMap(ApiResponse response) {
    try {
      final decoded = response.response!.data is String
          ? jsonDecode(response.response!.data)
          : response.response!.data;
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  void _applyUploadedImageMap(
    Map<String, dynamic> map, {
    required String? name,
    required String? type,
    required bool update,
    required int? index,
    required bool isColorVariationActive,
  }) {
    if (type != 'product') return;
    if (map["image_name"] != null && map["image_name"] != "null") {
      productReturnImageList?.add({
        "image_name": name,
        "storage": map['storage'] ?? "public",
      });
    }
    if (!isColorVariationActive) return;
    final colorImage = map["color_image"];
    if (update &&
        colorImage is Map &&
        colorImage['color'] != null &&
        index != null &&
        index < imagesWithColorForUpdate.length) {
      final previousColor = colorImage['color'];
      final imageIndex =
          colorImageObject.indexWhere((v) => v.color == previousColor);
      if (imageIndex != -1) {
        colorImageObject[imageIndex] = ColorImage(
          color: previousColor,
          imageName: ImageFullUrl(key: name),
          storage: map['storage'],
        );
      } else if (imagesWithColor
              .indexWhere((v) => v.color == previousColor) ==
          -1) {
        colorImageObject.add(ColorImage(
          color: previousColor,
          imageName: ImageFullUrl(key: name),
          storage: map['storage'],
        ));
      }
    } else {
      colorImageObject.add(ColorImage(
        color: colorImage is Map ? colorImage['color'] : null,
        imageName: ImageFullUrl(key: name),
        storage: map['storage'],
      ));
    }
  }



  int totalUploaded = 0;
  void initUpload(){
    totalUploaded = 0;
    notifyListeners();
  }

  void removeImage(int index,bool fromColor){
    if(fromColor){
      if (kDebugMode) {
        debugPrint('==$index/${imagesWithColor[index].image}/${imagesWithColor[index].color}');
      }
      imagesWithColor[index].image = null;
    }else{
      withoutColor.removeAt(index);
    }
    notifyListeners();
  }


  List<String> imagesWithoutColor = [];
  ProductImagesModel? productImagesModel;
  int _productImageRequestSerial = 0;
  String? _latestProductImageId;
  Object? _latestProductImageOwner;
  Object? _latestProductImageOperation;
  String? _activeProductImageId;
  Object? _activeProductImageOwner;
  bool _disposed = false;

  void invalidatePendingProductImageRequests(
      {Object? owner, bool notify = true}) {
    if (owner != null &&
        _latestProductImageOwner != null &&
        _latestProductImageOwner != owner) {
      return;
    }
    _productImageRequestSerial++;
    _latestProductImageId = null;
    _latestProductImageOwner = null;
    _activeProductImageId = null;
    _activeProductImageOwner = null;
    final operation = _latestProductImageOperation;
    _latestProductImageOperation = null;
    if (operation != null) {
      _endOperation(operation);
      if (notify && !_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _productImageRequestSerial++;
    _latestProductImageId = null;
    _latestProductImageOwner = null;
    _latestProductImageOperation = null;
    _activeProductImageId = null;
    _activeProductImageOwner = null;
    _activeOperations.clear();
    super.dispose();
  }

  bool _isCurrentProductImageRequest(int serial, String id) =>
      !_disposed &&
      serial == _productImageRequestSerial &&
      _latestProductImageId == id;

  String _imageLoadErrorMessage() {
    final context = Get.context;
    if (context == null) return 'Could not complete operation';
    return getTranslated('vendor_save_error', context) ??
        'Could not complete operation';
  }

  Future<void> getProductImage(String id, {bool isStorePreviousImage = false, bool isUpdate = true, Object? owner}) async {
    final requestSerial = ++_productImageRequestSerial;
    final previousOperation = _latestProductImageOperation;
    if (previousOperation != null) _endOperation(previousOperation);
    final operation = Object();
    _latestProductImageOperation = operation;
    _latestProductImageId = id;
    _latestProductImageOwner = owner;
    _activeProductImageId = id;
    _activeProductImageOwner = owner;
    _beginOperation(operation);
    if (isUpdate) notifyListeners();
    try {
      ApiResponse apiResponse;
      try {
        apiResponse = await shopServiceInterface.getProductImage(id);
      } catch (_) {
        if (!_isCurrentProductImageRequest(requestSerial, id)) return;
        ApiChecker.checkApi(ApiResponse.withError(_imageLoadErrorMessage()));
        return;
      }
      if (!_isCurrentProductImageRequest(requestSerial, id)) return;
      if (apiResponse.response == null ||
          apiResponse.response!.statusCode != 200) {
        ApiChecker.checkApi(apiResponse);
        return;
      }
      final data = apiResponse.response!.data;
      if (data is! Map) {
        ApiChecker.checkApi(ApiResponse.withError(_imageLoadErrorMessage()));
        return;
      }
      final ProductImagesModel parsed;
      try {
        parsed = ProductImagesModel.fromJson(Map<String, dynamic>.from(data));
      } catch (_) {
        ApiChecker.checkApi(ApiResponse.withError(_imageLoadErrorMessage()));
        return;
      }
      if (!_validProductImagesModel(parsed)) {
        ApiChecker.checkApi(ApiResponse.withError(_imageLoadErrorMessage()));
        return;
      }
      _applyProductImages(parsed, isStorePreviousImage);
    } finally {
      _endOperation(operation);
      if (identical(_latestProductImageOperation, operation)) {
        _latestProductImageOperation = null;
      }
      if (!_disposed && _isCurrentProductImageRequest(requestSerial, id)) {
        notifyListeners();
      }
    }
  }

  bool _validProductImagesModel(ProductImagesModel model) {
    final images = model.images ?? const <ImageFullUrl>[];
    final storage = model.imagesStorage;
    if (images.isNotEmpty) {
      if (storage == null || storage.length < images.length) return false;
    }
    return true;
  }

  void _applyProductImages(ProductImagesModel parsed, bool isStorePreviousImage) {
    imagesWithoutColor = [];
    productReturnImageList = [];
    imagesWithColorForUpdate = [];
    imageKeysWithColor = [];
    imageKeysWithoutColor = [];
    colorImageObject.clear();
    productImagesModel = parsed;
    final colorImages = parsed.colorImage ?? const [];
    if (colorImages.isNotEmpty) {
      colorImageObject = List<ColorImage>.from(colorImages);
      if (isStorePreviousImage) {
        previousColorImage = [];
        previousColorImage.addAll(colorImages);
      }
      for (int i = 0; i < colorImages.length; i++) {
        final img = colorImages[i];
        if (img.color != null) {
          imagesWithColorForUpdate.add(img.imageName?.key ?? '');
        }
        if (imagesWithColor.isNotEmpty) {
          for (int index = 0; index < imagesWithColor.length; index++) {
            final retColor = imagesWithColor[index].color;
            if (retColor == null) continue;
            final bb = retColor.contains('#') ? retColor.replaceAll('#', '') : null;
            if (bb == img.color) {
              setStringImage(index, img.imageName?.key ?? '', img.color ?? '',
                  path: img.imageName?.path);
              imageKeysWithColor.add(img.imageName?.key ?? '');
            }
          }
        }
      }
    }
    final pathList = <String>[];
    final keyList = <Map<String, dynamic>>[];
    final colorImagesPaths = <String>{};
    for (final imageModel in imagesWithColor) {
      if (imageModel.colorImage?.imageName?.path != null) {
        colorImagesPaths.add(imageModel.colorImage!.imageName!.path!);
      }
    }
    final images = parsed.images ?? const <ImageFullUrl>[];
    final storage = parsed.imagesStorage ?? const <ImagesStorage>[];
    for (int i = 0; i < images.length; i++) {
      final path = images[i].path;
      if (path == null || path == '') continue;
      if (!colorImagesPaths.contains(path)) pathList.add(path);
      keyList.add({
        "image_name": images[i].key ?? '',
        "storage": storage[i].storage ?? 'public',
      });
      imageKeysWithoutColor.add(images[i].key ?? '');
    }
    imagesWithoutColor.addAll(pathList);
    productReturnImageList?.addAll(keyList);
  }

  void setStringImage(int index, String image, String colorCode, {String? path}) {
    imagesWithColor[index].imageString = image;
    imagesWithColor[index].colorImage = ColorImage(color: colorCode, imageName: ImageFullUrl(key: image, path: path));
  }



  void removeProductImage ({bool isUpdate = false}) {
    _selectedLogoFile = null;
    _selectedCoverFile = null;
    _selectedMetaImageFile = null;
    _selectedCoveredImageFile = null;

    withoutColor = [];
    productReturnImageList = [];
    colorImageObject = [];
    imagesWithColor = [];
    _productImage = [];

    if(isUpdate) {
      notifyListeners();
    }
  }

  Future<void> deleteProductImage(String id, String name, String? color, {bool updateProductImage = true, bool isCheckError = true}) async {
    //_isLoading = true;
    ApiResponse apiResponse = await shopServiceInterface.deleteProductImage(id, name, color);
    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      if(updateProductImage) {
        getProductImage(id);
      }
    } else {
      if(isCheckError) {
        ApiChecker.checkApi(apiResponse);

      }
    }
    notifyListeners();
  }

  void addWithColorImage(String? colorCode, {bool isUpdate = false}) {
    imagesWithColor.add(ImageModel(color: colorCode));

    if(isUpdate) {
      notifyListeners();
    }
  }

  void removeWithColorImage(int index){
    imagesWithColor.removeAt(index);
    notifyListeners();
  }


  void emptyWithColorImage() {
    imagesWithColor = [];
  }



  final List<ColorImage> _deletedColorImageList = [];

  Future<bool> onUploadColorImages({required BuildContext context, required bool isUpdate, required int? productId, required Function callBack}) async {
    _deletedColorImageList.clear();

    if(imagesWithColor.isNotEmpty){
      for(int i = 0; i < imagesWithColor.length; i++) {

        ///get delete productImages before update new Color image
        await onDeleteAllProductImage(isUpdate, productId, i);

        if(imagesWithColor[i].image != null && context.mounted){
          if (!await addProductImage(context, imagesWithColor[i], callBack, index: i, update: isUpdate)) return false;
        }

      }
    }
    return true;
  }

  Future<void> onDeleteAllProductImage(bool update, int? productId, int? index) async {
    // Exit early if conditions aren't met
    if (!update || productId == null || previousColorImage.isEmpty || index != 0) {
      return;
    }

    bool isImageDeleted = false;

    // Iterate over withColor list
    for (var element in imagesWithColor) {
      String? imgColor = element.color?.replaceAll('#', '');

      // Find matching color index
      int i = previousColorImage.indexWhere((v) => v.color == imgColor);

      // Ensure valid index and both image and key are present
      if (i != -1 && previousColorImage[i].imageName?.key != null && element.image != null) {
        isImageDeleted = true;
      }
    }

    // If an image is marked for deletion, update state and delete images

    debugPrint('-------is delete-----$isImageDeleted');
    if (isImageDeleted) {
      final operation = Object();
      _beginOperation(operation);
      notifyListeners();
      try {
        // Perform image deletion
        await Future.forEach(imagesWithColor, (element) async {
          String? imgColor = element.color?.replaceAll('#', '');

          int i = previousColorImage.indexWhere((v) => v.color == imgColor);

          if (i != -1 && previousColorImage[i].imageName?.key != null && element.image != null) {
            _deletedColorImageList.add(previousColorImage[i]);
          }
        });
      } finally {
        _endOperation(operation);
        if (!_disposed) notifyListeners();
      }
    }
  }


  Future<void> onDeleteColorImages(Product product) async {
    if(_deletedColorImageList.isNotEmpty){
      await Future.forEach(_deletedColorImageList, (image) async {
        await deleteProductImage(product.id.toString(), image.imageName!.key!, null, isCheckError: true);

      });
      await getProductImage(product.id.toString());

      _deletedColorImageList.clear();
    }
  }


}
