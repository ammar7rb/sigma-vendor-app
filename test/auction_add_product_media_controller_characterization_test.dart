import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sixvalley_vendor_app/data/model/image_full_url.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_contoller.dart';
import 'package:sixvalley_vendor_app/features/auction/controllers/add_auction_product_media_controller.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_product_model.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/services/add_auction_product_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart'
    as cfg;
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
  bool shouldReload(_KeyLabelsDelegate oldDelegate) => false;
}

class _Splash extends Fake with ChangeNotifier implements SplashController {
  _Splash(this._config);

  final cfg.ConfigModel? _config;

  @override
  cfg.ConfigModel? get configModel => _config;
}

class _NoopService extends Fake implements AddAuctionProductServiceInterface {}

class _Host {
  _Host(this.splash, this.media, this.seo);
  final SplashController splash;
  final AddAuctionProductMediaController media;
  final AddAuctionProductController seo;
}

Future<_Host> _mount(
  WidgetTester tester, {
  cfg.ConfigModel? config,
  bool withSeo = true,
}) async {
  final splash = _Splash(config);
  final media = AddAuctionProductMediaController();
  final seo = AddAuctionProductController(
      addAuctionProductServiceInterface: _NoopService());
  addTearDown(() {
    splash.dispose();
    media.dispose();
    seo.dispose();
  });
  await tester.pumpWidget(MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<AddAuctionProductMediaController>.value(value: media),
      if (withSeo)
        ChangeNotifierProvider<AddAuctionProductController>.value(value: seo),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [_KeyLabelsDelegate()],
      home: const Scaffold(body: SizedBox()),
    ),
  ));
  return _Host(splash, media, seo);
}

