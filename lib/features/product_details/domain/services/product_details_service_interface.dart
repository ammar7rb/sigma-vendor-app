

import 'dart:io';

abstract class ProductDetailsServiceInterface {
  Future<dynamic> getProductDetails(int? productId);
  Future<HttpClientResponse> previewDownload(String url);
}