import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// A faint, repeating pattern of abstract doodles (rings, waves, dots,
/// plus signs, small triangles) so a chat room is not a flat white sheet.
/// Purely decorative: no meaning, hidden from TalkBack.
class DoodleBackground extends StatelessWidget {
  const DoodleBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: const _DoodlePainter(), child: child);
}

class _DoodlePainter extends CustomPainter {
  const _DoodlePainter();

  /// Side of the square tile that repeats across the screen, before [scale].
  static const double tile = 180;

  /// Draws each tile at this size: smaller doodles, packed closer.
  static const double scale = 0.6;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.surface);
    final line = Paint()
      ..color = AppColors.brandOrange.withValues(alpha: 0.13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = AppColors.brandOrange.withValues(alpha: 0.11);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(scale);
    for (var y = 0.0; y < size.height / scale; y += tile) {
      for (var x = 0.0; x < size.width / scale; x += tile) {
        _tile(canvas, Offset(x, y), line, fill);
      }
    }
    canvas.restore();
  }

  void _tile(Canvas canvas, Offset o, Paint line, Paint fill) {
    // Ring.
    canvas.drawCircle(o + const Offset(28, 30), 12, line);
    // Wave.
    final wave = Path()..moveTo(o.dx + 70, o.dy + 24);
    for (var i = 0; i < 3; i++) {
      final sx = o.dx + 70 + i * 22;
      wave.quadraticBezierTo(sx + 5.5, o.dy + 14, sx + 11, o.dy + 24);
      wave.quadraticBezierTo(sx + 16.5, o.dy + 34, sx + 22, o.dy + 24);
    }
    canvas.drawPath(wave, line);
    // Plus.
    final plus = o + const Offset(150, 62);
    canvas.drawLine(plus - const Offset(8, 0), plus + const Offset(8, 0), line);
    canvas.drawLine(plus - const Offset(0, 8), plus + const Offset(0, 8), line);
    // Dots.
    canvas.drawCircle(o + const Offset(40, 92), 4, fill);
    canvas.drawCircle(o + const Offset(56, 104), 3, fill);
    canvas.drawCircle(o + const Offset(116, 150), 5, fill);
    // Triangle.
    final tri = Path()
      ..moveTo(o.dx + 96, o.dy + 80)
      ..lineTo(o.dx + 112, o.dy + 108)
      ..lineTo(o.dx + 80, o.dy + 108)
      ..close();
    canvas.drawPath(tri, line);
    // Arc.
    canvas.drawArc(
      Rect.fromCircle(center: o + const Offset(30, 150), radius: 14),
      math.pi,
      math.pi,
      false,
      line,
    );
    // Small squiggle.
    final sq = Path()
      ..moveTo(o.dx + 150, o.dy + 120)
      ..cubicTo(
        o.dx + 160,
        o.dy + 130,
        o.dx + 140,
        o.dy + 140,
        o.dx + 154,
        o.dy + 152,
      );
    canvas.drawPath(sq, line);
  }

  @override
  bool shouldRepaint(_DoodlePainter oldDelegate) => false;
}
