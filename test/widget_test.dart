import 'package:flutter_test/flutter_test.dart';
import 'package:khidmah/core/config/env.dart';

void main() {
  test('Env exposes oauth redirect', () {
    expect(Env.oauthRedirectUrl, 'khidmah://login-callback');
  });
}
