import 'package:intl/intl.dart';

/// "Rp 150.000". Money is whole Rupiah.
/// Separator between facts on one line ("Bandung • 2,3 km"): a bold dot
/// with some room on each side, so a line does not look crowded.
const dotSep = '\u2002\u2022\u2002';

String formatRupiah(int amount) =>
    'Rp ${NumberFormat.decimalPattern('id').format(amount)}';

/// "Sen, 15 Mei 2026".
String formatDate(DateTime date) =>
    DateFormat('EEE, d MMM y', 'id').format(date);

/// "08.30".
String formatTime(DateTime time) => DateFormat('HH.mm', 'id').format(time);

/// 630 -> "10.30".
String formatMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}.'
    '${(minutes % 60).toString().padLeft(2, '0')}';
