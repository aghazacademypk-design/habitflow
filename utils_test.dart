import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/core/utils.dart';

void main() {
  test('dayKey zero-pads month and day', () {
    expect(dayKey(DateTime(2026, 3, 5)), '2026-03-05');
  });

  test('password hashing is deterministic per salt and differs across salts', () {
    final salt = randomSalt();
    expect(hashPassword('secret1', salt), hashPassword('secret1', salt));
    expect(hashPassword('secret1', salt), isNot(hashPassword('secret2', salt)));
    expect(hashPassword('secret1', salt), isNot(hashPassword('secret1', randomSalt())));
  });

  test('constantTimeEquals', () {
    expect(constantTimeEquals('abc', 'abc'), isTrue);
    expect(constantTimeEquals('abc', 'abd'), isFalse);
    expect(constantTimeEquals('abc', 'abcd'), isFalse);
  });
}
