import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/models/register_model.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;
  late DioClient client;
  late AuthRepository repository;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    client = DioClient('https://example.com', Dio(),
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: preferences);
    repository = AuthRepository(
        dioClient: client, sharedPreferences: preferences);
  });

  tearDown(() => client.dio!.close(force: true));

  test(
      'registration forwards trimmed email, passwords and policy ids in order',
      () async {
    late http.Request captured;
    final result = await http.runWithClient(
      () => repository.registration(
        null,
        null,
        null,
        null,
        RegisterModel(
          phone: '+201012345678',
          email: '  vendor@example.com  ',
          password: 'secret1',
          confirmPassword: 'secret2',
          policyVersionIds: [5, 9],
        ),
      ),
      () => MockClient((request) async {
        captured = request;
        return http.Response('{"registration_reference":"REF-1"}', 201);
      }),
    );
    expect(captured.method, 'POST');
    expect(captured.url.toString(),
        '${AppConstants.baseUrl}${AppConstants.registration}');
    expect(captured.body, contains('name="phone"\r\n\r\n+201012345678'));
    expect(captured.body, contains('name="email"\r\n\r\nvendor@example.com'));
    expect(captured.body, contains('name="password"\r\n\r\nsecret1'));
    expect(captured.body,
        contains('name="confirm_password"\r\n\r\nsecret2'));
    expect(captured.body,
        contains('name="policy_version_ids[0]"\r\n\r\n5'));
    expect(captured.body,
        contains('name="policy_version_ids[1]"\r\n\r\n9'));
    expect(result.response?.statusCode, 201);
    expect(result.response?.data,
        '{"registration_reference":"REF-1"}');
    expect(result.error, isNull);
  });

  test('registration omits a blank email and includes no policy ids by default',
      () async {
    late http.Request captured;
    await http.runWithClient(
      () => repository.registration(
        null,
        null,
        null,
        null,
        RegisterModel(
          phone: '+201012345678',
          email: '   ',
          password: 'secret1',
          confirmPassword: 'secret1',
        ),
      ),
      () => MockClient((request) async {
        captured = request;
        return http.Response('{}', 200);
      }),
    );
    expect(captured.body, isNot(contains('name="email"')));
    expect(captured.body, isNot(contains('policy_version_ids')));
    expect(captured.body, contains('name="phone"'));
  });

  test('registration attaches profile image and banners with server field names',
      () async {
    final dir = Directory.systemTemp.createTempSync('auth_repo_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    File writeFile(String name, String content) =>
        File('${dir.path}${Platform.pathSeparator}$name')
          ..writeAsStringSync(content);
    final profile = writeFile('profile.png', 'profile-bytes');
    final logo = writeFile('logo.png', 'logo-bytes');
    final banner = writeFile('banner.png', 'banner-bytes');
    final secondary = writeFile('bottom.png', 'bottom-bytes');

    late http.Request captured;
    final result = await http.runWithClient(
      () => repository.registration(
        XFile(profile.path),
        XFile(logo.path),
        XFile(banner.path),
        XFile(secondary.path),
        RegisterModel(
          phone: '+201012345678',
          password: 'secret1',
          confirmPassword: 'secret1',
        ),
      ),
      () => MockClient((request) async {
        captured = request;
        return http.Response('{"ok":true}', 200);
      }),
    );
    final body = captured.body;
    final imageIndex = body.indexOf('name="image"; filename="profile.png"');
    final logoIndex = body.indexOf('name="logo"; filename="logo.png"');
    final bannerIndex = body.indexOf('name="banner"; filename="banner.png"');
    final bottomIndex =
        body.indexOf('name="bottom_banner"; filename="bottom.png"');
    expect(imageIndex, greaterThanOrEqualTo(0));
    expect(logoIndex, greaterThan(imageIndex));
    expect(bannerIndex, greaterThan(logoIndex));
    expect(bottomIndex, greaterThan(bannerIndex));
    expect(body, contains('profile-bytes'));
    expect(body, contains('logo-bytes'));
    expect(body, contains('banner-bytes'));
    expect(body, contains('bottom-bytes'));
    expect(result.response?.statusCode, 200);
  });

  test('registration reads only the provided files and tolerates 422 payloads',
      () async {
    final dir = Directory.systemTemp.createTempSync('auth_repo_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final logo = File('${dir.path}${Platform.pathSeparator}only.png')
      ..writeAsStringSync('only-logo');
    late http.Request captured;
    final result = await http.runWithClient(
      () => repository.registration(
        null,
        XFile(logo.path),
        null,
        null,
        RegisterModel(
            phone: '+201012345678',
            password: 'secret1',
            confirmPassword: 'secret1'),
      ),
      () => MockClient((request) async {
        captured = request;
        return http.Response('{"message":"already exists"}', 422);
      }),
    );
    expect(captured.body, contains('name="logo"; filename="only.png"'));
    expect(captured.body, isNot(contains('name="image"')));
    expect(captured.body, isNot(contains('name="banner"')));
    expect(captured.body, isNot(contains('name="bottom_banner"')));
    expect(result.response?.statusCode, 422);
    expect(result.response?.data, '{"message":"already exists"}');
  });

  test('registration policy endpoints send the expected method, paths and fields',
      () async {
    final requests = <String>[];
    client.dio!.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        requests.add('${options.method} ${options.path} ${options.data}');
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'policies': []},
        ));
      },
    ));

    final policies = await repository.requiredRegistrationPolicies();
    final accepted =
        await repository.acceptRegistrationPolicies('REF-2', [3, 4]);
    final otpSent = await repository.sendRegistrationOtp('REF-2');
    final otpVerified =
        await repository.verifyRegistrationOtp('REF-2', '123456');

    expect(policies.response?.statusCode, 200);
    expect(accepted.response?.statusCode, 200);
    expect(otpSent.response?.statusCode, 200);
    expect(otpVerified.response?.statusCode, 200);
    expect(requests[0], 'GET ${AppConstants.registrationPoliciesUri} null');
    expect(
        requests[1],
        'POST ${AppConstants.registrationPolicyAcceptUri} '
        '{registration_reference: REF-2, policy_version_ids: [3, 4]}');
    expect(requests[2],
        'POST ${AppConstants.registrationOtpSendUri} {registration_reference: REF-2}');
    expect(
        requests[3],
        'POST ${AppConstants.registrationOtpVerifyUri} '
        '{registration_reference: REF-2, otp: 123456}');
  });
}
