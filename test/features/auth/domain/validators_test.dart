import 'package:flutter_test/flutter_test.dart';
import 'package:mediai/core/utils/validators.dart';

void main() {
  group('Validators Testing', () {
    test('email validation - empty', () {
      expect(Validators.validateEmail(''), 'Please enter your email');
      expect(Validators.validateEmail(null), 'Please enter your email');
    });

    test('email validation - invalid format', () {
      expect(Validators.validateEmail('test'), 'Please enter a valid email address');
      expect(Validators.validateEmail('test@'), 'Please enter a valid email address');
      expect(Validators.validateEmail('test@domain'), 'Please enter a valid email address');
      expect(Validators.validateEmail('test.com'), 'Please enter a valid email address');
    });

    test('email validation - valid format', () {
      expect(Validators.validateEmail('test@domain.com'), null);
      expect(Validators.validateEmail('user.name@sub.domain.co.uk'), null);
    });

    test('password validation - empty', () {
      expect(Validators.validatePassword(''), 'Please enter a password');
      expect(Validators.validatePassword(null), 'Please enter a password');
    });

    test('password validation - too short', () {
      expect(Validators.validatePassword('12345'), 'Password must be at least 6 characters');
    });

    test('password validation - valid', () {
      expect(Validators.validatePassword('123456'), null);
      expect(Validators.validatePassword('password123'), null);
    });

    test('confirm password validation - empty', () {
      expect(Validators.validateConfirmPassword('', 'password'), 'Please confirm your password');
      expect(Validators.validateConfirmPassword(null, 'password'), 'Please confirm your password');
    });

    test('confirm password validation - not matching', () {
      expect(Validators.validateConfirmPassword('pass123', 'password'), 'Passwords do not match');
    });

    test('confirm password validation - matching', () {
      expect(Validators.validateConfirmPassword('password', 'password'), null);
    });
  });
}
