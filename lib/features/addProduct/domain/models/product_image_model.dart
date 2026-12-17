import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/models/image_model.dart';

class ProductImagesModel {
  List<ImagesStorage>? imagesStorage;
  List<ImagesStorage>? colorImagesStorage;
  List<ImageFullUrl>? images;
  List<ColorImage>? colorImage;

  ProductImagesModel({this.images, this.colorImage, this.colorImagesStorage, this.imagesStorage});

  ProductImagesModel.fromJson(Map<String, dynamic> json) {
    _readImageUrls(json);
    _readStoredImages(json);
    _readStoredColorImages(json);
  }

  void _readImageUrls(Map<String, dynamic> json) {
    final rawImages = json['images_full_url'];
    if (rawImages != null) {
      if (rawImages is! List) {
        throw const FormatException('images_full_url must be a list');
      }
      images = <ImageFullUrl>[];
      for (final v in rawImages) {
        if (v is! Map) {
          throw const FormatException('images_full_url item must be a map');
        }
        images!.add(ImageFullUrl.fromJson(Map<String, dynamic>.from(v)));
      }
    }

    final rawColorImages = json['color_images_full_url'];
    if (rawColorImages != null) {
      if (rawColorImages is! List) {
        throw const FormatException('color_images_full_url must be a list');
      }
      colorImage = <ColorImage>[];
      for (final v in rawColorImages) {
        if (v is! Map) {
          throw const FormatException('color_images_full_url item must be a map');
        }
        colorImage!.add(ColorImage.fromJson(Map<String, dynamic>.from(v)));
      }
    }
  }

  void _readStoredImages(Map<String, dynamic> json) {
    final raw = json['images'];
    if (raw == null) return;
    if (raw is! List) {
      throw const FormatException('images must be a list');
    }
    imagesStorage = _parseStorageEntries(raw);
  }

  void _readStoredColorImages(Map<String, dynamic> json) {
    final raw = json['color_image'];
    if (raw == null) return;
    if (raw is! List) {
      throw const FormatException('color_image must be a list');
    }
    colorImagesStorage = _parseStorageEntries(raw);
  }

  List<ImagesStorage> _parseStorageEntries(List<dynamic> raw) {
    final result = <ImagesStorage>[];
    for (final v in raw) {
      if (v is String) {
        result.add(ImagesStorage(imageName: v, storage: 'public'));
      } else if (v is Map) {
        result.add(ImagesStorage.fromJson(Map<String, dynamic>.from(v)));
      } else {
        throw const FormatException('image storage entry must be a string or map');
      }
    }
    return result;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['images'] = images;
    if (colorImage != null) {
      data['color_images_full_url'] = colorImage!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}


class ImagesStorage {
  String? imageName;
  String? storage;

  ImagesStorage({this.imageName, this.storage});

  ImagesStorage.fromJson(Map<String, dynamic> json) {
    imageName = json['image_name'];
    storage = json['storage'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['image_name'] = imageName;
    data['storage'] = storage;
    return data;
  }
}

