import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_image_widget.dart';
import 'package:sixvalley_vendor_app/features/chat/controllers/chat_controller.dart';
import 'package:sixvalley_vendor_app/features/chat/domain/models/message_model.dart';
import 'package:sixvalley_vendor_app/features/chat/domain/services/chat_service_interface.dart';
import 'package:sixvalley_vendor_app/features/chat/widgets/message_bubble_widget.dart';
import 'package:sixvalley_vendor_app/localization/app_localization.dart';
import 'package:sixvalley_vendor_app/localization/controllers/localization_controller.dart';
import 'package:sixvalley_vendor_app/theme/controllers/theme_controller.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';

class _ChatService implements ChatServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeLocalization extends Fake
    with ChangeNotifier
    implements LocalizationController {
  @override
  bool get isLtr => true;

  @override
  Locale get locale => const Locale('en');
}

String _isoLocal(DateTime value) {
  String two(int number) => number.toString().padLeft(2, '0');
  return '${value.year.toString().padLeft(4, '0')}-${two(value.month)}-${two(value.day)}'
      'T${two(value.hour)}:${two(value.minute)}:${two(value.second)}.'
      '${value.millisecond.toString().padLeft(3, '0')}';
}

class _BubbleHarness {
  _BubbleHarness(this.controller, this.theme, this.localization);

  final ChatController controller;
  final _FakeTheme theme;
  final _FakeLocalization localization;

  void dispose() {
    controller.dispose();
    theme.dispose();
    localization.dispose();
  }
}

Future<_BubbleHarness> _pumpBubble(
  WidgetTester tester,
  Message message, {
  Message? previous,
  Message? next,
}) async {
  final controller = ChatController(chatServiceInterface: _ChatService());
  final theme = _FakeTheme();
  final localization = _FakeLocalization();
  addTearDown(() {
    controller.dispose();
    theme.dispose();
    localization.dispose();
  });
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<ChatController>.value(value: controller),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
      ChangeNotifierProvider<LocalizationController>.value(value: localization),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en')],
      localizationsDelegates: const [
        _KeyLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: MessageBubbleWidget(
          message: message,
          previous: previous,
          next: next,
        ),
      ),
    ),
  ));
  await tester.pump();
  return _BubbleHarness(controller, theme, localization);
}

