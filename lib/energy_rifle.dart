import 'package:flutter/material.dart';
import 'ui.dart';

class EnergyRifle extends StatelessWidget {
  const EnergyRifle({super.key, this.aim = false});
  final bool aim;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: RiflePainter(aim), size: Size.infinite);
}

/// First-person view: the rifle runs from the player (near) into the scene (far).
class RiflePainter extends CustomPainter {
  RiflePainter(this.aim);
  final bool aim;

  @override
  void paint(Canvas canvas, Size size) {
    final wide = size.width / 360, tall = size.height / 360;
    final k = wide < tall ? wide : tall;
    canvas.translate((size.width - 360 * k) / 2, size.height - 360 * k);
    canvas.scale(k);
    final near = aim ? const Offset(180, 390) : const Offset(310, 385);
    final far = aim ? const Offset(180, 110) : const Offset(150, 70);
    final axis = far - near;
    final side = Offset(-axis.dy, axis.dx) / axis.distance;
    // t: 0 = near, 1 = muzzle. w: offset across the barrel.
    Offset at(double t, double w) => near + axis * t + side * w;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = cyan;
    final glow = Paint()
      ..color = cyan
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 8);
    void part(double a, double b, double wa, double wb, Color color) {
      final p = Path()
        ..addPolygon(
            [at(a, -wa), at(b, -wb), at(b, wb), at(a, wa)], true);
      canvas.drawPath(p, Paint()..color = color);
      canvas.drawPath(p, edge);
    }

    const dark = Color(0xFF1B2133), steel = Color(0xFF4B5876);
    part(0, .55, 70, 38, dark); // receiver
    part(.05, .5, 30, 18, steel); // top rail
    part(.55, .85, 28, 18, steel); // handguard
    part(.85, 1, 10, 7, dark); // barrel
    for (var t = .58; t < .82; t += .07) {
      part(t, t + .035, 16, 14, cyan);
    }
    for (final hand in [at(.12, 55), at(.62, -30)]) {
      canvas.drawOval(Rect.fromCenter(center: hand, width: 62, height: 46),
          Paint()..color = const Color(0xFF0C0E16));
      canvas.drawCircle(hand, 6, Paint()..color = purple);
    }
    part(.3, .38, 16, 14, dark); // rear sight
    canvas.drawCircle(at(.34, 0), 9, edge);
    canvas.drawCircle(at(1, 0), 7, glow);
  }

  @override
  bool shouldRepaint(RiflePainter old) => old.aim != aim;
}
