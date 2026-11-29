String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Enter a valid email address';
  }
  return null;
}

String? validateNewPassword(String? value) {
  final password = value ?? '';
  if (password.length < 12) return 'Use at least 12 characters';
  if (password.trim().isEmpty) return 'Password cannot contain only spaces';
  return null;
}

String? validatePersonName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'This field is required';
  if (name.length > 50) return 'Use 50 characters or fewer';
  if (RegExp(r'[\u0000-\u001F<>]').hasMatch(name)) return 'Enter a valid name';
  return null;
}
