/// Indonesian mobile number helpers for phone OTP login (PRD 7.1).
///
/// Accepts what people actually type ("0812-3456-7890", "812 3456 7890",
/// "+62 812...", "62812...") and returns E.164 ("+6281234567890"), or null
/// when it is not a plausible Indonesian mobile number.
String? normalizeIndonesianMobile(String input) {
  var digits = input.replaceAll(RegExp(r'[\s\-().]'), '');
  if (digits.startsWith('+')) digits = digits.substring(1);
  if (!RegExp(r'^\d+$').hasMatch(digits)) return null;

  if (digits.startsWith('62')) {
    digits = digits.substring(2);
  } else if (digits.startsWith('0')) {
    digits = digits.substring(1);
  }

  // Mobile numbers start with 8 and have 9 to 12 digits after +62.
  if (!digits.startsWith('8') || digits.length < 9 || digits.length > 12) {
    return null;
  }
  return '+62$digits';
}

/// "+6281234567890" -> "+62 812-3456-7890" for display on the OTP screen.
String formatIndonesianMobile(String e164) {
  final local = e164.startsWith('+62') ? e164.substring(3) : e164;
  if (local.length < 7) return e164;
  final head = local.substring(0, 3);
  final mid = local.substring(3, 7);
  final tail = local.substring(7);
  return '+62 $head-$mid${tail.isEmpty ? '' : '-$tail'}';
}
