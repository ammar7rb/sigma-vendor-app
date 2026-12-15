import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sensitive values never enter application diagnostics', () {
    final call = RegExp(r'^\s*(?:debugPrint|print|log)\(');
    final privateData = RegExp(
      r'\b(?:accessToken|loginStatusMessage|reviewBody|messageBody|'
      r'openFileUrl|placeOrderBody|identityImage|_pickAddress|filePath|'
      r'compressedImageFile|imageForUpload|selectedDigitalProductFile|'
      r'_digitalProductFileName|phone|deliveryManId|_details)\b|'
      r'\b(?:request|response|res|apiResponse)\.(?:data|error|body|fields|files)\b',
      caseSensitive: false,
    );
    final matches = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var index = 0; index < lines.length; index++) {
        final line = lines[index];
        if (call.hasMatch(line) && privateData.hasMatch(line)) {
          matches.add('${file.path}:${index + 1}');
        }
      }
    }
    expect(matches, isEmpty);
  });
}
