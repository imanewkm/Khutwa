/// Cleans a phone number, or returns null when it can't be a real one.
///
/// Accepts spaces, dots, dashes, brackets, Arabic digits and a leading `00` or
/// `+`. Moroccan numbers are checked exactly; others only by length (8 to 15
/// digits), because national formats differ.
String? normalizePhone(String raw) {
  final latin = raw.trim().replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) {
    final c = m[0]!.codeUnitAt(0);
    return '${c >= 0x06F0 ? c - 0x06F0 : c - 0x0660}';
  });
  var s = latin
      .replaceAll(RegExp(r'[\s.\-()/\u200e\u200f\u202a-\u202e]'), '');
  if (s.startsWith('00')) s = '+${s.substring(2)}';
  if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(s)) return null;
  if (s.startsWith('+212')) {
    return RegExp(r'^\+212[5-8][0-9]{8}$').hasMatch(s) ? s : null;
  }
  // National numbers with a trunk zero (Morocco, France, UK…) have 10 or 11
  // digits, so a missing or extra digit is caught.
  if (s.startsWith('0') && (s.length < 10 || s.length > 11)) return null;
  if (s.startsWith('+0')) return null;
  return s;
}
