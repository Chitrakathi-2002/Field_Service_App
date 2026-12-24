/// Client-side form checks for fast feedback. The server enforces the same rules and is the
/// authority; keep these in sync with `app/core/security.py` in Field_Service_API.
abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _mobile = RegExp(r'^\+?[0-9]{10,14}$');
  static final _letter = RegExp(r'[A-Za-z]');
  static final _digit = RegExp(r'\d');

  static String? required(String? v, [String label = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  static String? name(String? v) =>
      (v == null || v.trim().length < 2) ? 'Enter your full name' : null;

  static String? email(String? v) =>
      (v == null || !_email.hasMatch(v.trim())) ? 'Enter a valid email address' : null;

  static String? mobile(String? v) =>
      (v == null || !_mobile.hasMatch(v.trim())) ? 'Enter a 10–14 digit mobile number' : null;

  static String? newPassword(String? v) {
    if (v == null || v.length < 8) return 'Use at least 8 characters';
    if (!_letter.hasMatch(v) || !_digit.hasMatch(v)) {
      return 'Include at least one letter and one number';
    }
    return null;
  }

  static String? Function(String?) matches(String Function() other) =>
      (v) => v != other() ? 'Passwords do not match' : null;

  /// At least [length] characters, not counting spaces around the text.
  static String? Function(String?) minLength(int length, String message) =>
      (v) => (v?.trim().length ?? 0) < length ? message : null;

  static String? Function(String?) positiveNumber(String message) =>
      (v) => (double.tryParse(v ?? '') ?? 0) <= 0 ? message : null;

  /// For dropdowns and pickers: something must be picked.
  static String? Function(T?) chosen<T>(String message) =>
      (v) => v == null ? message : null;
}
