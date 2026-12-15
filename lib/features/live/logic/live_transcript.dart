/// The spoken conversation as text, built from Gemini Live transcription
/// fragments. Only "Pengguna:" lines are facts for extraction; "AI:" lines
/// are context.
class LiveTranscript {
  /// Server cap for a transcript (MAX_TRANSCRIPT_CHARS).
  static const maxChars = 8000;

  static const _userLabel = 'Pengguna';
  static const _aiLabel = 'AI';

  final _lines = <({bool fromUser, StringBuffer text})>[];

  void user(String text) => _add(true, text);
  void ai(String text) => _add(false, text);

  bool get hasUserSpeech =>
      _lines.any((l) => l.fromUser && _clean(l.text.toString()).isNotEmpty);

  /// One line per speaker turn, oldest first, keeping only the most recent
  /// [maxChars] characters and cutting at a line boundary.
  String render() {
    final lines = [
      for (final l in _lines)
        if (_clean(l.text.toString()) case final text when text.isNotEmpty)
          '${l.fromUser ? _userLabel : _aiLabel}: $text',
    ];
    var length =
        lines.fold<int>(0, (sum, l) => sum + l.length) +
        (lines.isEmpty ? 0 : lines.length - 1);
    var start = 0;
    while (length > maxChars && start < lines.length - 1) {
      length -= lines[start].length + 1;
      start++;
    }
    final kept = lines.sublist(start);
    if (length > maxChars) {
      // A single line longer than the cap: keep its label and its end.
      final line = kept.single;
      final label = line.substring(0, line.indexOf(': ') + 2);
      return label + line.substring(line.length - (maxChars - label.length));
    }
    return kept.join('\n');
  }

  void _add(bool fromUser, String text) {
    if (text.isEmpty) return;
    if (_lines.isNotEmpty && _lines.last.fromUser == fromUser) {
      _lines.last.text.write(text);
    } else {
      _lines.add((fromUser: fromUser, text: StringBuffer(text)));
    }
  }

  static String _clean(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trim();
}
