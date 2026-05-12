class ValidationService {
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters long';
    }
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'Password must contain at least one uppercase letter';
    }
    if (!value.contains(RegExp(r'[a-z]'))) {
      return 'Password must contain at least one lowercase letter';
    }
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'Password must contain at least one number';
    }
    if (!value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      return 'Password must contain at least one special character';
    }
    return null;
  }

  static bool hasMinLength(String value) => value.length >= 8;
  static bool hasUppercase(String value) => value.contains(RegExp(r'[A-Z]'));
  static bool hasLowercase(String value) => value.contains(RegExp(r'[a-z]'));
  static bool hasNumber(String value) => value.contains(RegExp(r'[0-9]'));
  static bool hasSpecialChar(String value) => value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
}
