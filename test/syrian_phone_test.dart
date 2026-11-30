import 'package:adv/core/utils/syrian_phone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeSyrianPhone', () {
    test('accepts all four documented formats', () {
      expect(normalizeSyrianPhone('+963912345678'), '0912345678');
      expect(normalizeSyrianPhone('00963912345678'), '0912345678');
      expect(normalizeSyrianPhone('0912345678'), '0912345678');
      expect(normalizeSyrianPhone('912345678'), '0912345678');
    });

    test('strips spaces and dashes before validating', () {
      expect(normalizeSyrianPhone('+963 912 345 678'), '0912345678');
      expect(normalizeSyrianPhone('00963-912-345-678'), '0912345678');
      expect(normalizeSyrianPhone('0912 345 678'), '0912345678');
      expect(normalizeSyrianPhone(' 912-345-678 '), '0912345678');
    });

    test('rejects too short and too long numbers', () {
      expect(normalizeSyrianPhone('091234567'), isNull);
      expect(normalizeSyrianPhone('09123456789'), isNull);
      expect(normalizeSyrianPhone('91234567'), isNull);
    });

    test('rejects landlines, non-mobile +963 numbers and letters', () {
      expect(normalizeSyrianPhone('0111234567'), isNull);
      expect(normalizeSyrianPhone('+963112345678'), isNull);
      expect(normalizeSyrianPhone('00963112345678'), isNull);
      expect(normalizeSyrianPhone('09abc45678'), isNull);
      expect(normalizeSyrianPhone('not a phone'), isNull);
    });

    test('rejects empty and whitespace-only input', () {
      expect(normalizeSyrianPhone(''), isNull);
      expect(normalizeSyrianPhone('   '), isNull);
    });
  });
}
