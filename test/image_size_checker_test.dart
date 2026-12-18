import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixvalley_vendor_app/helper/image_size_checker.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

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
  bool shouldReload(covariant _KeyLabelsDelegate oldDelegate) => false;
}

class _SplashService extends Fake implements SplashServiceInterface {}

class _Splash extends SplashController {
  _Splash({int? maxSize}) : super(serviceInterface: _SplashService()) {
    _config.systemImageFileUploadMaxSize = maxSize;
  }

  final ConfigModel _config = ConfigModel(
    currencyModel: 'single_currency',
    decimalPointSettings: 2,
  );

  @override
  ConfigModel? get configModel => _config;
}

class _PickerMock {
  final List<MethodCall> calls = [];
  String? singleResult;
  List<String>? multiResult;
  bool throwError = false;

  Future<Object?> _handle(MethodCall call) async {
    calls.add(call);
    if (throwError) {
      throw PlatformException(code: 'pick_failed');
    }
    if (call.method == 'pickImage') return singleResult;
    if (call.method == 'pickMultiImage') return multiResult;
    return null;
  }

  void install() {
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, _handle);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }
}

Future<_Splash> _pumpApp(WidgetTester tester, {int? maxSize}) async {
  final splash = _Splash(maxSize: maxSize);
  addTearDown(splash.dispose);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(value: splash),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
      ],
      home: const Scaffold(body: Center(child: Text('home'))),
    ),
  ));
  await tester.pump();
  return splash;
}

