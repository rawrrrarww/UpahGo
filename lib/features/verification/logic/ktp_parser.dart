/// Fields read from a KTP photo. Any field may be missing; the user always
/// confirms and can edit them before submitting (AI/OCR output is
/// an editable preview).
class KtpFields {
  const KtpFields({this.nik, this.fullName, this.birthDate});

  final String? nik;
  final String? fullName;
  final DateTime? birthDate;

  bool get isComplete => nik != null && fullName != null && birthDate != null;
}

/// OCR confuses these letters/symbols with digits; only applied inside the
/// NIK. Case matters: ML Kit reads a real 6 as lowercase "b" and a real 0 as
/// "D"/"O" in uppercase, so both cases are mapped separately.
const _digitLookalikes = {
  'O': '0',
  'D': '0',
  'Q': '0',
  'I': '1',
  'L': '1',
  'T': '1',
  'Z': '2',
  'S': '5',
  'G': '6',
  'B': '8',
  '}': '3',
  '{': '7',
  'o': '0',
  'd': '0',
  'q': '0',
  'i': '1',
  'l': '1',
  't': '1',
  'z': '2',
  's': '5',
  'b': '6',
};

final _nikLabel = RegExp(r'\bNIK\b');
final _nameLabel = RegExp(r'^\s*NAMA\b\s*[:;]?\s*(.*)$');
final _dateInText = RegExp(r'(\d{2})\s*[-/.]\s*(\d{2})\s*[-/.]\s*(\d{4})');
// Labels that can follow the name line on a KTP; never part of a name.
final _otherLabel = RegExp(
  r'^(TEMPAT|TGL|JENIS|ALAMAT|AGAMA|STATUS|PEKERJAAN|KEWARGANEGARAAN|'
  r'BERLAKU|GOL|RT|KEL|KECAMATAN|PROVINSI|KABUPATEN|KOTA|NIK)\b',
);
// ML Kit often splits a KTP into values and labels on separate, out-of-order
// lines ("FALAH ADHI CHANDRA" then "TempatTgiLahir" far below). These label
// words never appear in a person's name on a KTP, so any line containing one
// is not the name; the name line is the plain leftover near the NIK block.
const _labelWords = {
  'PROVINSI',
  'KABUPATEN',
  'KOTA',
  'NIK',
  'NAMA',
  'GOL',
  'DARAH',
  'TEMPAT',
  'TGL',
  'LAHIR',
  'JENIS',
  'KELAMIN',
  'LAKI',
  'LAKILAKI',
  'PEREMPUAN',
  'ALAMAT',
  'RT',
  'RW',
  'KEL',
  'DESA',
  'KECAMATAN',
  'AGAMA',
  'ISLAM',
  'KRISTEN',
  'KATOLIK',
  'HINDU',
  'BUDDHA',
  'KONGHUCU',
  'STATUS',
  'PERKAWINAN',
  'BELUM',
  'KAWIN',
  'CERAI',
  'PEKERJAAN',
  'KEWARGANEGARAAN',
  'WNI',
  'WNA',
  'BERLAKU',
  'HINGGA',
  'SEUMUR',
  'HIDUP',
  'PASIR',
  'PURWOKERTO',
  'PERUM',
  'KOMPLEK',
  'JL',
  'JALAN',
  'GANG',
  'BLOK',
};
// Label words that never start a person's name. OCR glues labels into one
// token ("TempatLglLahir"), so a letters-only prefix check catches them where
// a \b-anchored regex cannot.
const _labelPrefixes = [
  'PROVINSI',
  'KABUPATEN',
  'KECAMATAN',
  'KEWARGANEGARAAN',
  'PEKERJAAN',
  'BERLAKU',
  'TEMPAT',
  'ALAMAT',
  'AGAMA',
  'STATUS',
  'JENIS',
  'NIK',
  'NAMA',
  'GOL',
];

/// True for lines that are a field label, including OCR-merged labels.
bool _isLabelLine(String line) {
  if (_otherLabel.hasMatch(line)) return true;
  final letters = line.replaceAll(RegExp(r'[^A-Z]'), '');
  if (letters.isEmpty) return false;
  return _labelPrefixes.any(letters.startsWith);
}

