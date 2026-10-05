import 'package:flutter_test/flutter_test.dart';
import 'package:do_an_tot_nghiem/core/auth_service.dart';

void main() {
  group('AuthResult tests', () {
    test('AuthResult.ok creates a successful result', () {
      const result = AuthResult.ok();
      expect(result.success, isTrue);
      expect(result.errorMessage, isNull);
    });

    test('AuthResult.err creates a failure result with message', () {
      const result = AuthResult.err('Lỗi thử nghiệm');
      expect(result.success, isFalse);
      expect(result.errorMessage, equals('Lỗi thử nghiệm'));
    });
  });
}