void main() {
  testWidgets('own message shows text, hides avatar and reveals time on tap',
      (tester) async {
    final now = DateTime.now();
    final message = Message(
      id: 7,
      message: 'Hello seller',
      sentBySeller: true,
      sentByCustomer: false,
      createdAt: _isoLocal(now),
    );
    final harness = await _pumpBubble(tester, message);

    expect(tester.takeException(), isNull);
    expect(find.text('Hello seller'), findsOneWidget);
    expect(find.byType(CustomImageWidget), findsNothing);
    expect(tester.getSize(find.byType(AnimatedContainer)).height, 0.0);
    expect(harness.controller.onMessageTimeShowID, '');

    await tester.tap(find.text('Hello seller'));
    await tester.pumpAndSettle();

    expect(harness.controller.onMessageTimeShowID, '7');
    expect(tester.getSize(find.byType(AnimatedContainer)).height, 25.0);
    final shownTime = harness.controller.getOnPressChatTime(message);
    expect(shownTime, isNotNull);
    expect(find.text(shownTime!), findsOneWidget);

    await tester.tap(find.text('Hello seller'));
    await tester.pumpAndSettle();
    expect(harness.controller.onMessageTimeShowID, '');
    expect(tester.getSize(find.byType(AnimatedContainer)).height, 0.0);
  });

  testWidgets('receiver avatar shows on first message and hides for consecutive same sender',
      (tester) async {
    final now = DateTime.now();
    final message = Message(
      id: 8,
      message: 'Need help',
      sentBySeller: false,
      sentByCustomer: true,
      createdAt: _isoLocal(now),
    );
    await _pumpBubble(tester, message);
    expect(tester.takeException(), isNull);
    expect(find.text('Need help'), findsOneWidget);
    expect(find.byType(CustomImageWidget), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await _pumpBubble(
      tester,
      message,
      previous: Message(
        id: 7,
        message: 'Message before',
        sentByCustomer: true,
        sentBySeller: false,
        createdAt: _isoLocal(now.subtract(const Duration(minutes: 1))),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Need help'), findsOneWidget);
    expect(find.byType(CustomImageWidget), findsNothing);
  });

  testWidgets('different previous sender keeps the receiver avatar visible',
      (tester) async {
    final now = DateTime.now();
    final message = Message(
      id: 8,
      message: 'Need help',
      sentBySeller: false,
      sentByCustomer: true,
      createdAt: _isoLocal(now),
    );
    await _pumpBubble(
      tester,
      message,
      previous: Message(
        id: 6,
        message: 'Seller reply',
        sentBySeller: true,
        sentByCustomer: false,
        createdAt: _isoLocal(now.subtract(const Duration(minutes: 1))),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(CustomImageWidget), findsOneWidget);
  });

  testWidgets('file attachments render key and size with download action',
      (tester) async {
    final now = DateTime.now();
    final message = Message(
      id: 9,
      message: 'Invoice',
      sentBySeller: true,
      sentByCustomer: false,
      createdAt: _isoLocal(now),
      attachment: [
        Attachment(
          type: 'file',
          key: 'doc.pdf',
          path: 'https://example.com/doc.pdf',
          size: '2MB',
        ),
      ],
    );
    await _pumpBubble(tester, message);

    expect(tester.takeException(), isNull);
    expect(find.text('Invoice'), findsOneWidget);
    expect(find.text('doc.pdf'), findsOneWidget);
    expect(find.text('2MB'), findsOneWidget);
    expect(find.byIcon(Icons.file_download_outlined), findsOneWidget);
    expect(find.byType(ImageGridLayout), findsNothing);
  });

  testWidgets('media attachments render image grid and download button for both sides',
      (tester) async {
    final now = DateTime.now();
    final media = Attachment(
      type: 'media',
      key: 'a.png',
      path: 'https://example.com/a.png',
      size: '10KB',
    );
    final ownMessage = Message(
      id: 10,
      message: 'Photo',
      sentBySeller: true,
      sentByCustomer: false,
      createdAt: _isoLocal(now),
      attachment: [media],
    );
    await _pumpBubble(tester, ownMessage);
    expect(tester.takeException(), isNull);
    expect(find.byType(ImageGridLayout), findsOneWidget);
    expect(find.byIcon(Icons.file_download_outlined), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final customerMessage = Message(
      id: 11,
      message: 'Photo',
      sentBySeller: false,
      sentByCustomer: true,
      createdAt: _isoLocal(now),
      attachment: [media],
    );
    await _pumpBubble(tester, customerMessage);
    expect(tester.takeException(), isNull);
    expect(find.byType(ImageGridLayout), findsOneWidget);
    expect(find.byIcon(Icons.file_download_outlined), findsOneWidget);
    expect(find.byType(CustomImageWidget), findsWidgets);
  });

  testWidgets('empty message text skips the text bubble but keeps spacing padding',
      (tester) async {
    final now = DateTime.now();
    final message = Message(
      id: 12,
      message: '',
      sentBySeller: true,
      sentByCustomer: false,
      createdAt: _isoLocal(now),
    );
    await _pumpBubble(tester, message);

    expect(tester.takeException(), isNull);
    expect(find.byType(InkWell), findsNothing);
    expect(tester.getSize(find.byType(AnimatedContainer)).height, 0.0);
    expect(
      tester
          .widgetList<Padding>(find.byType(Padding))
          .any((padding) =>
              padding.padding ==
              const EdgeInsets.symmetric(horizontal: Dimensions.paddingEye)),
      isTrue,
    );
  });
}
