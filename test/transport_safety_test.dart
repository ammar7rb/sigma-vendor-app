import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/exception/api_error_handler.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('only the API origin receives session credentials', () async {
    SharedPreferences.setMockInitialValues({AppConstants.token: 'mock'});
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    final client = DioClient('https://api.example.test', dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance());
    final sent = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      sent.add(request);
      handler.resolve(Response(requestOptions: request, statusCode: 200));
    }));
    await client.get('/api/v1/config');
    await client.get('https://other.example.test/file');
    await client.get('http://api.example.test/file');
    await client.get('https://api.example.test:8443/file');
    expect(sent.first.headers.containsKey('Authorization'), isTrue);
    for (final request in sent.skip(1)) {
      expect(request.headers.containsKey('Authorization'), isFalse);
    }
  });

  for (final status in [400, 403, 404, 422, 500, 503]) {
    test('HTTP $status handles non-JSON and empty errors safely', () {
      for (final body in [null, '<html>private</html>', {'errors': []}]) {
        final message = ApiErrorHandler.getMessage(failure(status, body));
        expect(message, isA<String>());
        expect(message, isNotEmpty);
        expect(message, isNot(contains('private')));
      }
    });
  }

  test('Laravel validation maps retain Arabic field messages', () {
    final error = failure(422, {
      'errors': {'phone': ['رقم غير صالح']}
    });
    expect(ApiErrorHandler.getMessage(error), 'رقم غير صالح');
  });
}

DioException failure(int status, Object? data) {
  final request = RequestOptions(path: '/api');
  return DioException(
    requestOptions: request,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: request, statusCode: status, data: data),
  );
}
