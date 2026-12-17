import 'package:sixvalley_vendor_app/data/session_token_store.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/exception/api_error_handler.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/shop_model.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/vacation_model.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/models/withdrawal_method_model.dart';
import 'package:sixvalley_vendor_app/features/shop/domain/repositories/shop_repository_interface.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';
import 'package:http/http.dart' as http;

class ShopRepository implements ShopRepositoryInterface{
  final DioClient? dioClient;
  final SharedPreferences? sharedPreferences;
  ShopRepository({required this.dioClient, required this.sharedPreferences});

  @override
  Future<ApiResponse> getShop() async {
    try {
      final response = await dioClient!.get(AppConstants.shopUri);
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<http.StreamedResponse> updateShop(ShopModel userInfoModel,  File? file, XFile? shopBanner, XFile? secondaryBanner, XFile? offerBanner,
      {String? minimumOrderAmount, String? freeDeliveryStatus, String? freeDeliveryOverAmount,  String? taxIdentificationNumber, String? tinExpireDate, String? stockLimit, XFile? tinCertificate}) async {
    final preferences = sharedPreferences;
    final token = preferences == null ? null : SessionTokenStore.of(preferences).current;
    if (token == null || token.isEmpty || token == 'null') {
      throw StateError('Shop update requires an authenticated vendor');
    }
    final request = http.MultipartRequest(
        'POST', Uri.parse('${AppConstants.baseUrl}${AppConstants.shopUpdate}'));
    request.headers['Authorization'] = 'Bearer $token';
    request.fields.addAll({
      '_method': 'put',
      if (userInfoModel.name != null) 'name': userInfoModel.name!,
      if (userInfoModel.address != null) 'address': userInfoModel.address!,
      if (userInfoModel.contact != null) 'contact': userInfoModel.contact!,
      if (minimumOrderAmount != null) 'minimum_order_amount': minimumOrderAmount,
      if (freeDeliveryStatus != null) 'free_delivery_status': freeDeliveryStatus,
      if (freeDeliveryOverAmount != null) 'free_delivery_over_amount': freeDeliveryOverAmount,
      if (taxIdentificationNumber != null) 'tax_identification_number': taxIdentificationNumber,
      if (tinExpireDate != null) 'tin_expire_date': tinExpireDate,
      if (stockLimit != null) 'stock_limit': stockLimit,
    });
    final attachments = {
      if (file != null) 'logo': XFile(file.path),
      'banner': shopBanner,
      'bottom_banner': secondaryBanner,
      'offer_banner': offerBanner,
      'tin_certificate': tinCertificate,
    };
    for (final entry in attachments.entries) {
      final attachment = entry.value;
      if (attachment == null) continue;
      request.files.add(http.MultipartFile.fromBytes(
          entry.key, await attachment.readAsBytes(), filename: attachment.name));
    }
    return request.send();
  }

  @override
  Future<ApiResponse> vacation(VacationModel vacationModel) async {
    try {
      final response = await dioClient!.post(
        AppConstants.vacation,
        data: vacationModel
      );
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> temporaryClose(int status) async {
    try {
      final response = await dioClient!.post(AppConstants.temporaryClose,data: {
        '_method' : "put",
        'status' : status
      });
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }


  @override
  Future<ApiResponse> getPaymentWithdrawalMethodList() async {
    try {
      final response = await dioClient!.get(AppConstants.paymentWithdrawalMethodList);
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }



  @override
  Future<ApiResponse> addPaymentInfo (WithdrawAddModel withdrawAddModel, bool isUpdate) async {
    try {
      final response = await dioClient!.post(
        isUpdate ? AppConstants.paymentInformationUpdate :
        AppConstants.paymentInformationAdd,
        data: withdrawAddModel
      );
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> getPaymentInfoList(int? offset) async {
    try {
      final response = await dioClient!.get('${AppConstants.paymentInformationList}?limit=10&offset=$offset');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> updateConfigStatus(bool status, int id) async {
    try {
      final response = await dioClient!.post(AppConstants.paymentInformationStatusUpdate,
        data: {
          "id" : id,
          "status" : status
        }
      );
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }


  @override
  Future<ApiResponse> deletePaymentMethod(int id) async {
    try {
      final response = await dioClient!.get(
        '${AppConstants.paymentInformationDelete}?id=$id',
      );
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> setDefaultPaymentMethod(int id) async {
    try {
      final response = await dioClient!.post(
        AppConstants.paymentInformationDefault,
        data: {"id" : id}
      );
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> updateSetupGuideApp(String key, int value) async {
    try {
      final response = await dioClient!.post(AppConstants.updateSetupGuideApp, data: {
        'key' : key,
        'value' : value
      });
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }


  @override
  Future<HttpClientResponse> downloadTinCertificate (String? url) async {
    HttpClient client = HttpClient();
    final response = await client.getUrl(Uri.parse(url!)).then((HttpClientRequest request) {
      return request.close();
    });
    return response;
  }


  @override
  Future add(value) {
    // TODO: implement add
    throw UnimplementedError();
  }

  @override
  Future delete(int id) {
    // TODO: implement delete
    throw UnimplementedError();
  }

  @override
  Future get(String id) {
    // TODO: implement get
    throw UnimplementedError();
  }

  @override
  Future getList({int? offset = 1}) {
    // TODO: implement getList
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    // TODO: implement update
    throw UnimplementedError();
  }


}