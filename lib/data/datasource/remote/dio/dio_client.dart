import 'package:sixvalley_vendor_app/data/session_token_store.dart';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

class DioClient {
  /// Called when the server answers that the signed-in vendor is suspended.
  static void Function()? onAccountSuspended;

  static bool _hasToken(String? value) {
    final trimmed = value?.trim();
    return trimmed != null && trimmed.isNotEmpty && trimmed != 'null';
  }

  final String baseUrl;
  final LoggingInterceptor loggingInterceptor;
  final SharedPreferences sharedPreferences;

  Dio? dio;
  String? token;

  DioClient(this.baseUrl,
      Dio? dioC, {
        required this.loggingInterceptor,
        required this.sharedPreferences,
      }) {
    token = SessionTokenStore.of(sharedPreferences).current;
    dio = dioC ?? Dio();
    dio!
      ..options.baseUrl = baseUrl
      ..options.connectTimeout = const Duration(seconds: 60)
      ..options.receiveTimeout = const Duration(seconds: 60)
      ..httpClientAdapter
      ..options.headers = {
        'Content-Type': 'application/json; charset=UTF-8',
        if (_hasToken(token)) 'Authorization': 'Bearer $token'
      };
    dio!.interceptors.add(loggingInterceptor);
    dio!.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final api = Uri.parse(baseUrl);
      final uri = options.uri;
      if (uri.scheme != api.scheme || uri.host != api.host || uri.port != api.port) {
        options.headers.removeWhere((key, _) => key.toLowerCase() == 'authorization');
      }
      // The server writes notices, messages and errors in the requested language.
      options.headers.putIfAbsent(AppConstants.langKey,
          () => sharedPreferences.getString(AppConstants.languageCode) ?? 'ar');
      handler.next(options);
    }));
    dio!.interceptors.add(InterceptorsWrapper(onError: (error, handler) {
      final body = error.response?.data;
      if (_hasToken(token) &&
          error.requestOptions.headers['Authorization'] == 'Bearer $token' &&
          error.response?.statusCode == 403 &&
          body is Map &&
          body['account_suspended'] == true) {
        onAccountSuspended?.call();
      }
      handler.next(error);
    }));
  }

  Future<Response> get(String uri, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      var response = await dio!.get(
        uri,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
      return response;
    } on SocketException catch (e) {
      throw SocketException(e.toString());
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> post(String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      var response = await dio!.post(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );

      return response;
    } on FormatException {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> postMultipart(String uri, {
    Map<String, dynamic>? data,
    List<MultipartWithKey>? files,
    String? fileKey,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    Map<String, dynamic>? otherFiles
  }) async {

    try {
      // List<MultipartFile> fileList = [];
      //
      // if(files != null) {
      //   for(int i = 0; i < files.length; i++) {
      //     fileList.add(MultipartFile.fromBytes(
      //       await files[i]!.readAsBytes(),
      //       filename: files[i]!.name,
      //     ));
      //   }
      // }



      for(int i = 0; i < (files?.length ?? 0); i++) {
        data?.addAll({files![i].key : files[i].multipartFile});
      }


      // if(files?.isNotEmpty ?? false) {
      //   data?.addAll({
      //     '${fileKey ?? 'image'}[]' : files,
      //   });
      // }

    } catch(e) {
      rethrow;
    }

    try {




      var response = await dio!.post(
        uri,
        // data: data,
        data: FormData.fromMap(data ?? {}),
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
      return response;
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> put(String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      var response = await dio!.put(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
      return response;
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> delete(String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      var response = await dio!.delete(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return response;
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

}

class MultipartWithKey{
  final String key;
  final MultipartFile? multipartFile;

  MultipartWithKey({required this.key, this.multipartFile});


}