// A value line right after a NIK or NAMA label line is usually the field
// itself when the label came out empty.
final _dateLike = RegExp(r'^[:\s]*\d');
// "BANYUMAS, 27-06-2004", and the OCR-glued variants "BANYUMAS, 2706 2004"
// and "27 06-2004" that real ML Kit dumps showed.
final _birthPlaceDate = RegExp(
  r'^([A-Z][A-Z .,\-]+?)\s*,?\s*'
  r'(?:(\d{2})\s*[-/. ]\s*(\d{2})\s*[-/. ]\s*(\d{3,4})'
  r'|(\d{2})(\d{2})\s+(\d{3,4}))\s*$',
);
// "Berlaku Hingga" (KTP expiry) also contains a dd-mm-yyyy date; never the
// birth date.
final _expiryLabel = RegExp(r'BERLAKU|HINGGA|SEUMUR');

/// Parses the raw text that ML Kit returns for a KTP photo.
KtpFields parseKtpText(String rawText) {
  final rawLines = rawText
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  final lines = rawLines.map((l) => l.toUpperCase()).toList();

  final birthDate = _findBirthDate(lines);
  final nik = _findNik(lines, rawLines, birthDate);
  var nikIndex = -1;
  if (nik != null) {
    for (var i = 0; i < rawLines.length; i++) {
      if (_nikFrom(rawLines[i], birthDate) == nik) {
        nikIndex = i;
        break;
      }
    }
  }
  return KtpFields(
    nik: nik,
    fullName: _findName(lines, nikIndex),
    birthDate: birthDate,
  );
}

String? _findNik(
  List<String> lines,
  List<String> rawLines,
  DateTime? birthDate,
) {
  // Prefer the line labelled NIK, then the line after it, then any line.
  final labelled = lines.indexWhere(_nikLabel.hasMatch);
  final indices = <int>[
    if (labelled >= 0) labelled,
    if (labelled >= 0 && labelled + 1 < lines.length) labelled + 1,
    for (var i = 0; i < lines.length; i++) i,
  ];
  for (final i in indices) {
    final nik = _nikFrom(rawLines[i], birthDate);
    if (nik != null) return nik;
  }
  return null;
}

String? _nikFrom(String line, [DateTime? birthDate]) {
  final compact = line.replaceAll(RegExp(r'[\s:;]'), '');
  final match = RegExp(r'[0-9ODQILTZSGBodqiltzsgb{}]{16,}').firstMatch(compact);
  if (match == null) return null;
  final token = match.group(0)!;
  // OCR can prepend/append a stray char ("i33290b2706D40001"); try every
  // 16-char window and keep the one whose birth-date segment is plausible.
  final windows = token.length == 16
      ? [token]
      : [
          for (var s = 0; s + 16 <= token.length; s++)
            token.substring(s, s + 16),
        ];
  String? best;
  var bestScore = -1;
  for (final w in windows) {
    final mapped = [for (final c in w.split('')) _digitLookalikes[c] ?? c]
        .join();
    if (!RegExp(r'^[0-9]{16}$').hasMatch(mapped)) continue;
    final score = _dateScore(mapped, birthDate);
    if (score > bestScore) {
      bestScore = score;
      best = mapped;
    }
  }
  if (best == null) return null;
  // A NIK carries the birth date in digits 7-12. OCR misreads those digits
  // ("270L04" for 27-06-04); the printed Tempat/Tgl Lahir field is the
  // authority, so patch the segment from it, picking male (dd) or female
  // (dd+40) by whichever matches the OCR digits better.
  if (birthDate != null) {
    final male =
        '${_two(birthDate.day)}${_two(birthDate.month)}'
        '${_two(birthDate.year % 100)}';
    final female =
        '${_two(birthDate.day + 40)}${_two(birthDate.month)}'
        '${_two(birthDate.year % 100)}';
    final current = best.substring(6, 12);
    final patch = _matches(current, female) > _matches(current, male)
        ? female
        : male;
    return best.substring(0, 6) + patch + best.substring(12);
  }
  return best;
}

/// How well a NIK's digits 7-12 match the printed birth date; -1 when the
/// segment is not a plausible day/month at all.
int _dateScore(String nik, DateTime? birthDate) {
  final day = int.tryParse(nik.substring(6, 8));
  final month = int.tryParse(nik.substring(8, 10));
  if (day == null || month == null) return -1;
  if (month < 1 || month > 12) return -1;
  if (day < 1 || (day > 31 && day < 41) || day > 71) return -1;
  if (birthDate == null) return 1;
  final male = '${_two(birthDate.day)}${_two(birthDate.month)}';
  final female = '${_two(birthDate.day + 40)}${_two(birthDate.month)}';
  final current = nik.substring(6, 10);
  return _matches(current, female) > _matches(current, male)
      ? _matches(current, female) + 1
      : _matches(current, male) + 1;
}

int _matches(String a, String b) {
  var n = 0;
  for (var i = 0; i < a.length && i < b.length; i++) {
    if (a[i] == b[i]) n++;
  }
  return n;
}

