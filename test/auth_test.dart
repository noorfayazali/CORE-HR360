import 'package:flutter_test/flutter_test.dart';
import 'package:hr360/services/auth_service.dart';

void main() {
  group('AuthService Tests', () {
    setUp(() {
      // Static methods don't need instantiation
    });

    group('Password Validation Tests', () {
      test('Valid strong password returns true', () {
        expect(AuthService.isPasswordStrong('Test123!'), isTrue);
        expect(AuthService.isPasswordStrong('StrongPass1@'), isTrue);
        expect(AuthService.isPasswordStrong('MyP@ssw0rd'), isTrue);
      });

      test('Weak passwords return false', () {
        expect(AuthService.isPasswordStrong('weak'), isFalse);
        expect(AuthService.isPasswordStrong('password'), isFalse);
        expect(AuthService.isPasswordStrong('PASSWORD'), isFalse);
        expect(AuthService.isPasswordStrong('12345678'), isFalse);
        expect(AuthService.isPasswordStrong('Test123'),
            isFalse); // Missing special char
      });
    });

    group('Email Validation Tests', () {
      test('Valid email formats', () {
        expect(
            RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                .hasMatch('test@example.com'),
            isTrue);
        expect(
            RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                .hasMatch('user.name@domain.co.uk'),
            isTrue);
      });

      test('Invalid email formats', () {
        expect(
            RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                .hasMatch('invalid-email'),
            isFalse);
        expect(RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch('test@'),
            isFalse);
        expect(
            RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch('@domain.com'),
            isFalse);
      });
    });
  });
}
