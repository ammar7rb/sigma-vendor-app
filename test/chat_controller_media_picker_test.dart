import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/chat/controllers/chat_controller.dart';
import 'package:sixvalley_vendor_app/features/chat/domain/models/media_file_model.dart';
import 'package:sixvalley_vendor_app/features/chat/domain/services/chat_service_interface.dart';
import 'package:sixvalley_vendor_app/features/splash/controllers/splash_controller.dart';
import 'package:sixvalley_vendor_app/features/splash/domain/models/config_model.dart';
import 'package:sixvalley_vendor_app/main.dart' show navigatorKey;

class _ChatService implements ChatServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplash extends Fake
    with ChangeNotifier
    implements SplashController {
  _FakeSplash(this._configModel);

  final ConfigModel? _configModel;

  @override
  ConfigModel? get configModel => _configModel;
}

class _TempMedia {
  _TempMedia()
      : dir = Directory.systemTemp.createTempSync('vendor_chat_media_test');

  final Directory dir;
  int _next = 0;

  XFile create({int bytes = 16}) {
    final file = File(
        '${dir.path}${Platform.pathSeparator}file_${_next++}.png');
    file.writeAsBytesSync(List<int>.filled(bytes, 0));
    return XFile(file.path);
  }

  MediaFileModel model({int bytes = 16}) {
    final file = create(bytes: bytes);
    return MediaFileModel(
        file: file, thumbnailPath: file.path, isVideo: false);
  }

  void dispose() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

class _ChatHost {
  _ChatHost(this.controller, this.splash);

