import 'package:flutter/material.dart';
import 'ui.dart';

class EnergyRifle extends StatelessWidget {
  const EnergyRifle({super.key});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: RiflePainter(), size: Size.infinite);
}

class RiflePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final k = (size.width / 360).clamp(0.0, size.height / 180).toDouble();
    canvas.translate((size.width - 360 * k) / 2, size.height - 180 * k);
    canvas.scale(k);
    Path poly(List<double> v) => Path()
      ..addPolygon([
        for (var i = 0; i < v.length; i += 2) Offset(v[i], v[i + 1])
      ], true);
    final metal = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7C8AA5), Color(0xFF1B2133)],
      ).createShader(const Rect.fromLTWH(0, 40, 360, 140));
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = cyan;
    final glow = Paint()
      ..color = cyan
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 8);
    final parts = [
      poly([8, 92, 90, 76, 100, 122, 62, 120, 20, 150]),
      poly([82, 70, 240, 66, 266, 82, 252, 118, 92, 124]),
      poly([250, 76, 340, 78, 340, 100, 250, 104]),
      poly([112, 120, 146, 120, 128, 176, 96, 176]),
      poly([172, 120, 214, 118, 224, 160, 186, 166]),
      poly([128, 50, 204, 48, 214, 60, 198, 68, 134, 70, 120, 62]),
    ];
    for (final p in parts) {
      canvas.drawPath(p, metal);
      canvas.drawPath(p, edge);
    }
    for (var x = 266.0; x < 330; x += 18) {
      canvas.drawRect(Rect.fromLTWH(x, 70, 8, 40), glow);
    }
    for (var x = 112.0; x < 220; x += 22) {
      canvas.drawPath(poly([x, 88, x + 14, 88, x + 8, 104, x - 6, 104]), glow);
    }
    canvas.drawCircle(const Offset(236, 93), 11, glow);
    canvas.drawCircle(const Offset(344, 89), 8, glow);
    canvas.drawCircle(const Offset(204, 58), 5, Paint()..color = purple);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