String _two(int n) => n.toString().padLeft(2, '0');

String? _findName(List<String> lines, int nikIndex) {
  for (var i = 0; i < lines.length; i++) {
    final match = _nameLabel.firstMatch(lines[i]);
    if (match == null) continue;
    final sameLine = _cleanName(match.group(1) ?? '');
    if (sameLine != null) return sameLine;
    if (i + 1 < lines.length && !_isLabelLine(lines[i + 1])) {
      return _cleanName(lines[i + 1]);
    }
  }
  // ML Kit split the card into out-of-order value/label lines: the label
  // "NAMA" comes out alone (or misread, e.g. "Nana") and the actual name sits
  // on another line. Prefer lines AFTER the NIK (since name usually follows).
  final start = nikIndex >= 0 ? nikIndex + 1 : 0;
  for (var i = start; i < lines.length; i++) {
    final line = lines[i];
    if (_nikFrom(line) != null) continue;
    if (_isLabelLine(line)) continue;
    if (_birthPlaceDate.hasMatch(line)) continue;
    if (line.contains('LAHIR')) continue;
    if (_nameLabel.hasMatch(line) || _nikLabel.hasMatch(line)) continue;
    final cleaned = line.replaceAll(RegExp(r'^[:\s]+'), '');
    if (cleaned.isEmpty || _dateLike.hasMatch(cleaned)) continue;
    final words = cleaned.split(RegExp(r'\s+'));
    if (words.length < 2) continue;
    final isName = words.every((w) => w.length > 1 && !_labelWords.contains(w));
    if (isName) return cleaned;
  }
  // Fallback: scan entire list if not found after NIK.
  for (final line in lines) {
    if (_nikFrom(line) != null) continue;
    if (_isLabelLine(line)) continue;
    if (_birthPlaceDate.hasMatch(line)) continue;
    if (line.contains('LAHIR')) continue;
    if (_nameLabel.hasMatch(line) || _nikLabel.hasMatch(line)) continue;
    final cleaned = line.replaceAll(RegExp(r'^[:\s]+'), '');
    if (cleaned.isEmpty || _dateLike.hasMatch(cleaned)) continue;
    final words = cleaned.split(RegExp(r'\s+'));
    if (words.length < 2) continue;
    final isName = words.every((w) => w.length > 1 && !_labelWords.contains(w));
    if (isName) return cleaned;
  }
  return null;
}

String? _cleanName(String value) {
  final cleaned = value
      .replaceAll(RegExp(r"[^A-Z .,'\-]"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (cleaned.length < 2 || _otherLabel.hasMatch(cleaned)) return null;
  return cleaned;
}

DateTime? _findBirthDate(List<String> lines) {
  // Best signal: a "place, dd-mm-yyyy" line, which is Tempat/Tgl Lahir.
  for (final line in lines) {
    final m = _birthPlaceDate.firstMatch(line);
    if (m == null) continue;
    final d = m.group(2) ?? m.group(5)!;
    final mo = m.group(3) ?? m.group(6)!;
    final y = m.group(4) ?? m.group(7)!;
    final date = _dateFromParts(d, mo, y);
    if (date != null) return date;
  }
  // Then lines that mention LAHIR, then anything except the expiry date.
  final labelled = lines.where((l) => l.contains('LAHIR'));
  final rest = lines.where((l) => !_expiryLabel.hasMatch(l));
  for (final line in [...labelled, ...rest]) {
    final date = _dateFrom(line);
    if (date != null) return date;
  }
  return null;
}

DateTime? _dateFromParts(String d, String m, String y) {
  final day = int.parse(d);
  final month = int.parse(m);
  // OCR can drop a year digit ("204" for 2004). KTP holders are 18+, so a
  // 3-digit year keeps its decade: leading 9 is 19xx, anything else 20xx.
  final year = switch (y.length) {
    3 =>
      y.startsWith('9')
          ? int.parse('19${y.substring(1)}')
          : int.parse('20${y.substring(1)}'),
    _ => int.parse(y),
  };
  final date = DateTime.utc(year, month, day);
  final isReal =
      date.year == year &&
      date.month == month &&
      date.day == day &&
      year > 1900;
  return isReal ? date : null;
}

DateTime? _dateFrom(String line) {
  final match = _dateInText.firstMatch(line);
  if (match == null) return null;
  final day = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final year = int.parse(match.group(3)!);
  final date = DateTime.utc(year, month, day);
  final isReal =
      date.year == year &&
      date.month == month &&
      date.day == day &&
      year > 1900;
  return isReal ? date : null;
}
