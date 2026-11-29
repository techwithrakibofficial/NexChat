import 'package:flutter_test/flutter_test.dart';
import 'package:nexchat/features/auth/auth_validation.dart';

void main() {
  test('Email rejects missing address parts and embedded whitespace', () {
    for (final value in ['', 'name', '@example.com', 'a b@example.com']) {
      expect(validateEmail(value), isNotNull);
    }
    expect(validateEmail(' person@example.com '), isNull);
  });

  test('New password requires at least 12 characters', () {
    expect(validateNewPassword('short'), isNotNull);
    expect(validateNewPassword('twelveChars!'), isNull);
    expect(validateNewPassword(' a long passphrase '), isNull);
    expect(validateNewPassword('            '), isNotNull);
  });

  test('Names are required, bounded and reject control or markup chars', () {
    expect(validatePersonName(''), isNotNull);
    expect(validatePersonName('Rakib'), isNull);
    expect(validatePersonName('A' * 51), isNotNull);
    expect(validatePersonName('<script>'), isNotNull);
  });
}