Future<T> _runAsync<T>(WidgetTester tester, Future<T> Function() action) async {
  late T result;
  await tester.runAsync(() async {
    result = await action();
  });
  return result;
}

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('v15_image_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  String writeFile(String name, int bytes) {
    final file = File('${tempDir.path}${Platform.pathSeparator}$name');
    file.writeAsBytesSync(List<int>.filled(bytes, 1));
    return file.path;
  }

  testWidgets('validates single file extensions by name or mime type',
      (tester) async {
    await _pumpApp(tester);
    final context = navigatorKey.currentContext!;
    const invalid =
        'invalid_file_type. allowed_formats: png, jpg, jpeg, gif, webp';

    for (final name in [
      'photo.png',
      'photo.JPG',
      'photo.jpeg',
      'photo.gif',
      'photo.webp',
    ]) {
      expect(
          ImageValidationHelper.validateFileExtension(
              file: XFile(name), context: context),
          isNull,
          reason: name);
    }
    expect(
      ImageValidationHelper.validateFileExtension(
          file: XFile('blob', mimeType: 'image/png'), context: context),
      isNull,
    );
    expect(
      ImageValidationHelper.validateFileExtension(
          file: XFile('doc.txt'), context: context),
      invalid,
    );
    expect(
      ImageValidationHelper.validateFileExtension(
          file: XFile('noextension'), context: context),
      invalid,
    );
    expect(
      ImageValidationHelper.validateFileExtension(
          file: XFile('', mimeType: 'text/plain'), context: context),
      invalid,
    );
  });

  testWidgets('validates multiple file extensions with the failing index',
      (tester) async {
    await _pumpApp(tester);
    final context = navigatorKey.currentContext!;

    expect(
      ImageValidationHelper.validateMultipleFileExtensions(
          files: [XFile('a.png'), XFile('b.jpg')], context: context),
      isNull,
    );
    expect(
      ImageValidationHelper.validateMultipleFileExtensions(
          files: [XFile('a.png'), XFile('b.txt'), XFile('c.pdf')],
          context: context),
      'file 2: invalid_file_type. allowed_formats: png, jpg, jpeg, gif, webp',
    );
  });

  testWidgets('validates single and multiple file sizes against limits',
      (tester) async {
    await _pumpApp(tester);
    final context = navigatorKey.currentContext!;
    final small = XFile(writeFile('small.png', 1024));
    final big = XFile(writeFile('big.png', 3 * 1024 * 1024));
    final missing = XFile('${tempDir.path}${Platform.pathSeparator}gone.png');

    expect(
      await _runAsync(
          tester,
          () => ImageValidationHelper.validateFileSizeAsync(
              file: small, maxSizeInBytes: 2, context: context)),
      isNull,
    );
    expect(
      await _runAsync(
          tester,
          () => ImageValidationHelper.validateFileSizeAsync(
              file: big, maxSizeInBytes: 2, context: context)),
      'file_size (3.00 mb) exceeds_maximum_allowed_size (2.00 mb)',
    );
    final missingError = await _runAsync(
        tester,
        () => ImageValidationHelper.validateFileSizeAsync(
            file: missing, maxSizeInBytes: 2, context: context));
    expect(missingError, startsWith('failed_to_validate_file_size: '));

    expect(
      await _runAsync(
          tester,
          () => ImageValidationHelper.validateMultipleFilesSize(
              files: [small, small], maxSizeInBytes: 2, context: context)),
      isNull,
    );
    expect(
      await _runAsync(
          tester,
          () => ImageValidationHelper.validateMultipleFilesSize(
              files: [small, big], maxSizeInBytes: 2, context: context)),
      'file 2: file_size (3.00 mb) exceeds_maximum_allowed_size (2.00 mb)',
    );
    final multipleMissing = await _runAsync(
        tester,
        () => ImageValidationHelper.validateMultipleFilesSize(
            files: [missing], maxSizeInBytes: 2, context: context));
    expect(multipleMissing, startsWith('file 1: failed_to_validate_file_size: '));
  });

  test('computes file sizes from XFile, PlatformFile and File inputs',
      () async {
    final bigPath = writeFile('two_mb.png', 2 * 1024 * 1024);
    final halfPath = writeFile('half_mb.png', 512 * 1024);
    final shortPath = writeFile('short.png', 1536);

    expect(await ImageValidationHelper.getImageSizeFromXFile(XFile(bigPath)),
        2.0);
    expect(
        await ImageValidationHelper.getMultipleImageSizeFromXFile(
            [XFile(bigPath), XFile(halfPath)]),
        2.5);
    expect(ImageValidationHelper.getFileSizeFromXFileSync(XFile(bigPath)), 2.0);

    expect(
        ImageValidationHelper.getFileSizeFromPlatformFileToString(
            PlatformFile(name: 'big.png', size: 2 * 1024 * 1024)),
        '2.0 MB');
    expect(
        ImageValidationHelper.getFileSizeFromPlatformFileToString(
            PlatformFile(name: 'short.png', size: 1536)),
        '1.5 KB');
    expect(
        ImageValidationHelper.getFileSizeFromPlatformFileToString(
            PlatformFile(name: 'exact.png', size: 1024 * 1024)),
        '1024.0 KB');
    expect(
        ImageValidationHelper.getFileSizeFromPlatformFileToDouble(
            PlatformFile(name: 'big.png', size: 2 * 1024 * 1024)),
        2.0);
    expect(
        ImageValidationHelper.getMultipleFileSizeFromPlatformFiles([
          PlatformFile(name: 'a.png', size: 2 * 1024 * 1024),
          PlatformFile(name: 'b.png', size: 512 * 1024),
        ]),
        2.5);
    expect(ImageValidationHelper.getFileSizeFromFile(File(bigPath)), 2.0);
    expect(ImageValidationHelper.getFileSizeFromFile(File(shortPath)),
        1536 / (1024 * 1024));
    expect(
        ImageValidationHelper.getFileSizeFromFile(
            File('${tempDir.path}${Platform.pathSeparator}missing.png')),
        0.0);
  });

  testWidgets('picks a valid single image and passes picker options',
      (tester) async {
    await _pumpApp(tester, maxSize: 2);
    final mock = _PickerMock();
    mock.singleResult = writeFile('valid.png', 1024);
    mock.install();
    final context = navigatorKey.currentContext!;

    final result = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickImage(
              context: context,
              source: ImageSource.camera,
              imageQuality: 42,
              maxWidth: 800,
              maxHeight: 600,
            ));
    await tester.pump();

    expect(result, isNotNull);
    expect(result!.path, mock.singleResult);
    expect(mock.calls, hasLength(1));
    expect(mock.calls.single.method, 'pickImage');
    final args = Map<String, dynamic>.from(
        mock.calls.single.arguments as Map);
    expect(args['source'], ImageSource.camera.index);
    expect(args['maxWidth'], 800);
    expect(args['maxHeight'], 600);
    expect(args['imageQuality'], 100);
    expect(args['cameraDevice'], 0);
    expect(args['requestFullMetadata'], isTrue);
    expect(find.textContaining('invalid_file_type'), findsNothing);
    expect(find.textContaining('file_size'), findsNothing);
  });

  testWidgets('returns null when single pick is cancelled', (tester) async {
    await _pumpApp(tester, maxSize: 2);
    final mock = _PickerMock();
    mock.install();

    final result = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickImage(
              context: navigatorKey.currentContext!,
              source: ImageSource.gallery,
            ));
    await tester.pump();

    expect(result, isNull);
    expect(mock.calls, hasLength(1));
    expect(find.textContaining('invalid_file_type'), findsNothing);
    expect(find.textContaining('file_size'), findsNothing);
  });

  testWidgets('rejects invalid single extension with a snackbar',
      (tester) async {
    await _pumpApp(tester, maxSize: 2);
    final mock = _PickerMock();
    mock.singleResult = writeFile('doc.txt', 1024);
    mock.install();

    final result = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickImage(
              context: navigatorKey.currentContext!,
              source: ImageSource.gallery,
            ));
    await tester.pump();

    expect(result, isNull);
    expect(
        find.text(
            'invalid_file_type. allowed_formats: png, jpg, jpeg, gif, webp'),
        findsOneWidget);
  });

  testWidgets('rejects oversized single image using config limit',
      (tester) async {
    await _pumpApp(tester, maxSize: 1);
    final mock = _PickerMock();
    mock.singleResult = writeFile('big.png', 2 * 1024 * 1024);
    mock.install();

    final result = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickImage(
              context: navigatorKey.currentContext!,
              source: ImageSource.gallery,
            ));
    await tester.pump();

    expect(result, isNull);
    expect(
        find.text('file_size (2.00 mb) exceeds_maximum_allowed_size (1.00 mb)'),
        findsOneWidget);
  });

  testWidgets('falls back to the app limit when config size is missing',
      (tester) async {
    await _pumpApp(tester, maxSize: null);
    final mock = _PickerMock();
    mock.singleResult = writeFile('huge.png', 3 * 1024 * 1024);
    mock.install();

    final result = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickImage(
              context: navigatorKey.currentContext!,
              source: ImageSource.gallery,
            ));
    await tester.pump();

    expect(result, isNull);
    expect(
        find.text('file_size (3.00 mb) exceeds_maximum_allowed_size (2.00 mb)'),
        findsOneWidget);

    mock.singleResult = writeFile('ok.png', 1024);
    final accepted = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickImage(
              context: navigatorKey.currentContext!,
              source: ImageSource.gallery,
            ));
    expect(accepted?.path, mock.singleResult);
  });

  testWidgets('returns null when the picker throws', (tester) async {
    await _pumpApp(tester, maxSize: 2);
    final mock = _PickerMock()..throwError = true;
    mock.install();

    final result = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickImage(
              context: navigatorKey.currentContext!,
              source: ImageSource.gallery,
            ));
    await tester.pump();

    expect(result, isNull);
    expect(find.textContaining('invalid_file_type'), findsNothing);
    expect(find.textContaining('file_size'), findsNothing);
  });

  testWidgets('picks multiple valid images and returns empty on cancellation',
      (tester) async {
    await _pumpApp(tester, maxSize: 2);
    final mock = _PickerMock();
    final first = writeFile('one.png', 1024);
    final second = writeFile('two.jpg', 2048);
    mock.multiResult = [first, second];
    mock.install();
    final context = navigatorKey.currentContext!;

    final results = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickMultipleImages(
            context: context));
    await tester.pump();

    expect(results.map((file) => file.path).toList(), [first, second]);
    expect(mock.calls, hasLength(1));
    expect(mock.calls.single.method, 'pickMultiImage');
    final args = Map<String, dynamic>.from(
        mock.calls.single.arguments as Map);
    expect(args['imageQuality'], 100);
    expect(args['maxWidth'], isNull);
    expect(args['maxHeight'], isNull);
    expect(args['requestFullMetadata'], isTrue);
    expect(args['limit'], isNull);

    mock.multiResult = null;
    final cancelled = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickMultipleImages(
            context: context));
    expect(cancelled, isEmpty);

    mock.multiResult = [];
    final empty = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickMultipleImages(
            context: context));
    expect(empty, isEmpty);
  });

  testWidgets('rejects multiple images when any extension is invalid',
      (tester) async {
    await _pumpApp(tester, maxSize: 2);
    final mock = _PickerMock();
    mock.multiResult = [
      writeFile('one.png', 1024),
      writeFile('two.txt', 1024),
    ];
    mock.install();

    final results = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickMultipleImages(
            context: navigatorKey.currentContext!));
    await tester.pump();

    expect(results, isEmpty);
    expect(
        find.text(
            'file 2: invalid_file_type. allowed_formats: png, jpg, jpeg, gif, webp'),
        findsOneWidget);
  });

  testWidgets('rejects multiple images when any file exceeds the limit',
      (tester) async {
    await _pumpApp(tester, maxSize: 1);
    final mock = _PickerMock();
    mock.multiResult = [
      writeFile('one.png', 1024),
      writeFile('two.png', 2 * 1024 * 1024),
    ];
    mock.install();

    final results = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickMultipleImages(
            context: navigatorKey.currentContext!));
    await tester.pump();

    expect(results, isEmpty);
    expect(
        find.text(
            'file 2: file_size (2.00 mb) exceeds_maximum_allowed_size (1.00 mb)'),
        findsOneWidget);
  });

  testWidgets('returns empty when the multi picker throws', (tester) async {
    await _pumpApp(tester, maxSize: 2);
    final mock = _PickerMock()..throwError = true;
    mock.install();

    final results = await _runAsync(
        tester,
        () => ImageValidationHelper.validateAndPickMultipleImages(
            context: navigatorKey.currentContext!));
    await tester.pump();

    expect(results, isEmpty);
    expect(find.textContaining('invalid_file_type'), findsNothing);
  });
}
