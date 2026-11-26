import 'dart:io';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';

abstract class ProductDetailsRepositoryInterface {
  Future<ApiResponse> getProductDetails(int? productId);
  Future<HttpClientResponse> previewDownload(String url);
}