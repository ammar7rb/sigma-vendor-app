import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final fields in [
    null,
    const {'order': '1'}
  ]) {
    test('multipart keeps proof with fields = $fields', () async {
      SharedPreferences.setMockInitialValues({});
      final dio = Dio();
      final client = DioClient('https://example.invalid', dio,
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: await SharedPreferences.getInstance());
      late FormData body;
      dio.interceptors.insert(0,
          InterceptorsWrapper(onRequest: (request, handler) {
        body = request.data as FormData;
        handler.resolve(Response(requestOptions: request, statusCode: 200));
      }));
      await client.postMultipart('/test', data: fields, files: [
        MultipartWithKey(
            key: 'proof',
            multipartFile: MultipartFile.fromBytes([1], filename: 'proof.png')),
      ]);
      expect(body.files.single.key, 'proof');
      expect(body.files.single.value.filename, 'proof.png');
      expect(Map.fromEntries(body.fields), fields ?? {});
    });
  }
}
