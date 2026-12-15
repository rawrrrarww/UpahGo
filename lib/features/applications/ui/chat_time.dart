import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// Time inside a bubble: "14.05".
String chatClock(DateTime at) => DateFormat('HH.mm', 'id').format(at);

/// Divider between days in a chat room: "Hari ini", "Kemarin", a weekday
/// within the last week ("Jumat"), else "1/12/2026".
String chatDayLabel(AppLocalizations l10n, DateTime at, DateTime now) {
  final days = _day(now).difference(_day(at)).inDays;
  if (days <= 0) return l10n.chatToday;
  if (days == 1) return l10n.chatYesterday;
  if (days < 7) return DateFormat('EEEE', 'id').format(at);
  return DateFormat('d/M/y', 'id').format(at);
}

/// Last contact in the chat list: "Hari ini", "Kemarin", "12/11", or
/// "12/11/2025" for an earlier year.
String chatListTime(AppLocalizations l10n, DateTime at, DateTime now) {
  final days = _day(now).difference(_day(at)).inDays;
  if (days <= 0) return l10n.chatToday;
  if (days == 1) return l10n.chatYesterday;
  if (at.year == now.year) return DateFormat('d/M', 'id').format(at);
  return DateFormat('d/M/y', 'id').format(at);
}

/// Whether two messages fall on different calendar days.
bool differentDay(DateTime a, DateTime b) => _day(a) != _day(b);
