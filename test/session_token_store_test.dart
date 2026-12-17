import 'package:sixvalley_vendor_app/data/session_token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const legacy = AppConstants.token;
  const storage = FlutterSecureStorage();
  late SharedPreferences prefs;
  late DioClient client;
  late AuthRepository repository;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    client = DioClient('https://example.invalid', Dio(),
        loggingInterceptor: LoggingInterceptor(), sharedPreferences: prefs);
    repository = AuthRepository(dioClient: client, sharedPreferences: prefs);
  });

  tearDown(() => client.dio!.close(force: true));

  test('new bearer is never written into ordinary preferences', () async {
    await repository.saveUserToken('fixture');
    expect(prefs.containsKey(legacy), isFalse);
    expect(repository.isLoggedIn(), isTrue);
    expect((await storage.readAll()).values, contains('fixture'));
  });

  test('legacy login migrates and survives a restart without plaintext',
      () async {
    await prefs.setString(legacy, 'previous');
    final session = SessionTokenStore.of(prefs);
    await session.restore();
    expect(session.current, 'previous');
    expect(prefs.containsKey(legacy), isFalse);
    final flags = {for (final key in prefs.getKeys()) key: prefs.get(key)!};
    SharedPreferences.setMockInitialValues(flags);
    final restored =
        SessionTokenStore.of(await SharedPreferences.getInstance());
    await restored.restore();
    expect(restored.current, 'previous');
    await restored.clear();
    expect(restored.current, isNull);
    expect(await storage.readAll(), isEmpty);
  });

  test('a disabled session cannot be resurrected by stale data', () async {
    final session = SessionTokenStore.of(prefs);
    await session.save('first');
    final saved = await storage.readAll();
    await session.clear();
    FlutterSecureStorage.setMockInitialValues(saved);
    await prefs.setString(legacy, 'old');
    await session.restore();
    expect(session.current, isNull);
    expect(prefs.containsKey(legacy), isFalse);
  });

  test('logout queued behind a save wins and rejects invalid sessions',
      () async {
    final session = SessionTokenStore.of(prefs);
    await Future.wait([session.save('first'), session.clear()]);
    expect(session.current, isNull);
    expect(await storage.readAll(), isEmpty);
    await expectLater(session.save('null'), throwsFormatException);
    expect(session.current, isNull);
  });
  test('logout during login cannot leave an authorization header', () async {
    final login = repository.saveUserToken('fixture');
    final logout = repository.clearSharedData();
    await login;
    await logout;
    expect(repository.isLoggedIn(), isFalse);
    expect(client.dio!.options.headers.containsKey('Authorization'), isFalse);
    expect(await storage.readAll(), isEmpty);
  });
}
