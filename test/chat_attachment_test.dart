import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/chat/controllers/chat_controller.dart';
import 'package:sixvalley_vendor_app/features/chat/domain/services/chat_service_interface.dart';

class _Chat implements ChatServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('combined size is checked even below the maximum count', () {
    expect(ChatController.exceedsDocumentLimit(10 + 10 + 6), isTrue);
    expect(ChatController.exceedsDocumentLimit(10 + 10 + 5), isFalse);
    expect(ChatController.exceedsDocumentLimit(double.infinity), isTrue);
    expect(ChatController.exceedsDocumentLimit(double.nan), isTrue);
  });

  test('removing an already cleared file is harmless', () async {
    final controller = ChatController(chatServiceInterface: _Chat());
    addTearDown(controller.dispose);
    await controller.pickOtherFile(true, index: 0);
    expect(controller.pickedFIleCrossMaxLimit, isFalse);
  });

  test('size checks never depend on file count or previous extension errors', () {
    final source = File('lib/features/chat/controllers/chat_controller.dart')
        .readAsStringSync();
    expect(source, isNot(contains('length == AppConstants.maxLimitOfTotalFileSent')));
    expect(source, isNot(contains('!hasInvalidFile && fileSize')));
  });
}
