import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:open_file_manager/open_file_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_snackbar_widget.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product_details/domain/services/product_details_service_interface.dart';
import 'package:sixvalley_vendor_app/helper/api_checker.dart';
import 'package:sixvalley_vendor_app/helper/product_helper.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/main.dart';

class ProductDetailsController extends ChangeNotifier {
  final ProductDetailsServiceInterface productDetailsServiceInterface;
  ProductDetailsController({required this.productDetailsServiceInterface});

  bool _isLoading = false;
  bool get isLoading => _isLoading;
  Product? _productDetails;
  Product? get productDetails => _productDetails;
  bool _isDownloadLoading = false;
  bool get isDownloadLoading => _isDownloadLoading;

  bool _isShowMoreActive = false;
  String? _visibleProductDescription;
  String? get visibleProductDescription => _visibleProductDescription;

  Future<void> getProductDetails(int? productId) async {
    _isLoading = true;
    ApiResponse apiResponse =
        await productDetailsServiceInterface.getProductDetails(productId);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _productDetails = Product.fromJson(apiResponse.response!.data);
      _isLoading = false;
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }

  static const List<String> _previewFileTypes = [
    '.txt',
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.bmp',
    '.webp',
    '.mp3',
    '.wav',
    '.ogg',
    '.m4a',
    '.aac',
    '.mp4',
    '.avi',
    '.mkv',
    '.webm',
    '.3gp',
    '.pdf',
    '.doc'
  ];

  Future<void> _ensureStoragePermission() async {
    var status = await Permission.storage.status;
    if (!status.isGranted) {
      await Permission.storage.request();
    }
  }

  void previewDownload(
      {required String url,
      required String fileName,
      bool isIos = false}) async {
    _isDownloadLoading = true;
    notifyListeners();

    try {
      await _ensureStoragePermission();
      if (isIos) {
        await _downloadPreviewOnIos(url, fileName);
      } else {
        await _downloadPreviewOnOtherPlatform(url, fileName, _previewFileTypes);
      }
    } catch (_) {
      final context = Get.context;
      if (context != null && context.mounted) {
        showCustomSnackBarWidget(getTranslated('product_download_failed', context), context);
      }
    } finally {
      _isDownloadLoading = false;
      notifyListeners();
    }
  }

  Future<void> _downloadPreviewOnIos(String url, String fileName) async {
    HttpClientResponse apiResponse =
        await productDetailsServiceInterface.previewDownload(url);
    if (apiResponse.statusCode == 200) {
      Directory downloadDirectory;

      if (Platform.isIOS) {
        downloadDirectory = await getApplicationDocumentsDirectory();
      } else {
        downloadDirectory = Directory('/storage/emulated/0/Download');
        if (!await downloadDirectory.exists()) {
          downloadDirectory = (await getExternalStorageDirectory())!;
        }
      }

      String filePathName = "${downloadDirectory.path}/$fileName";
      File savedFile = File(filePathName);
      bool fileExists = await savedFile.exists();

      if (fileExists) {
        ScaffoldMessenger.of(Get.context!).showSnackBar(
            SnackBar(content: Text(getTranslated('file_already_downloaded', Get.context!) ?? '')));
        _isDownloadLoading = false;
      } else {
        await _savePreview(apiResponse, savedFile);
        showCustomSnackBarWidget(
            getTranslated('product_downloaded_successfully', Get.context!),
            Get.context!,
            isError: false);

        _isDownloadLoading = false;
        Navigator.of(Get.context!).pop();
      }
    } else {
      _handlePreviewDownloadFailure();
    }
  }

  Future<void> _savePreview(HttpClientResponse response, File file) async {
    final bytes = <int>[];
    await for (final chunk in response) {
      bytes.addAll(chunk);
    }
    await file.writeAsBytes(bytes);
  }

  void _handlePreviewDownloadFailure() {
    _isDownloadLoading = false;

    showCustomSnackBarWidget(
        getTranslated('product_download_failed', Get.context!),
        Get.context!);
    Navigator.of(Get.context!).pop();
  }

  Future<void> _downloadPreviewOnOtherPlatform(
      String url, String fileName, List<String> fileTypes) async {
    Directory downloadDirectory = Directory('/storage/emulated/0/Download');
    String filePathName = "${downloadDirectory.path}/$fileName";
    File savedFile = File(filePathName);
    bool fileExists = await savedFile.exists();

    if (fileExists) {
      showCustomSnackBarWidget(
          getTranslated('file_already_downloaded', Get.context!),
          Get.context!);
    } else {
      await _enqueuePreviewDownload(
          url, fileName, fileTypes, downloadDirectory);
    }
    _isDownloadLoading = false;
  }

  Future<void> _enqueuePreviewDownload(String url, String fileName,
      List<String> fileTypes, Directory downloadDirectory) async {
    var selectedFolderType = AndroidFolderType.download;
    String? task = await FlutterDownloader.enqueue(
      url: url,
      savedDir: downloadDirectory.path,
      fileName: fileName,
      showNotification: true,
      saveInPublicStorage: true,
      openFileFromNotification: true,
    );

    if (task != null) {
      if (!fileTypes.contains(ProductHelper.getFileExtension(fileName))) {
        showCustomSnackBarWidget(
            getTranslated('product_downloaded_successfully', Get.context!),
            Get.context!,
            isError: false);
        await openFileManager(
          androidConfig: AndroidConfig(
            folderType: selectedFolderType,
          ),
          iosConfig: IosConfig(
            folderPath: '',
          ),
        );
      } else {
        Navigator.of(Get.context!).pop();
      }
    } else {
      showCustomSnackBarWidget(
          getTranslated('product_download_failed', Get.context!),
          Get.context!);
      Navigator.of(Get.context!).pop();
    }
  }

  void updateVisibleProductDescription(String description,
      {bool isInitialize = false, bool isUpdate = true}) {
    if (isInitialize) {
      _isShowMoreActive = false;
    }

    if (description.length > 300) {
      _isShowMoreActive = !_isShowMoreActive;
    }

    if (description.length > 300 && _isShowMoreActive) {
      _visibleProductDescription =
          '${description.substring(0, 300)} <span style="color: cornflowerblue;  font-size: 12px;"> ... Show more</span>';
    } else if (description.length > 300 && !_isShowMoreActive) {
      _visibleProductDescription =
          '${description.trim()} <span style="color: cornflowerblue; font-size: 12px;"> Show less</span>';
    } else {
      _visibleProductDescription = description;
    }

    if (isUpdate) {
      notifyListeners();
    }
  }
}
