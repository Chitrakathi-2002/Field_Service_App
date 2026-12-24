import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/core/validation/validators.dart';

void main() {
  test('email', () {
    expect(Validators.email('a@b.co'), isNull);
    expect(Validators.email(' a@b.co '), isNull);
    expect(Validators.email('ab.co'), isNotNull);
    expect(Validators.email(''), isNotNull);
    expect(Validators.email(null), isNotNull);
  });

  test('mobile matches the server pattern ^\\+?[0-9]{10,14}\$', () {
    expect(Validators.mobile('9876543210'), isNull);
    expect(Validators.mobile('+919876543210'), isNull);
    expect(Validators.mobile('98765'), isNotNull);
    expect(Validators.mobile('98765-43210'), isNotNull);
    expect(Validators.mobile('123456789012345'), isNotNull);
  });

  test('newPassword matches the server policy (8+, letter and digit)', () {
    expect(Validators.newPassword('Secret123'), isNull);
    expect(Validators.newPassword('short1'), isNotNull);
    expect(Validators.newPassword('allletters'), isNotNull);
    expect(Validators.newPassword('12345678'), isNotNull);
    expect(Validators.newPassword(null), isNotNull);
  });

  test('name and required', () {
    expect(Validators.name('Al'), isNull);
    expect(Validators.name(' A '), isNotNull);
    expect(Validators.required('  ', 'Email'), 'Email is required');
  });

  test('matches compares against the current value', () {
    var other = 'abc';
    final check = Validators.matches(() => other);
    expect(check('abc'), isNull);
    other = 'xyz';
    expect(check('abc'), 'Passwords do not match');
  });
}
