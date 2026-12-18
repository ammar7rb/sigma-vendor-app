
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/exception/api_error_handler.dart';
import 'package:sixvalley_vendor_app/data/model/response/base/api_response.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/domain/model/delivery_man_body.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/domain/repositories/delivery_man_repository_interface.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart';
import 'package:http/http.dart' as http;

class DeliveryManRepository implements DeliveryManRepositoryInterface{
  final DioClient? dioClient;
  DeliveryManRepository({required this.dioClient});

  @override
  Future<ApiResponse> getDeliveryManList() async {
    try {
      final response = await dioClient!.get(AppConstants.getDeliveryManUri);
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> deliveryManWithdrawList(int offset, String status) async {
    try {
      final response = await dioClient!.get('${AppConstants.deliveryManWithdrawList}?limit=10&offset=$offset&status=$status');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> getDeliveryManReviewList(int offset, int? id) async {
    try {
      final response = await dioClient!.get('${AppConstants.deliveryManReviewList}$id?limit=10&offset=$offset');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> deliveryManWithdrawDetails(int? id) async {
    try {
      final response = await dioClient!.get('${AppConstants.deliveryManWithdrawDetails}$id');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> deliveryManWithdrawApprovedDenied(int? id, String note, int approved) async {
    try {
      final response = await dioClient!.post(AppConstants.deliveryManWithdrawApprovedRejected,
          data: {
            '_method':"put",
            'id':id,
            'note':note,
            'approved':approved
          });
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> deliveryManSearchList(int offset, String search) async {
    try {
      final response = await dioClient!.get('${AppConstants.deliveryManListUri}?limit=10&offset=$offset&search=$search');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> deliveryManDetails(int? deliveryManId) async {
    try {
      final response = await dioClient!.get('${AppConstants.deliveryManDetails}$deliveryManId');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> deliveryManOrderList(int offset, int? deliverymanId) async {
    try {
      final response = await dioClient!.get('${AppConstants.deliveryManOrderHistory}$deliverymanId?limit=10&offset=$offset');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> deliveryManEarningList(int offset, int? deliverymanId) async {
    try {
      final response = await dioClient!.get('${AppConstants.deliveryManEarning}$deliverymanId?limit=10&offset=$offset');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> getTopDeliveryManList() async {
    try {
      final response = await dioClient!.get(AppConstants.topDeliveryMan);
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }


  @override
  Future<ApiResponse> deliveryManStatusOnOff(int? id, int status) async {
    try {
      final response = await dioClient!.post(AppConstants.deliveryManStatusOnOff,
          data: {
            'id' : id,
            'status' : status
      });
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> collectCashFromDeliveryMan(int? deliveryManId, String amount) async {
    try {
      if (kDebugMode) {
        print('Courier request prepared');
      }
      final response = await dioClient!.post(AppConstants.collectCashFromDeliveryMan,
          data: {'deliveryman_id' : deliveryManId, 'amount': amount});
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> deleteDeliveryMan(int? deliveryManId) async {
    try {
      final response = await dioClient!.get('${AppConstants.deleteDeliveryman}$deliveryManId');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> getDeliverymanOrderHistoryLog(int? orderId) async {
    try {
      final response = await dioClient!.get('${AppConstants.deliveryManOrderChangeLog}$orderId');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponse> addNewDeliveryMan(XFile? profileImage, List<XFile?> identityImage, DeliveryManBody deliveryManBody,String token,{bool isUpdate = false}) async {
    try {
      http.MultipartRequest request = _buildDeliveryManRequest(deliveryManBody, isUpdate);
      request.headers.addAll(<String,String>{'Authorization': 'Bearer $token'});
      await _addProfileImage(request, profileImage);
      await _addIdentityImages(request, identityImage);
      request.fields.addAll(_deliveryManFields(deliveryManBody, isUpdate));
      if (kDebugMode) {
        print('Delivery man repository request prepared');
      }

      http.StreamedResponse response = await request.send();
      var res = await http.Response.fromStream(response);
      if (kDebugMode) {
        print('Delivery man repository response received');
      }

      return ApiResponse.withSuccess(Response(statusCode: response.statusCode,
          requestOptions: RequestOptions(path: ''), statusMessage: response.reasonPhrase, data: res.body));
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
  }

  http.MultipartRequest _buildDeliveryManRequest(DeliveryManBody deliveryManBody, bool isUpdate) {
    return http.MultipartRequest('POST', Uri.parse(
        isUpdate?
        '${AppConstants.baseUrl}${AppConstants.updateDeliveryMan}/${deliveryManBody.id}':
        '${AppConstants.baseUrl}${AppConstants.addDeliveryMan}'
    )
    );
  }

  Future<void> _addProfileImage(http.MultipartRequest request, XFile? profileImage) async {
    if(profileImage != null) {
      Uint8List list = await profileImage.readAsBytes();
      var part = http.MultipartFile('image', profileImage.readAsBytes().asStream(), list.length, filename: basename(profileImage.path));
      request.files.add(part);
    }
  }

  Future<void> _addIdentityImages(http.MultipartRequest request, List<XFile?> identityImage) async {
    if(identityImage.isNotEmpty) {
      if (kDebugMode) {
        print('Courier request prepared');
      }

      for(int i = 0; i< identityImage.length; i++){
        Uint8List list = await identityImage[i]!.readAsBytes();
        var part = http.MultipartFile(
            'identity_image[]', identityImage[i]!.readAsBytes().asStream(),
            list.length,
            filename: basename(identityImage[i]!.path),
        );
        request.files.add(part);
      }
    }
  }

  Map<String, String> _deliveryManFields(DeliveryManBody deliveryManBody, bool isUpdate) {
    Map<String, String> fields = {};
    fields.addAll(<String, String>{
      'f_name': deliveryManBody.fName!,
      'l_name': deliveryManBody.lName!,
      'address': deliveryManBody.address!,
      'phone': deliveryManBody.phone!,
      'email': deliveryManBody.email!,
      'country_code' : deliveryManBody.countryCode!,
      'identity_number' : deliveryManBody.identityNumber!,
      'identity_type' : deliveryManBody.identityType!,
      'password': deliveryManBody.password!,
      'confirm_password': deliveryManBody.confirmPassword!,
      '_method': isUpdate? 'put': 'post'

    });
    return fields;
  }

  @override
  Future<ApiResponse> getDeliveryManCollectedCashList(int? id, int offset) async {
    try {
      final response = await dioClient!.get('${AppConstants.deliveryManCollectedCashList}$id?limit=10&offset=$offset');
      return ApiResponse.withSuccess(response);
    } catch (e) {
      return ApiResponse.withError(ApiErrorHandler.getMessage(e));
    }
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