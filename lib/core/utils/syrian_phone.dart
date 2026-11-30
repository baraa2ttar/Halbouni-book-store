/// Syrian mobile numbers, matching the server-side rule in C1:
/// `^(\+963|00963|0)?9[0-9]{8}$`.
///
/// Spaces and dashes are ignored before validation. Accepted formats:
/// `+9639XXXXXXXX`, `009639XXXXXXXX`, `09XXXXXXXX`, `9XXXXXXXX`.
/// Returns the normalized `09XXXXXXXX` form, or null when invalid.
String? normalizeSyrianPhone(String input) {
  final compact = input.replaceAll(RegExp(r'[\s-]'), '');
  if (compact.isEmpty) return null;

  final mobile = RegExp(r'^(\+963|00963|0)?9[0-9]{8}$');
  if (!mobile.hasMatch(compact)) return null;

  // The last 9 characters are always the local mobile number (9 + 8 digits).
  return '0${compact.substring(compact.length - 9)}';
}