class _PickerMock {
  _PickerMock() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'pickImage') return path;
      return null;
    });
  }

  static const MethodChannel _channel = MethodChannel('plugins.flutter.io/image_picker');
  final Directory dir = Directory.systemTemp.createTempSync('vau3_media_');
  String? path;

  String createPng() {
    final file = File('${dir.path}${Platform.pathSeparator}picked.png');
    file.writeAsBytesSync([1, 2, 3]);
    path = file.path;
    return file.path;
  }

  void dispose() {
    path = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

class _MediaChannelMocks {
  _MediaChannelMocks()
      : dir = Directory.systemTemp.createTempSync('vau3_pick_');

  static const MethodChannel _filePickerChannel = MethodChannel(
    'miguelruivo.flutter.plugins.filepicker',
    StandardMethodCodec(),
  );
  static const MethodChannel _pathProviderChannel =
      MethodChannel('plugins.flutter.io/path_provider');
  static const MethodChannel _thumbnailChannel =
      MethodChannel('video_thumbnail');

  final Directory dir;
  bool cancel = false;
  String name = 'clip.mp4';
  String path = 'C:/videos/clip.mp4';
  int size = 10;
  String? thumbnailResult;
  Object? thumbnailError;
  int thumbnailCalls = 0;
  final List<String> filePickerMethods = [];

  String createFile(String name, int size) {
    final file = File('${dir.path}${Platform.pathSeparator}$name');
    final raf = file.openSync(mode: FileMode.write);
    try {
      raf.truncateSync(size);
    } finally {
      raf.closeSync();
    }
    this.name = name;
    this.size = size;
    path = file.path;
    return file.path;
  }

  void install() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_filePickerChannel, (call) async {
      filePickerMethods.add(call.method);
      if (cancel) return null;
      return [
        {
          'name': name,
          'path': path,
          'size': size,
          'bytes': null,
          'identifier': null,
        }
      ];
    });
    messenger.setMockMethodCallHandler(_pathProviderChannel, (call) async {
      if (call.method == 'getTemporaryDirectory') return dir.path;
      return null;
    });
    messenger.setMockMethodCallHandler(_thumbnailChannel, (call) async {
      if (call.method == 'file') {
        thumbnailCalls++;
        if (thumbnailError != null) throw thumbnailError!;
        return thumbnailResult ?? '${dir.path}/thumb.png';
      }
      return null;
    });
  }

  void uninstall() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_filePickerChannel, null);
    messenger.setMockMethodCallHandler(_pathProviderChannel, null);
    messenger.setMockMethodCallHandler(_thumbnailChannel, null);
  }

  void dispose() {
    uninstall();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

Future<void> _runPick(WidgetTester tester, Future<void> Function() action) async {
  await tester.runAsync(action);
  await tester.pump();
}

void main() {
  test('loadFromAuctionProduct populates existing media and clears previous state',
      () {
    final controller = AddAuctionProductMediaController();
    addTearDown(controller.dispose);
    final first = AuctionProduct(
      thumbnail: 't1.jpg',
      thumbnailFullUrl: ImageFullUrl(path: '/t1.jpg'),
      seoInfo: SeoInfo(imageFullUrl: ImageFullUrl(path: '/seo1.jpg')),
      customVideoUrl: 'v1.mp4',
      additionalImageFullUrls: [
        ImageFullUrl(path: '/i1.jpg', key: 'k1'),
      ],
    );
    controller.loadFromAuctionProduct(first, isUpdate: false);
    expect(controller.existingThumbnailUrl, '/t1.jpg');
    expect(controller.existingMetaImageUrl, '/seo1.jpg');
    expect(controller.existingCustomVideoFilename, 'v1.mp4');
    expect(controller.existingImageUrls, ['/i1.jpg']);
    expect(controller.retainedImageNames, isNull);

    final second = AuctionProduct(
      thumbnail: 't2.jpg',
      thumbnailFullUrl: ImageFullUrl(path: '/t2.jpg'),
      metaImageFullUrl: ImageFullUrl(path: '/direct2.jpg'),
      additionalImageFullUrls: [
        ImageFullUrl(path: '/i2a.jpg', key: 'k2a'),
        ImageFullUrl(path: '', key: 'skip'),
        ImageFullUrl(path: '/i2b.jpg'),
      ],
    );
    var notifications = 0;
    controller.addListener(() => notifications++);
    controller.loadFromAuctionProduct(second);

    expect(controller.existingThumbnailUrl, '/t2.jpg');
    expect(controller.existingMetaImageUrl, '/direct2.jpg');
    expect(controller.existingCustomVideoFilename, isNull);
    expect(controller.existingImageUrls, ['/i2a.jpg', '/i2b.jpg']);
    expect(controller.retainedImageNames, isNull);
    expect(notifications, 1);
  });

  test('loadFromAuctionProduct prefers seo meta image over direct meta image',
      () {
    final controller = AddAuctionProductMediaController();
    addTearDown(controller.dispose);

    controller.loadFromAuctionProduct(AuctionProduct(
      seoInfo: SeoInfo(imageFullUrl: ImageFullUrl(path: '/seo.jpg')),
      metaImageFullUrl: ImageFullUrl(path: '/direct.jpg'),
    ), isUpdate: false);
    expect(controller.existingMetaImageUrl, '/seo.jpg');

    controller.loadFromAuctionProduct(AuctionProduct(
      seoInfo: SeoInfo(imageFullUrl: ImageFullUrl(path: '')),
      metaImageFullUrl: ImageFullUrl(path: '/direct.jpg'),
    ), isUpdate: false);
    expect(controller.existingMetaImageUrl, '/direct.jpg');

    controller.loadFromAuctionProduct(AuctionProduct(
      seoInfo: SeoInfo(imageFullUrl: ImageFullUrl(path: '   ')),
    ), isUpdate: false);
    expect(controller.existingMetaImageUrl, '   ');
  });

  test('loadFromAuctionProduct handles empty and missing optional fields', () {
    final controller = AddAuctionProductMediaController();
    addTearDown(controller.dispose);

    controller.loadFromAuctionProduct(AuctionProduct(), isUpdate: false);
    expect(controller.existingThumbnailUrl, isNull);
    expect(controller.existingMetaImageUrl, isNull);
    expect(controller.existingCustomVideoFilename, isNull);
    expect(controller.existingImageUrls, isEmpty);

    controller.loadFromAuctionProduct(AuctionProduct(
      thumbnail: 'x.jpg',
      thumbnailFullUrl: null,
      customVideoUrl: '',
      additionalImageFullUrls: null,
    ), isUpdate: false);
    expect(controller.existingThumbnailUrl, '');
    expect(controller.existingCustomVideoFilename, isNull);
    expect(controller.existingImageUrls, isEmpty);
  });

  test('loadFromAuctionProduct clears loaded fields when product is null', () {
    final controller = AddAuctionProductMediaController();
    addTearDown(controller.dispose);
    controller.loadFromAuctionProduct(AuctionProduct(
      thumbnail: 't.jpg',
      thumbnailFullUrl: ImageFullUrl(path: '/t.jpg'),
      seoInfo: SeoInfo(imageFullUrl: ImageFullUrl(path: '/seo.jpg')),
      customVideoUrl: 'v.mp4',
      additionalImageFullUrls: [ImageFullUrl(path: '/i.jpg', key: 'k')],
    ), isUpdate: false);
    expect(controller.existingImageUrls, ['/i.jpg']);

    var notifications = 0;
    controller.addListener(() => notifications++);
    controller.loadFromAuctionProduct(null, isUpdate: false);
    expect(notifications, 0);
    expect(controller.thumbnailFile, isNull);
    expect(controller.productImages, isEmpty);
    expect(controller.pickedMediaFile, isNull);
    expect(controller.existingImageUrls, isEmpty);
    expect(controller.existingThumbnailUrl, isNull);
    expect(controller.metaImageFile, isNull);
    expect(controller.existingMetaImageUrl, isNull);
    expect(controller.existingCustomVideoFilename, isNull);

    controller.loadFromAuctionProduct(AuctionProduct(
      additionalImageFullUrls: [ImageFullUrl(path: '/i.jpg', key: 'k')],
    ), isUpdate: false);
    controller.loadFromAuctionProduct(null);
    expect(notifications, 1);
  });

  test('removeExistingImageAt updates urls, keys and retained names', () {
    final controller = AddAuctionProductMediaController();
    addTearDown(controller.dispose);
    controller.loadFromAuctionProduct(AuctionProduct(
      additionalImageFullUrls: [
        ImageFullUrl(path: '/1.jpg', key: 'k1'),
        ImageFullUrl(path: '/2.jpg', key: 'k2'),
      ],
    ), isUpdate: false);
    expect(controller.retainedImageNames, isNull);
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.removeExistingImageAt(-1);
    controller.removeExistingImageAt(2);
    expect(controller.existingImageUrls, ['/1.jpg', '/2.jpg']);
    expect(controller.retainedImageNames, isNull);
    expect(notifications, 0);

    controller.removeExistingImageAt(0);
    expect(controller.existingImageUrls, ['/2.jpg']);
    expect(controller.retainedImageNames, ['k2']);
    expect(notifications, 1);
    expect(() => controller.retainedImageNames!.add('x'), throwsUnsupportedError);
    expect(() => controller.existingImageUrls.add('x'), throwsUnsupportedError);
    expect(() => controller.productImages.add(XFile('x.png')),
        throwsUnsupportedError);

    controller.removeExistingImageAt(0);
    expect(controller.existingImageUrls, isEmpty);
    expect(controller.retainedImageNames, isEmpty);
    expect(notifications, 2);
  });

  testWidgets('pickThumbnail stores thumbnail and mirrors it as meta image',
      (tester) async {
    final host =
        await _mount(tester, config: cfg.ConfigModel()..systemImageFileUploadMaxSize = 5);
    final picker = _PickerMock();
    addTearDown(picker.dispose);
    final png = picker.createPng();
    var notifications = 0;
    host.media.addListener(() => notifications++);

    await _runPick(tester, () => host.media.pickThumbnail());

    expect(host.media.thumbnailFile?.path, png);
    expect(host.media.existingThumbnailUrl, isNull);
    expect(host.media.metaImageFile?.path, png);
    expect(host.seo.seoMetaImage, png);
    expect(notifications, 1);

    // A second pick keeps the same meta image when it already matches.
    picker.path = null;
    await _runPick(tester, () => host.media.pickThumbnail());
    expect(notifications, 1);
    expect(host.media.thumbnailFile?.path, png);
  });

  testWidgets('pickThumbnail does not overwrite an existing or picked meta image',
      (tester) async {
    final host =
        await _mount(tester, config: cfg.ConfigModel()..systemImageFileUploadMaxSize = 5);
    final picker = _PickerMock();
    addTearDown(picker.dispose);
    final png = picker.createPng();

    host.media.loadFromAuctionProduct(AuctionProduct(
      seoInfo: SeoInfo(imageFullUrl: ImageFullUrl(path: '/seo.jpg')),
    ), isUpdate: false);
    await _runPick(tester, () => host.media.pickThumbnail());
    expect(host.media.thumbnailFile?.path, png);
    expect(host.media.existingThumbnailUrl, isNull);
    expect(host.media.metaImageFile, isNull);
    expect(host.media.existingMetaImageUrl, '/seo.jpg');
    expect(host.seo.seoMetaImage, isNull);

    host.media.clearExistingMetaImage();
    await _runPick(tester, () => host.media.pickMetaImage());
    expect(host.media.metaImageFile?.path, png);
    expect(host.seo.seoMetaImage, png);
    final second = File('${picker.dir.path}${Platform.pathSeparator}second.png');
    second.writeAsBytesSync([4, 5, 6]);
    picker.path = second.path;
    await _runPick(tester, () => host.media.pickThumbnail());
    expect(host.media.thumbnailFile?.path, second.path);
    expect(host.media.metaImageFile?.path, png);
    expect(host.seo.seoMetaImage, png);
  });

  testWidgets('pickMetaImage and pickProductImage update state through picker',
      (tester) async {
    final host =
        await _mount(tester, config: cfg.ConfigModel()..systemImageFileUploadMaxSize = 5);
    final picker = _PickerMock();
    addTearDown(picker.dispose);
    final png = picker.createPng();
    var notifications = 0;
    host.media.addListener(() => notifications++);

    await _runPick(tester, () => host.media.pickMetaImage());
    expect(host.media.metaImageFile?.path, png);
    expect(host.media.existingMetaImageUrl, isNull);
    expect(host.seo.seoMetaImage, png);
    expect(notifications, 1);

    await _runPick(tester, () => host.media.pickProductImage());
    expect(host.media.productImages.map((e) => e.path).toList(), [png]);
    expect(notifications, 2);

    host.media.removeProductImage(0);
    expect(host.media.productImages, isEmpty);
    expect(notifications, 3);
    host.media.removeProductImage(5);
    expect(notifications, 3);

    picker.path = null;
    await _runPick(tester, () => host.media.pickProductImage());
    expect(host.media.productImages, isEmpty);
    expect(notifications, 3);
  });

  testWidgets('remove and clear media helpers update state and sync meta image',
      (tester) async {
    final host = await _mount(tester, config: cfg.ConfigModel());
    host.media.loadFromAuctionProduct(AuctionProduct(
      thumbnail: 't.jpg',
      thumbnailFullUrl: ImageFullUrl(path: '/existing-thumb.jpg'),
      seoInfo: SeoInfo(imageFullUrl: ImageFullUrl(path: '/existing-meta.jpg')),
      customVideoUrl: 'existing.mp4',
    ), isUpdate: false);
    host.seo.updateSeoFields(metaImage: '/old-meta.jpg');
    var notifications = 0;
    host.media.addListener(() => notifications++);

    host.media.removeThumbnail();
    expect(host.media.thumbnailFile, isNull);
    expect(host.media.existingThumbnailUrl, '/existing-thumb.jpg');
    expect(notifications, 1);

    host.media.clearExistingThumbnail();
    expect(host.media.existingThumbnailUrl, isNull);
    expect(notifications, 2);

    host.media.clearExistingCustomVideo();
    expect(host.media.existingCustomVideoFilename, isNull);
    expect(notifications, 3);

    // Existing meta image present: removeMetaImage clears the picked file only.
    host.media.removeMetaImage();
    expect(host.media.metaImageFile, isNull);
    expect(host.media.existingMetaImageUrl, '/existing-meta.jpg');
    expect(host.seo.seoMetaImage, '/old-meta.jpg');
    expect(notifications, 4);

    // Clearing the existing meta image clears the controller SEO image.
    host.media.clearExistingMetaImage();
    expect(host.media.existingMetaImageUrl, isNull);
    expect(host.seo.seoMetaImage, '');
    expect(notifications, 5);

    // Without an existing meta image removeMetaImage also clears SEO image.
    host.seo.updateSeoFields(metaImage: '/stale.jpg');
    host.media.removeMetaImage();
    expect(host.seo.seoMetaImage, '');
    expect(notifications, 6);

    host.media.removeMediaFile();
    expect(host.media.pickedMediaFile, isNull);
    expect(notifications, 7);
  });

  testWidgets('reset clears every media field and notifies once', (tester) async {
    final host = await _mount(tester, config: cfg.ConfigModel());
    host.media.loadFromAuctionProduct(AuctionProduct(
      thumbnail: 't.jpg',
      thumbnailFullUrl: ImageFullUrl(path: '/t.jpg'),
      seoInfo: SeoInfo(imageFullUrl: ImageFullUrl(path: '/m.jpg')),
      customVideoUrl: 'v.mp4',
      additionalImageFullUrls: [
        ImageFullUrl(path: '/i1.jpg', key: 'k1'),
        ImageFullUrl(path: '/i2.jpg', key: 'k2'),
      ],
    ), isUpdate: false);
    host.media.removeExistingImageAt(0);
    expect(host.media.retainedImageNames, ['k2']);
    var notifications = 0;
    host.media.addListener(() => notifications++);

    host.media.reset();

    expect(host.media.thumbnailFile, isNull);
    expect(host.media.productImages, isEmpty);
    expect(host.media.pickedMediaFile, isNull);
    expect(host.media.existingImageUrls, isEmpty);
    expect(host.media.existingThumbnailUrl, isNull);
    expect(host.media.metaImageFile, isNull);
    expect(host.media.existingMetaImageUrl, isNull);
    expect(host.media.existingCustomVideoFilename, isNull);
    expect(host.media.retainedImageNames, isNull);
    expect(notifications, 1);
  });

  testWidgets('meta image sync tolerates a missing SEO controller', (tester) async {
    final host = await _mount(
      tester,
      config: cfg.ConfigModel()..systemImageFileUploadMaxSize = 5,
      withSeo: false,
    );
    final picker = _PickerMock();
    addTearDown(picker.dispose);
    final png = picker.createPng();

    await _runPick(tester, () => host.media.pickMetaImage());
    expect(host.media.metaImageFile?.path, png);
    host.media.removeMetaImage();
    expect(host.media.metaImageFile, isNull);
  });

  testWidgets('pickSingleMedia handles cancel, invalid type and size limit',
      (tester) async {
    final mocks = _MediaChannelMocks();
    mocks.install();
    addTearDown(mocks.dispose);
    final host = await _mount(
      tester,
      config: cfg.ConfigModel()..systemGeneralFileUploadMaxSize = 2,
    );
    final context = tester.element(find.byType(Scaffold));
    final states = <bool>[];
    host.media.addListener(() => states.add(host.media.isPickingMedia));

    // Cancelled picker.
    mocks.cancel = true;
    await _runPick(tester, () => host.media.pickSingleMedia());
    expect(states, [true, false]);
    expect(host.media.pickedMediaFile, isNull);
    expect(mocks.thumbnailCalls, 0);
    expect(mocks.filePickerMethods, ['custom']);

    // Unsupported extension.
    mocks.cancel = false;
    mocks.createFile('clip.pdf', 10);
    states.clear();
    await _runPick(tester, () => host.media.pickSingleMedia());
    await tester.pump();
    expect(states, [true, false]);
    expect(host.media.pickedMediaFile, isNull);
    expect(mocks.thumbnailCalls, 0);
    expect(find.text('invalid_file_type'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();

    // Over the configured size limit.
    mocks.createFile('clip.mp4', 3 * 1024 * 1024);
    states.clear();
    await _runPick(tester, () => host.media.pickSingleMedia());
    await tester.pump();
    expect(states, [true, false]);
    expect(host.media.pickedMediaFile, isNull);
    expect(mocks.thumbnailCalls, 0);
    expect(find.text('maximum_file_size 2.0MB'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();
  });

  testWidgets('pickSingleMedia stores picked video with thumbnail',
      (tester) async {
    final mocks = _MediaChannelMocks();
    mocks.install();
    addTearDown(mocks.dispose);
    mocks.createFile('clip.MP4', 512);
    mocks.thumbnailResult = 'C:/cache/thumb.png';
    final host = await _mount(
      tester,
      config: cfg.ConfigModel()..systemGeneralFileUploadMaxSize = 2,
    );
    final states = <bool>[];
    host.media.addListener(() => states.add(host.media.isPickingMedia));

    await _runPick(tester, () => host.media.pickSingleMedia());

    expect(states, [true, false]);
    expect(host.media.isPickingMedia, isFalse);
    final picked = host.media.pickedMediaFile;
    expect(picked, isNotNull);
    expect(picked!.isVideo, isTrue);
    expect(picked.thumbnailPath, 'C:/cache/thumb.png');
    expect(picked.file?.path, mocks.path);
    expect(mocks.thumbnailCalls, 1);

    host.media.removeMediaFile();
    expect(host.media.pickedMediaFile, isNull);
  });

  testWidgets('pickSingleMedia falls back to the default max size when config is missing',
      (tester) async {
    final mocks = _MediaChannelMocks();
    mocks.install();
    addTearDown(mocks.dispose);
    mocks.createFile('clip.mp4', 11 * 1024 * 1024);
    final host = await _mount(tester, config: null);
    final context = tester.element(find.byType(Scaffold));

    await _runPick(tester, () => host.media.pickSingleMedia());
    await tester.pump();

    expect(host.media.pickedMediaFile, isNull);
    expect(find.text('maximum_file_size 10.0MB'), findsOneWidget);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    await tester.pump();
  });

  test('regression: loadFromAuctionProduct(null) clears retained image state', () {
    final controller = AddAuctionProductMediaController();
    addTearDown(controller.dispose);
    controller.loadFromAuctionProduct(AuctionProduct(
      additionalImageFullUrls: [
        ImageFullUrl(path: '/1.jpg', key: 'k1'),
        ImageFullUrl(path: '/2.jpg', key: 'k2'),
      ],
    ), isUpdate: false);
    controller.removeExistingImageAt(0);
    expect(controller.retainedImageNames, ['k2']);

    controller.loadFromAuctionProduct(null, isUpdate: false);

    expect(controller.existingImageUrls, isEmpty);
    expect(controller.retainedImageNames, isNull);
  });

  testWidgets(
      'regression: pickSingleMedia resets picking flag when thumbnail generation fails',
      (tester) async {
    final mocks = _MediaChannelMocks();
    mocks.install();
    addTearDown(mocks.dispose);
    mocks.createFile('clip.mp4', 512);
    mocks.thumbnailError = PlatformException(code: 'thumbnail-failed');
    final host = await _mount(
      tester,
      config: cfg.ConfigModel()..systemGeneralFileUploadMaxSize = 2,
    );

    Object? caught;
    await tester.runAsync(() async {
      try {
        await host.media.pickSingleMedia();
      } catch (error) {
        caught = error;
      }
    });
    await tester.pump();

    expect(caught, isA<PlatformException>());
    expect(host.media.isPickingMedia, isFalse);
    expect(host.media.pickedMediaFile, isNull);
  });
}
