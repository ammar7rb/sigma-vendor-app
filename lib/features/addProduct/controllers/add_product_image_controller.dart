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
      _resetPickedImages();
    }else {
      totalSelectedImages ++;
      if (isLogo) {
        await _pickLogoImage(isAddProduct: isAddProduct);
      } else if(isMeta) {
        await _pickMetaImage();
      } else {
        await _pickCoveredImage(index, update: update);
      }
    }
    notifyListeners();
  }

  void _resetPickedImages() {
    totalSelectedImages--;
    _selectedLogoFile = null;
    _selectedCoverFile = null;
    _selectedMetaImageFile = null;
    _selectedCoveredImageFile = null;
    _productImage = [];
    imagesWithColor =[];
    withoutColor =[];
  }

  Future<void> _pickLogoImage({required bool isAddProduct}) async {
    _selectedLogoFile = await ImageValidationHelper.validateAndPickImage(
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
  }

  Future<void> _pickMetaImage() async {
    _selectedMetaImageFile = await ImageValidationHelper.validateAndPickImage(
      source: ImageSource.gallery,
      context: Get.context!,
    );

    if(_selectedMetaImageFile != null) {
      metaImageModel = ImageModel(type: 'meta', color: '', image: _selectedMetaImageFile);
    }
  }

  Future<void> _pickCoveredImage(int? index, {required bool update}) async {
    _selectedCoveredImageFile = await ImageValidationHelper.validateAndPickImage(
      source: ImageSource.gallery,
      context: Get.context!
    );

    if (_selectedCoveredImageFile != null && index != null) {
      if(update) {
        totalSelectedImages --;
      }
      imagesWithColor[index].image = _selectedCoveredImageFile;
      imagesWithColor[index].type = 'product';
    } else if(_selectedCoveredImageFile != null) {
      withoutColor.add(ImageModel(image: _selectedCoveredImageFile, type: 'product',color: ''));
    }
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
      _showMaxImagesWarning(maxCount);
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
      _setThumbnailFromSelectedImages(selectedImages);
    }

    final imagesToAdd = selectedImages.take(availableSlots < 0 ? 0 : availableSlots).toList();
    _appendAdditionalProductImages(imagesToAdd);

    if (selectedImages.length > imagesToAdd.length) {
      _showMaxImagesWarning(maxCount);
    }

    notifyListeners();
  }

  void _setThumbnailFromSelectedImages(List<XFile> selectedImages) {
    final first = selectedImages.removeAt(0);
    _selectedLogoFile = first;
    thumbnailImageModel = ImageModel(type: 'thumbnail', color: '', image: first);
    if (_selectedMetaImageFile == null) {
      _selectedMetaImageFile = first;
      metaImageModel = ImageModel(type: 'meta', color: '', image: first);
    }
    totalSelectedImages++;
  }

  void _appendAdditionalProductImages(List<XFile> imagesToAdd) {
    withoutColor.addAll(imagesToAdd.map(
      (image) => ImageModel(image: image, type: 'product', color: ''),
    ));
    totalSelectedImages += imagesToAdd.length;
  }

  void _showMaxImagesWarning(int maxCount) {
    showCustomSnackBarWidget(
      '${getTranslated('can_not_select_more_than', Get.context!)} $maxCount',
      Get.context!,
      sanckBarType: SnackBarType.warning,
    );
  }



  bool _canWriteProductImage({
    required int generation,
    int? productId,
    String? expectedProductId,
    Object? owner,
    Object? expectedOwner,
  }) {
    if (_disposed || generation != _imageSessionGeneration) return false;
    final targetId = productId?.toString();
    if (targetId != null) {
      if (_activeProductImageId != null && targetId != _activeProductImageId) {
        return false;
      }
      if (_activeProductImageId == null && expectedProductId != null) {
        return false;
      }
    }
    if (owner != null &&
        _activeProductImageOwner != null &&
        _activeProductImageOwner != owner) {
      return false;
    }
    if (expectedOwner != null && _activeProductImageOwner != expectedOwner) {
      return false;
    }
    return true;
  }

  Future<bool> addProductImage(BuildContext context, ImageModel imageForUpload, Function callback, {bool update =false, int? index, int? productId, Object? owner}) async {
    final bool isColorVariationActive = Provider.of<VariationController>(context, listen: false).attributeList![0].active;
    final int startGeneration = _imageSessionGeneration;
    final String? expectedProductId = productId?.toString() ?? _activeProductImageId;
    final Object? expectedOwner = owner ?? _activeProductImageOwner;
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
      return await _handleProductImageUploadResponse(
        context.mounted ? context : null,
        response,
        callback,
        update: update,
        index: index,
        isColorVariationActive: isColorVariationActive,
        generation: startGeneration,
        productId: productId,
        expectedProductId: expectedProductId,
        owner: owner,
        expectedOwner: expectedOwner,
      );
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
    required int generation,
    int? productId,
    String? expectedProductId,
    Object? owner,
    Object? expectedOwner,
  }) async {
    if (response.response == null || response.response!.statusCode != 200) {
      if (_canWriteProductImage(
          generation: generation,
          productId: productId,
          expectedProductId: expectedProductId,
          owner: owner,
          expectedOwner: expectedOwner)) {
        ApiChecker.checkApi(response);
        _showUploadFailedSnackBar(context);
      }
      return false;
    }
    totalUploaded++;
    final map = _decodeUploadedImageMap(response);
    if (map == null) {
      _showUploadFailedSnackBar(context);
      return false;
    }
    if (!_canWriteProductImage(
        generation: generation,
        productId: productId,
        expectedProductId: expectedProductId,
        owner: owner,
        expectedOwner: expectedOwner)) {
      return false;
    }
    return _commitUploadedImageMap(
      context,
      map,
      callback,
      update: update,
      index: index,
      isColorVariationActive: isColorVariationActive,
    );
  }

  bool _commitUploadedImageMap(
    BuildContext? context,
    Map<String, dynamic> map,
    Function callback, {
    required bool update,
    required int? index,
    required bool isColorVariationActive,
  }) {
    final name = map["image_name"];
    final type = map["type"];
    if (name is! String || name.trim().isEmpty || type is! String) {
      _showUploadFailedSnackBar(context);
      return false;
    }
    try {
      _applyUploadedImageMap(map,
          name: name,
          type: type,
          update: update,
          index: index,
          isColorVariationActive: isColorVariationActive);
    } catch (_) {
      _showUploadFailedSnackBar(context);
      return false;
    }
    callback(true, name, type,
        map['color_image'] is Map ? map['color_image']['color'] : null);
    notifyListeners();
    return true;
  }

  void _showUploadFailedSnackBar(BuildContext? context) {
    final target = (context != null && context.mounted) ? context : Get.context;
    if (target != null && target.mounted) {
      showCustomSnackBarWidget(getTranslated('image_upload_failed', target), target);
    }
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
      _upsertUpdatedColorImage(colorImage['color'], name, map['storage']);
    } else {
      colorImageObject.add(ColorImage(
        color: colorImage is Map ? colorImage['color'] : null,
        imageName: ImageFullUrl(key: name),
        storage: map['storage'],
      ));
    }
  }

  void _upsertUpdatedColorImage(
      dynamic previousColor, String? name, dynamic storage) {
    final imageIndex =
        colorImageObject.indexWhere((v) => v.color == previousColor);
    if (imageIndex != -1) {
      colorImageObject[imageIndex] = ColorImage(
        color: previousColor,
        imageName: ImageFullUrl(key: name),
        storage: storage,
      );
    } else if (imagesWithColor
            .indexWhere((v) => v.color == previousColor) ==
        -1) {
      colorImageObject.add(ColorImage(
        color: previousColor,
        imageName: ImageFullUrl(key: name),
        storage: storage,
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
  int _imageSessionGeneration = 0;
  String? _latestProductImageId;
  Object? _latestProductImageOwner;
  Object? _latestProductImageOperation;
  String? _activeProductImageId;
  Object? _activeProductImageOwner;
  String? _loadedProductImageId;
  Object? _loadedProductImageOwner;
  bool _disposed = false;

  String? get activeProductImageId => _activeProductImageId;
  String? get loadedProductImageId => _loadedProductImageId;

  bool imagesBelongToProduct(int? productId, {Object? owner}) {
    if (productId == null) return false;
    final id = productId.toString();
    if (_loadedProductImageId != id) return false;
    if (_activeProductImageId != null && _activeProductImageId != id) {
      return false;
    }
    if (owner != null &&
        _activeProductImageOwner != null &&
        _activeProductImageOwner != owner) {
      return false;
    }
    return true;
  }

  List<Map<String, dynamic>> productReturnImageListFor(int? productId) {
    if (productId == null) {
      return List<Map<String, dynamic>>.from(productReturnImageList ?? const []);
    }
    final id = productId.toString();
    if (_loadedProductImageId != null && _loadedProductImageId != id) {
      return <Map<String, dynamic>>[];
    }
    if (_activeProductImageId != null && _activeProductImageId != id) {
      return <Map<String, dynamic>>[];
    }
    return List<Map<String, dynamic>>.from(productReturnImageList ?? const []);
  }

  List<ColorImage> colorImageObjectFor(int? productId) {
    if (productId == null) return List<ColorImage>.from(colorImageObject);
    final id = productId.toString();
    if (_loadedProductImageId != null && _loadedProductImageId != id) {
      return <ColorImage>[];
    }
    if (_activeProductImageId != null && _activeProductImageId != id) {
      return <ColorImage>[];
    }
    return List<ColorImage>.from(colorImageObject);
  }

  void clearLoadedProductImages({bool notify = false}) {
    imagesWithoutColor = [];
    productImagesModel = null;
    productReturnImageList = [];
    imagesWithColorForUpdate = [];
    imageKeysWithColor = [];
    imageKeysWithoutColor = [];
    colorImageObject = [];
    previousColorImage = [];
    _deletedColorImageList.clear();
    _loadedProductImageId = null;
    _loadedProductImageOwner = null;
    if (notify && !_disposed) notifyListeners();
  }

  void beginProductImageSession({
    required Object owner,
    String? productId,
    bool notify = false,
  }) {
    final bool sameSession = _activeProductImageOwner == owner &&
        _activeProductImageId == productId &&
        productId != null;
    _productImageRequestSerial++;
    if (!sameSession) {
      _imageSessionGeneration++;
    }
    final operation = _latestProductImageOperation;
    _latestProductImageOperation = null;
    if (operation != null) _endOperation(operation);
    _latestProductImageId = null;
    _latestProductImageOwner = owner;
    _activeProductImageId = productId;
    _activeProductImageOwner = owner;
    bool clearedImages = false;
    if (productId == null ||
        (_loadedProductImageId != null && _loadedProductImageId != productId) ||
        (_loadedProductImageOwner != null &&
            _loadedProductImageOwner != owner &&
            _loadedProductImageId != productId)) {
      clearedImages = _hasLoadedImageData;
      clearLoadedProductImages(notify: false);
    }
    if ((operation != null || clearedImages) && notify && !_disposed) {
      notifyListeners();
    }
  }

  bool get _hasLoadedImageData =>
      imagesWithoutColor.isNotEmpty ||
      productImagesModel != null ||
      (productReturnImageList?.isNotEmpty ?? false) ||
      colorImageObject.isNotEmpty ||
      previousColorImage.isNotEmpty ||
      imageKeysWithColor.isNotEmpty ||
      imageKeysWithoutColor.isNotEmpty ||
      imagesWithColorForUpdate.isNotEmpty;

  void invalidatePendingProductImageRequests(
      {Object? owner, bool notify = true}) {
    if (owner != null &&
        ((_latestProductImageOwner != null &&
                _latestProductImageOwner != owner) ||
            (_activeProductImageOwner != null &&
                _activeProductImageOwner != owner))) {
      return;
    }
    _productImageRequestSerial++;
    _imageSessionGeneration++;
    _latestProductImageId = null;
    _latestProductImageOwner = null;
    _activeProductImageId = null;
    _activeProductImageOwner = null;
    clearLoadedProductImages(notify: false);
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
    _imageSessionGeneration++;
    _latestProductImageId = null;
    _latestProductImageOwner = null;
    _latestProductImageOperation = null;
    _activeProductImageId = null;
    _activeProductImageOwner = null;
    _loadedProductImageId = null;
    _loadedProductImageOwner = null;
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
    final bool switchingProduct =
        (_activeProductImageId != null && _activeProductImageId != id) ||
            (_loadedProductImageId != null && _loadedProductImageId != id);
    if (switchingProduct) {
      _imageSessionGeneration++;
      clearLoadedProductImages(notify: false);
    }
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
      await _executeProductImageLoad(
        id,
        requestSerial: requestSerial,
        isStorePreviousImage: isStorePreviousImage,
        owner: owner,
      );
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

  Future<void> _executeProductImageLoad(
    String id, {
    required int requestSerial,
    required bool isStorePreviousImage,
    Object? owner,
  }) async {
    ApiResponse apiResponse;
    try {
      apiResponse = await shopServiceInterface.getProductImage(id);
    } catch (_) {
      if (!_isCurrentProductImageRequest(requestSerial, id)) return;
      ApiChecker.checkApi(ApiResponse.withError(_imageLoadErrorMessage()));
      return;
    }
    if (!_isCurrentProductImageRequest(requestSerial, id)) return;
    if (apiResponse.response == null || apiResponse.response!.statusCode != 200) {
      ApiChecker.checkApi(apiResponse);
      return;
    }
    final parsed = _parseValidatedProductImages(apiResponse.response!.data);
    if (parsed == null) {
      ApiChecker.checkApi(ApiResponse.withError(_imageLoadErrorMessage()));
      return;
    }
    _applyProductImages(parsed, isStorePreviousImage, productId: id, owner: owner);
  }

  ProductImagesModel? _parseValidatedProductImages(dynamic data) {
    if (data is! Map) return null;
    final map = Map<String, dynamic>.from(data);
    if (!map.containsKey('images_full_url') ||
        !map.containsKey('color_images_full_url') ||
        !map.containsKey('images')) {
      return null;
    }
    if (map['images_full_url'] is! List || map['color_images_full_url'] is! List) {
      return null;
    }
    final rawImages = map['images'];
    if (rawImages != null && rawImages is! List) return null;
    if (map['color_image'] != null && map['color_image'] is! List) return null;
    try {
      final parsed = ProductImagesModel.fromJson(map);
      return _validProductImagesModel(parsed) ? parsed : null;
    } catch (_) {
      return null;
    }
  }

  bool _validProductImagesModel(ProductImagesModel model) {
    final images = model.images;
    final colorImages = model.colorImage;
    if (images == null || colorImages == null) return false;
    final storage = model.imagesStorage;
    if (images.isEmpty) {
      return storage == null || storage.isEmpty;
    }
    if (storage == null || storage.length != images.length) return false;
    return true;
  }

  void _applyProductImages(
    ProductImagesModel parsed,
    bool isStorePreviousImage, {
    required String productId,
    Object? owner,
  }) {
    imagesWithoutColor = [];
    productReturnImageList = [];
    imagesWithColorForUpdate = [];
    imageKeysWithColor = [];
    imageKeysWithoutColor = [];
    colorImageObject.clear();
    _deletedColorImageList.clear();
    productImagesModel = parsed;
    _loadedProductImageId = productId;
    _loadedProductImageOwner = owner;
    _applyParsedColorImages(parsed.colorImage ?? const [], isStorePreviousImage);
    _applyParsedStandardImages(parsed);
  }

  void _applyParsedColorImages(
      List<ColorImage> colorImages, bool isStorePreviousImage) {
    if (colorImages.isEmpty) return;
    colorImageObject = List<ColorImage>.from(colorImages);
    if (isStorePreviousImage) {
      previousColorImage = List<ColorImage>.from(colorImages);
    }
    for (final img in colorImages) {
      if (img.color != null) {
        imagesWithColorForUpdate.add(img.imageName?.key ?? '');
      }
      for (int index = 0; index < imagesWithColor.length; index++) {
        final retColor = imagesWithColor[index].color;
        if (retColor == null) continue;
        final normalized =
            retColor.contains('#') ? retColor.replaceAll('#', '') : null;
        if (normalized == img.color) {
          setStringImage(index, img.imageName?.key ?? '', img.color ?? '',
              path: img.imageName?.path);
          imageKeysWithColor.add(img.imageName?.key ?? '');
        }
      }
    }
  }

  void _applyParsedStandardImages(ProductImagesModel parsed) {
    final colorImagesPaths = <String>{
      for (final imageModel in imagesWithColor)
        if (imageModel.colorImage?.imageName?.path != null)
          imageModel.colorImage!.imageName!.path!,
    };
    final images = parsed.images ?? const <ImageFullUrl>[];
    final storage = parsed.imagesStorage ?? const <ImagesStorage>[];
    for (int i = 0; i < images.length; i++) {
      final path = images[i].path;
      if (path == null || path.isEmpty) continue;
      if (!colorImagesPaths.contains(path)) imagesWithoutColor.add(path);
      productReturnImageList?.add({
        "image_name": images[i].key ?? '',
        "storage": storage[i].storage ?? 'public',
      });
      imageKeysWithoutColor.add(images[i].key ?? '');
    }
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
    imagesWithColor = [];
    _productImage = [];
    clearLoadedProductImages(notify: false);

    if(isUpdate) {
      notifyListeners();
    }
  }

  bool _canDeleteProductImage(String id, String name, {Object? owner}) {
    if (_disposed || id.trim().isEmpty || id == 'null' || name.trim().isEmpty) {
      return false;
    }
    if (_activeProductImageId != null && _activeProductImageId != id) {
      return false;
    }
    if (_loadedProductImageId != null && _loadedProductImageId != id) {
      return false;
    }
    if (owner != null &&
        _activeProductImageOwner != null &&
        _activeProductImageOwner != owner) {
      return false;
    }
    if (_activeProductImageOwner != null && _loadedProductImageId == null) {
      return false;
    }
    return true;
  }

  Future<void> deleteProductImage(String id, String name, String? color, {bool updateProductImage = true, bool isCheckError = true, Object? owner}) async {
    if (!_canDeleteProductImage(id, name, owner: owner)) return;
    final startGeneration = _imageSessionGeneration;
    final operation = Object();
    _beginOperation(operation);
    notifyListeners();
    try {
      final ApiResponse apiResponse =
          await shopServiceInterface.deleteProductImage(id, name, color);
      if (_disposed || startGeneration != _imageSessionGeneration) return;
      if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
        if (updateProductImage) {
          await getProductImage(id, owner: owner);
        }
      } else if (isCheckError) {
        ApiChecker.checkApi(apiResponse);
      }
    } finally {
      _endOperation(operation);
      if (!_disposed) notifyListeners();
    }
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

  Future<bool> onUploadColorImages({required BuildContext context, required bool isUpdate, required int? productId, required Function callBack, Object? owner}) async {
    final startGeneration = _imageSessionGeneration;
    _deletedColorImageList.clear();

    if (imagesWithColor.isNotEmpty) {
      for (int i = 0; i < imagesWithColor.length; i++) {
        if (_disposed || startGeneration != _imageSessionGeneration) {
          return false;
        }
        ///get delete productImages before update new Color image
        await onDeleteAllProductImage(isUpdate, productId, i);
        if (_disposed || startGeneration != _imageSessionGeneration) {
          return false;
        }
        if (imagesWithColor[i].image != null && context.mounted) {
          if (!await addProductImage(
            context,
            imagesWithColor[i],
            callBack,
            index: i,
            update: isUpdate,
            productId: productId,
            owner: owner,
          )) {
            return false;
          }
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

    bool isImageDeleted = _hasColoredImageMarkedForDeletion();

    // If an image is marked for deletion, update state and delete images

    debugPrint('-------is delete-----$isImageDeleted');
    if (isImageDeleted) {
      final operation = Object();
      _beginOperation(operation);
      notifyListeners();
      try {
        // Perform image deletion
        await Future.forEach(imagesWithColor, _collectDeletedColorImage);
      } finally {
        _endOperation(operation);
        if (!_disposed) notifyListeners();
      }
    }
  }

  bool _hasColoredImageMarkedForDeletion() {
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
    return isImageDeleted;
  }

  Future<void> _collectDeletedColorImage(ImageModel element) async {
    String? imgColor = element.color?.replaceAll('#', '');

    int i = previousColorImage.indexWhere((v) => v.color == imgColor);

    if (i != -1 && previousColorImage[i].imageName?.key != null && element.image != null) {
      _deletedColorImageList.add(previousColorImage[i]);
    }
  }

  Future<void> onDeleteColorImages(Product product) async {
    if(_deletedColorImageList.isNotEmpty){
      final colorImages = List<ColorImage>.from(_deletedColorImageList);
      await Future.forEach(colorImages, (image) async {
        await deleteProductImage(product.id.toString(), image.imageName!.key!, null, isCheckError: true);

      });
      await getProductImage(product.id.toString());

      _deletedColorImageList.clear();
    }
  }


}