  final ChatController controller;
  final _FakeSplash splash;
}

Future<_ChatHost> _pumpChatHost(
  WidgetTester tester, {
  ConfigModel? config,
}) async {
  final splash = _FakeSplash(config ?? ConfigModel());
  final controller = ChatController(chatServiceInterface: _ChatService());
  addTearDown(() {
    controller.dispose();
    splash.dispose();
  });
  await tester.pumpWidget(ChangeNotifierProvider<SplashController>.value(
    value: splash,
    child: MaterialApp(
      navigatorKey: navigatorKey,
      home: const Scaffold(body: SizedBox()),
    ),
  ));
  await tester.pump();
  return _ChatHost(controller, splash);
}

Future<void> _pick(
  WidgetTester tester,
  ChatController controller,
  void Function() action,
) async {
  action();
  for (var i = 0; i < 20 && controller.hasPicked; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
  }
  expect(controller.hasPicked, isFalse);
}

void main() {
  testWidgets('removing a media item at an index resets flags and send state',
      (tester) async {
    final temp = _TempMedia();
    addTearDown(temp.dispose);
    final host = await _pumpChatHost(tester);
    final first = temp.model();
    final second = temp.model();
    host.controller.pickedMediaFileModelList = [first, second];
    host.controller.pickedImageCrossMaxLength = true;
    host.controller.hasPicked = true;

    await _pick(
        tester, host.controller, () => host.controller.pickMultipleMedia(true, index: 0));

    expect(host.controller.pickedMediaFileModelList, [second]);
    expect(identical(host.controller.pickedMediaFileModelList!.single, second),
        isTrue);
    expect(host.controller.pickedImageCrossMaxLength, isFalse);
    expect(host.controller.pickedFIleCrossMaxLimit, isFalse);
    expect(host.controller.singleFIleCrossMaxLimit, isFalse);
    expect(host.controller.hasPicked, isFalse);
    expect(host.controller.isSendButtonActive, isTrue);
  });

  testWidgets('removing with no index keeps the list and still refreshes limits',
      (tester) async {
    final temp = _TempMedia();
    addTearDown(temp.dispose);
    final host = await _pumpChatHost(tester);
    final model = temp.model();
    host.controller.pickedMediaFileModelList = [model];
    host.controller.pickedImageCrossMaxLength = true;
    host.controller.hasPicked = true;

    await _pick(tester, host.controller,
        () => host.controller.pickMultipleMedia(true));

    expect(host.controller.pickedMediaFileModelList, [model]);
    expect(host.controller.pickedImageCrossMaxLength, isFalse);
    expect(host.controller.pickedFIleCrossMaxLimit, isFalse);
    expect(host.controller.singleFIleCrossMaxLimit, isFalse);
    expect(host.controller.hasPicked, isFalse);
    expect(host.controller.isSendButtonActive, isTrue);
  });

  testWidgets('removing the last item deactivates the send button',
      (tester) async {
    final temp = _TempMedia();
    addTearDown(temp.dispose);
    final host = await _pumpChatHost(tester);
    host.controller.pickedMediaFileModelList = [temp.model()];

    await _pick(
        tester, host.controller, () => host.controller.pickMultipleMedia(true, index: 0));

    expect(host.controller.pickedMediaFileModelList, isEmpty);
    expect(host.controller.isSendButtonActive, isFalse);
    expect(host.controller.hasPicked, isFalse);
  });

  testWidgets('total count limit trips above five files and clears below it',
      (tester) async {
    final temp = _TempMedia();
    addTearDown(temp.dispose);
    final host = await _pumpChatHost(tester);
    host.controller.pickedMediaFileModelList =
        List.generate(6, (_) => temp.model());

    await _pick(tester, host.controller,
        () => host.controller.pickMultipleMedia(true));
    expect(host.controller.pickedMediaFileModelList!.length, 6);
    expect(host.controller.pickedImageCrossMaxLength, isTrue);
    expect(host.controller.pickedFIleCrossMaxLimit, isFalse);
    expect(host.controller.isSendButtonActive, isFalse);

    await _pick(tester, host.controller,
        () => host.controller.pickMultipleMedia(true, index: 0));
    expect(host.controller.pickedMediaFileModelList!.length, 5);
    expect(host.controller.pickedImageCrossMaxLength, isFalse);
    expect(host.controller.pickedFIleCrossMaxLimit, isFalse);
    expect(host.controller.isSendButtonActive, isTrue);
  });

  testWidgets('size limits from splash config flag single and combined overflow',
      (tester) async {
    final temp = _TempMedia();
    addTearDown(temp.dispose);
    final config = ConfigModel();
    config.systemGeneralFileUploadMaxSize = 0;
    final host = await _pumpChatHost(tester, config: config);
    host.controller.pickedMediaFileModelList = [temp.model()];

    await _pick(tester, host.controller,
        () => host.controller.pickMultipleMedia(true));

    expect(host.controller.singleFIleCrossMaxLimit, isTrue);
    expect(host.controller.pickedFIleCrossMaxLimit, isTrue);
    expect(host.controller.pickedImageCrossMaxLength, isFalse);
    // The controller flag covers count limits; SendMessageWidget also checks
    // pickedFIleCrossMaxLimit/singleFIleCrossMaxLimit when rendering the button.
    expect(host.controller.isSendButtonActive, isTrue);
    expect(host.controller.hasPicked, isFalse);
  });

  testWidgets('default config accepts a small single file', (tester) async {
    final temp = _TempMedia();
    addTearDown(temp.dispose);
    final host = await _pumpChatHost(tester);
    host.controller.pickedMediaFileModelList = [temp.model()];

    await _pick(tester, host.controller,
        () => host.controller.pickMultipleMedia(true));

    expect(host.controller.singleFIleCrossMaxLimit, isFalse);
    expect(host.controller.pickedFIleCrossMaxLimit, isFalse);
    expect(host.controller.pickedImageCrossMaxLength, isFalse);
    expect(host.controller.isSendButtonActive, isTrue);
  });

  test('isVideoExtension checks the lowercased last extension', () {
    final controller = ChatController(chatServiceInterface: _ChatService());
    addTearDown(controller.dispose);

    expect(controller.isVideoExtension('clip.mp4'), isTrue);
    expect(controller.isVideoExtension('clip.MP4'), isTrue);
    expect(controller.isVideoExtension('folder/clip.mkv'), isTrue);
    expect(controller.isVideoExtension('image.png'), isFalse);
    expect(controller.isVideoExtension('noextension'), isFalse);
  });

  test('toggleMediaSendingButtonActive respects presence and length flags', () {
    final controller = ChatController(chatServiceInterface: _ChatService());
    addTearDown(controller.dispose);

    controller.pickedMediaFileModelList = [
      MediaFileModel(file: XFile('a.png'), thumbnailPath: 'a.png', isVideo: false)
    ];
    controller.toggleMediaSendingButtonActive();
    expect(controller.isSendButtonActive, isTrue);

    controller.pickedImageCrossMaxLength = true;
    controller.toggleMediaSendingButtonActive();
    expect(controller.isSendButtonActive, isFalse);

    controller.pickedImageCrossMaxLength = false;
    controller.pickedMediaFileModelList = [];
    controller.toggleMediaSendingButtonActive();
    expect(controller.isSendButtonActive, isFalse);
  });

  test('toggleOnClickMessage switches and clears the visible time id', () {
    final controller = ChatController(chatServiceInterface: _ChatService());
    addTearDown(controller.dispose);

    controller.toggleOnClickMessage(onMessageTimeShowID: '5');
    expect(controller.isClickedOnMessage, isTrue);
    expect(controller.onMessageTimeShowID, '5');

    controller.toggleOnClickMessage(onMessageTimeShowID: '6');
    expect(controller.isClickedOnMessage, isTrue);
    expect(controller.onMessageTimeShowID, '6');

    controller.toggleOnClickMessage(onMessageTimeShowID: '6');
    expect(controller.isClickedOnMessage, isFalse);
    expect(controller.onMessageTimeShowID, '');
  });

  test('getExtractSizeInMB parses supported units only', () {
    final controller = ChatController(chatServiceInterface: _ChatService());
    addTearDown(controller.dispose);

    expect(controller.getExtractSizeInMB('2M'), 2);
    expect(controller.getExtractSizeInMB(' 1.5 MB '), 1.5);
    expect(controller.getExtractSizeInMB('1GB'), 1024);
    expect(controller.getExtractSizeInMB('1g'), 1024);
    expect(controller.getExtractSizeInMB('500KB'), isNull);
    expect(controller.getExtractSizeInMB('bad'), isNull);
  });
}
