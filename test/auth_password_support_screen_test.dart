import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/password_support_screen.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';

class _KeyLabels extends AppLocalization {
  _KeyLabels(super.locale);
  @override
  String? translate(String? key) => key;
}

class _KeyLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _KeyLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_KeyLabels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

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
  final _FakeResponse Function(_RecordedRequest request)? handler;
  final Future<_FakeResponse> Function(_RecordedRequest request)? asyncHandler;
  final List<_RecordedRequest> requests = [];
  _FakeHttpOverrides(this.handler) : asyncHandler = null;
  _FakeHttpOverrides.async(this.asyncHandler) : handler = null;

  Future<_FakeResponse> resolve(_RecordedRequest request) =>
      asyncHandler != null ? asyncHandler!(request) : Future.value(handler!(request));

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _FakeHttpClient(this);
}

Widget _wrap() => MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const PasswordSupportScreen(),
    );

Future<void> _pumpUntil(
    WidgetTester tester, bool Function() condition) async {
  for (var i = 0; i < 40 && !condition(); i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

void main() {
  testWidgets('shows the support form and validates name, phone and email',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(find.text('نسيت كلمة السر؟'), findsOneWidget);
    expect(find.text('name'), findsOneWidget);
    expect(find.text('phone'), findsOneWidget);
    expect(find.text('email (اختياري)'), findsOneWidget);
    expect(find.text('تواصل مع الدعم'), findsOneWidget);
    expect(find.text('retry'), findsNothing);

    await tester.tap(find.text('تواصل مع الدعم'));
    await tester.pump();
    expect(find.text('required'), findsNWidgets(2));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Sara Ali');
    await tester.enterText(fields.at(1), '12345');
    await tester.enterText(fields.at(2), 'not-an-email');
    await tester.tap(find.text('تواصل مع الدعم'));
    await tester.pump();
    expect(find.text('enter_valid_egyptian_mobile'), findsOneWidget);
    expect(find.text('invalid_email'), findsOneWidget);
    expect(find.text('required'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'sends a new support ticket with a generated token and follows up in the conversation',
      (tester) async {
    final store = <String, String>{};
    FlutterSecureStorage.setMockInitialValues(store);
    const ticketJson =
        '{"id":7,"initial_message":"Need password","messages":[{"sender":"admin","body":"New pass is 123","attachments":[{"url":"https://example.com/a.pdf","name":"a.pdf"}]}]}';
    const updatedTicketJson =
        '{"id":7,"initial_message":"Need password","messages":[{"sender":"admin","body":"New pass is 123","attachments":[]},{"sender":"requester","body":"Thanks!","attachments":[]}]}';
    final fake = _FakeHttpOverrides((request) {
      if (request.method == 'POST' &&
          request.uri.path.endsWith('/messages')) {
        return _FakeResponse(200, updatedTicketJson);
      }
      return _FakeResponse(200, ticketJson);
    });
    HttpOverrides.global = fake;
    addTearDown(() => HttpOverrides.global = null);

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Sara Ali');
    await tester.enterText(fields.at(1), '01012345678');
    await tester.enterText(fields.at(2), 'sara@example.com');
    await tester.tap(find.text('تواصل مع الدعم'));
    await _pumpUntil(
        tester, () => find.text('support_ticket #7').evaluate().isNotEmpty);

    expect(fake.requests.length, 1);
    final first = fake.requests.first;
    expect(first.method, 'POST');
    expect(first.uri.path, '/api/v3/seller/auth/support-conversation');
    final token = store['seller_password_support_token'];
    expect(token, isNotNull);
    expect(token, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(first.header('X-Support-Token'), token);
    expect(first.body, contains('name="name"'));
    expect(first.body, contains('Sara Ali'));
    expect(first.body, contains('name="email"'));
    expect(first.body, contains('sara@example.com'));
    expect(first.body, contains('name="mobile_number"'));
    expect(first.body, contains('+201012345678'));
    expect(first.body, contains('name="message"'));
    expect(first.body, contains('password_reset_auto_message'));

    expect(find.text('support_ticket #7'), findsOneWidget);
    expect(find.text('Need password'), findsOneWidget);
    expect(find.text('New pass is 123'), findsOneWidget);
    expect(find.text('a.pdf'), findsOneWidget);
    expect(find.text('تواصل مع الدعم'), findsNothing);
    expect(find.text('write_activation_message'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Thanks!');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _pumpUntil(tester, () => fake.requests.length == 2);
    await tester.pump();

    final second = fake.requests[1];
    expect(second.method, 'POST');
    expect(second.uri.path, '/api/v3/seller/auth/support-conversation/messages');
    expect(second.header('X-Support-Token'), token);
    expect(second.body, contains('name="message"'));
    expect(second.body, contains('Thanks!'));
    expect(second.body, isNot(contains('name="name"')));
    expect(second.body, isNot(contains('name="mobile_number"')));
    expect(find.text('Thanks!'), findsOneWidget);
    expect(find.text('New pass is 123'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('restores a stored conversation with messages and attachments',
      (tester) async {
    final store = {'seller_password_support_token': 'stored-token'};
    FlutterSecureStorage.setMockInitialValues(store);
    final fake = _FakeHttpOverrides((request) => _FakeResponse(
        200,
        '{"id":12,"initial_message":"Old issue","messages":['
            '{"sender":"admin","body":"Reply here","attachments":[{"url":"https://example.com/file.pdf","name":"file.pdf"}]},'
            '{"sender":"requester","body":"My reply","attachments":[]}]}'));
    HttpOverrides.global = fake;
    addTearDown(() => HttpOverrides.global = null);

    await tester.pumpWidget(_wrap());
    await _pumpUntil(
        tester, () => find.text('support_ticket #12').evaluate().isNotEmpty);

    expect(fake.requests.length, 1);
    expect(fake.requests.single.method, 'GET');
    expect(fake.requests.single.uri.path,
        '/api/v3/seller/auth/support-conversation');
    expect(fake.requests.single.header('X-Support-Token'), 'stored-token');
    expect(find.text('Old issue'), findsOneWidget);
    expect(find.text('Reply here'), findsOneWidget);
    expect(find.text('My reply'), findsOneWidget);
    expect(find.text('file.pdf'), findsOneWidget);
    expect(find.text('write_activation_message'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a 404 clears the stored token and shows the closed-ticket form',
      (tester) async {
    final store = {'seller_password_support_token': 'closed-token'};
    FlutterSecureStorage.setMockInitialValues(store);
    final fake =
        _FakeHttpOverrides((request) => _FakeResponse(404, '{"message":"gone"}'));
    HttpOverrides.global = fake;
    addTearDown(() => HttpOverrides.global = null);

    await tester.pumpWidget(_wrap());
    await _pumpUntil(tester,
        () => find.text('support_ticket_closed_start_new').evaluate().isNotEmpty);

    expect(store.containsKey('seller_password_support_token'), isFalse);
    expect(find.text('support_ticket_closed_start_new'), findsOneWidget);
    expect(find.text('name'), findsOneWidget);
    expect(find.text('تواصل مع الدعم'), findsOneWidget);
    expect(find.text('support_ticket #'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'disposing while the stored conversation is loading does not leave a periodic timer',
      (tester) async {
    final store = {'seller_password_support_token': 'late-token'};
    FlutterSecureStorage.setMockInitialValues(store);
    final completer = Completer<_FakeResponse>();
    final fake = _FakeHttpOverrides.async((request) => completer.future);
    HttpOverrides.global = fake;
    addTearDown(() => HttpOverrides.global = null);

    await tester.pumpWidget(_wrap());
    await _pumpUntil(tester, () => fake.requests.isNotEmpty);
    expect(fake.requests.length, 1);

    await tester.pumpWidget(const SizedBox());
    completer.complete(
        _FakeResponse(200, '{"id":1,"initial_message":"Late","messages":[]}'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  });

  testWidgets('recoverable load errors show a retry banner and retry reloads',
      (tester) async {
    final store = {'seller_password_support_token': 'retry-token'};
    FlutterSecureStorage.setMockInitialValues(store);
    var calls = 0;
    final fake = _FakeHttpOverrides((request) {
      calls++;
      if (calls == 1) return _FakeResponse(500, '{"message":"oops"}');
      return _FakeResponse(200,
          '{"id":31,"initial_message":"Recovered","messages":[]}');
    });
    HttpOverrides.global = fake;
    addTearDown(() => HttpOverrides.global = null);

    await tester.pumpWidget(_wrap());
    await _pumpUntil(tester,
        () => find.text('support_connection_retry').evaluate().isNotEmpty);
    expect(find.text('retry'), findsOneWidget);
    expect(store['seller_password_support_token'], 'retry-token');

    await tester.tap(find.text('retry'));
    await _pumpUntil(
        tester, () => find.text('support_ticket #31').evaluate().isNotEmpty);
    expect(fake.requests.length, 2);
    expect(find.text('support_ticket #31'), findsOneWidget);
    expect(find.text('Recovered'), findsOneWidget);
    expect(find.text('support_connection_retry'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });
}
