/// Words that usually mean "pay or talk outside UpahGo" (PRD Bab 13).
/// Only shows a warning; the message itself is never blocked.
final _offPlatform = RegExp(
  r'\b(transfer|tf|rekening|rek|norek|dp|uang muka|bayar dulu|bayar di luar|'
  r'gopay|ovo|shopeepay|dana|whatsapp|wa|nomor hp|no hp)\b'
  r'|(\+62|\b0)8\d{7,}',
  caseSensitive: false,
);

bool looksOffPlatform(String text) => _offPlatform.hasMatch(text);
