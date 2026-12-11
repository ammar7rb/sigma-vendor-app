import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/auth/screens/login_screen.dart';

void main() {
  test('login accepts a mobile number or an email in the same field', () {
    expect(LoginScreen.identity(' 01012345678 '), '01012345678');
    expect(LoginScreen.identity('+201012345678'), '01012345678');
    expect(LoginScreen.identity('٠١٠١٢٣٤٥٦٧٨'), '01012345678');
    expect(LoginScreen.identity('vendor@example.com'), 'vendor@example.com');
  });

  test('login refuses anything else', () {
    for (final input in ['', '123', 'vendor', '0101234567']) {
      expect(LoginScreen.identity(input), isNull, reason: input);
    }
  });
}
