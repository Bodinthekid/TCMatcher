// Validações dos formulários de login e registo (email, password, código postal).
class AuthValidators {
  static String? requiredField(String? v, String message) =>
      v == null || v.trim().isEmpty ? message : null;

  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Please enter your email.';
    if (!value.contains('@') || !value.contains('.')) return 'Please enter a valid email.';
    return null;
  }

  static String? confirmPassword(String? v, String original) {
    final pwd = v?.trim() ?? '';
    if (pwd.isEmpty) return 'Please confirm your password.';
    if (pwd != original.trim()) return 'Passwords do not match.';
    return null;
  }

  static String? postalCode(String? v) {
    final code = v?.trim() ?? '';
    if (code.isEmpty) return 'Please enter the postal code.';
    if (!RegExp(r'^\d{4}-\d{3}$').hasMatch(code)) {
      return 'Please enter a valid postal code (e.g., 1000-001).';
    }
    return null;
  }
}
