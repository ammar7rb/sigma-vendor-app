import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:sixvalley_vendor_app/features/delivery_man/domain/services/delivery_service.dart';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/domain/model/delivery_man_body.dart';
import 'package:sixvalley_vendor_app/features/delivery_man/domain/repositories/delivery_man_repository.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

class _FakeResponse {
  final int statusCode;
  final String body;
  _FakeResponse(this.statusCode, this.body);
}

class _RecordedRequest {
  final String method;
  final Uri uri;
  final Map<String, String> headers = {};
  final List<int> bodyBytes = [];
  _RecordedRequest(this.method, this.uri);

  String? header(String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name.toLowerCase()) return entry.value;
    }
    return null;
  }

  String get body => utf8.decode(bodyBytes, allowMalformed: true);
}

class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, String> values;
  _FakeHttpHeaders(this.values);

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    values[name] = '$value';
  }

  @override
  void forEach(void Function(String name, List<String> values) action) {
    values.forEach((key, value) => action(key, <String>[value]));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final _FakeResponse response;
  _FakeHttpClientResponse(this.response);

  @override
  int get statusCode => response.statusCode;

  @override
  String get reasonPhrase => response.statusCode == 200 ? 'OK' : 'Error';

  @override
  int get contentLength => utf8.encode(response.body).length;

  @override
  bool get persistentConnection => false;

  @override
  HttpHeaders get headers =>
      _FakeHttpHeaders({'content-type': 'application/json; charset=utf-8'});

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
      {Function? onError,
      void Function()? onDone,
      bool? cancelOnError}) {
    return Stream<List<int>>.value(
            Uint8List.fromList(utf8.encode(response.body)))
        .listen(onData,
            onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientRequest implements HttpClientRequest {
  final _FakeHttpOverrides owner;
  final _RecordedRequest recorded;
  @override
  final HttpHeaders headers;
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  bool persistentConnection = true;
  @override
  int contentLength = -1;

  _FakeHttpClientRequest(this.owner, this.recorded)
      : headers = _FakeHttpHeaders(recorded.headers);

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      recorded.bodyBytes.addAll(chunk);
    }
  }

  @override
  Future<HttpClientResponse> close() async =>
      _FakeHttpClientResponse(await owner.resolve(recorded));

  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClient implements HttpClient {
  final _FakeHttpOverrides owner;
  @override
  Duration? connectionTimeout;

  _FakeHttpClient(this.owner);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    final recorded = _RecordedRequest(method, url);
    owner.requests.add(recorded);
    return _FakeHttpClientRequest(owner, recorded);
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpOverrides extends HttpOverrides {
  final _FakeResponse Function(_RecordedRequest request) handler;
  final List<_RecordedRequest> requests = [];
  _FakeHttpOverrides(this.handler);

  Future<_FakeResponse> resolve(_RecordedRequest request) async =>
      handler(request);

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _FakeHttpClient(this);
}

String _fieldValue(String body, String name) {
  final marker = 'name="$name"\r\n\r\n';
  final start = body.indexOf(marker);
  expect(start, greaterThanOrEqualTo(0), reason: 'missing field $name');
  final valueStart = start + marker.length;
  final end = body.indexOf('\r\n--', valueStart);
  return body.substring(valueStart, end == -1 ? body.length : end);
}

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('delivery_man_repo_');
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  XFile file(String name, List<int> bytes) {
    final target = File('${tempDir.path}${Platform.pathSeparator}$name');
    target.writeAsBytesSync(bytes);
    return XFile(target.path);
  }

  DeliveryManBody body({int id = 0}) => DeliveryManBody(
        id: id,
        fName: 'Ahmed',
        lName: 'Ali',
        address: 'Street 5',
        phone: '01001234567',
        email: 'ahmed@example.com',
        countryCode: '20',
        identityNumber: '29901011234567',
        identityType: 'Passport',
        password: 'Secret123!',
        confirmPassword: 'Secret123!',
      );

  test('delivery upload network failure returns failure without throwing', () async {
    HttpOverrides.global = _FakeHttpOverrides((_) => throw const SocketException('offline'));
    addTearDown(() => HttpOverrides.global = null);
    final service = DeliveryService(deliveryManRepoInterface: DeliveryManRepository(dioClient: null));
    final result = await service.addNewDeliveryMan(null, [], body(), 'test');
    expect(result.isSuccess, isFalse);
  });

  test('addNewDeliveryMan posts profile and identity images as multipart',
      () async {
    final fake = _FakeHttpOverrides(
        (request) => _FakeResponse(200, '{"message":"created"}'));
    HttpOverrides.global = fake;
    addTearDown(() => HttpOverrides.global = null);
    final repository = DeliveryManRepository(dioClient: null);

    final response = await repository.addNewDeliveryMan(
      file('avatar.png', [1, 2, 3]),
      [file('id1.png', [4, 5]), file('id2.png', [6])],
      body(),
      'secret-token',
    );

    expect(response.error, isNull);
    expect(response.response!.statusCode, 200);
    expect(response.response!.data, '{"message":"created"}');
    expect(fake.requests, hasLength(1));
    final request = fake.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.toString(),
        '${AppConstants.baseUrl}${AppConstants.addDeliveryMan}');
    expect(request.header('Authorization'), 'Bearer secret-token');
    expect(request.header('content-type'), contains('multipart/form-data'));
    expect(request.body,
        contains('name="image"; filename="avatar.png"'));
    expect(request.body,
        contains('name="identity_image[]"; filename="id1.png"'));
    expect(request.body,
        contains('name="identity_image[]"; filename="id2.png"'));
    expect(_fieldValue(request.body, 'f_name'), 'Ahmed');
    expect(_fieldValue(request.body, 'l_name'), 'Ali');
    expect(_fieldValue(request.body, 'address'), 'Street 5');
    expect(_fieldValue(request.body, 'phone'), '01001234567');
    expect(_fieldValue(request.body, 'email'), 'ahmed@example.com');
    expect(_fieldValue(request.body, 'country_code'), '20');
    expect(_fieldValue(request.body, 'identity_number'), '29901011234567');
    expect(_fieldValue(request.body, 'identity_type'), 'Passport');
    expect(_fieldValue(request.body, 'password'), 'Secret123!');
    expect(_fieldValue(request.body, 'confirm_password'), 'Secret123!');
    expect(_fieldValue(request.body, '_method'), 'post');
  });

  test('addNewDeliveryMan update targets the delivery man id with put method',
      () async {
    final fake = _FakeHttpOverrides(
        (request) => _FakeResponse(200, '{"message":"updated"}'));
    HttpOverrides.global = fake;
    addTearDown(() => HttpOverrides.global = null);
    final repository = DeliveryManRepository(dioClient: null);

    final response = await repository.addNewDeliveryMan(
        null, [], body(id: 7), 'update-token',
        isUpdate: true);

    expect(response.response!.statusCode, 200);
    final request = fake.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.toString(),
        '${AppConstants.baseUrl}${AppConstants.updateDeliveryMan}/7');
    expect(request.header('Authorization'), 'Bearer update-token');
    expect(request.body, isNot(contains('name="image"')));
    expect(request.body, isNot(contains('name="identity_image[]"')));
    expect(_fieldValue(request.body, '_method'), 'put');
    expect(_fieldValue(request.body, 'f_name'), 'Ahmed');
  });

  test('addNewDeliveryMan exposes the server status code and body', () async {
    final fake = _FakeHttpOverrides(
        (request) => _FakeResponse(422, '{"message":"invalid"}'));
    HttpOverrides.global = fake;
    addTearDown(() => HttpOverrides.global = null);
    final repository = DeliveryManRepository(dioClient: null);

    final response = await repository.addNewDeliveryMan(
        null, [], body(), 'token');

    expect(response.error, isNull);
    expect(response.response!.statusCode, 422);
    expect(response.response!.statusMessage, 'Error');
    expect(response.response!.data, '{"message":"invalid"}');
  });
}
