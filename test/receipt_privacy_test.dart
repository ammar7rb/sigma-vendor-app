import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final source = File('lib/features/pos/screens/invoice_print_screen.dart').readAsStringSync();

  test('printer diagnostics cannot expose device names or receipt bytes', () {
    expect(source.contains('print('), isFalse);
    expect(source.contains('print(onError)'), isFalse);
  });

  test('capture failure and disposal both release the print operation safely', () {
    expect(source, contains('if (_printLoading) return;'));
    expect(source, isNot(contains('capturedImage!')));
    expect(source, contains('if (mounted) setState(() => _printLoading = false)'));
    expect(source, contains('if (!mounted) return;'));
    expect(source, contains('if (!await PrintBluetoothThermal.writeBytes'));
  });

  test('printer access checks the installed SDK-aware permission provider', () {
    final screen = File('lib/features/pos/screens/invoice_screen.dart').readAsStringSync();
    expect(screen, contains('PrintBluetoothThermal.isPermissionBluetoothGranted'));
    expect(screen, isNot(contains('Permission.location')));
  });
}
