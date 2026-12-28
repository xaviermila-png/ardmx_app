import 'package:flutter/material.dart';

import '../comu/colors.dart';
import '../dades/cataleg.dart';

IconData iconaAparell(ModelAparell? m) => m == null
    ? Icons.device_unknown_outlined
    : m.perSortides
    ? Icons.developer_board_outlined
    : Icons.highlight_outlined;

/// Tres cercles, com a senyal de «llum de color». No és el color que fa.
class IconaRgb extends StatelessWidget {
  const IconaRgb({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(size: Size.square(26), painter: _Rgb());
}

class _Rgb extends CustomPainter {
  const _Rgb();

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, y, color) in const [
      (13.0, 8.5, Color(0xFFEA4335)),
      (8.0, 17.0, Color(0xFF34A853)),
      (18.0, 17.0, Color(0xFF4285F4)),
    ]) {
      canvas.drawCircle(Offset(x, y), 6, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_Rgb vell) => false;
}

const iconaLlum = Icon(
  Icons.lightbulb_outline,
  size: 26,
  color: ColorsV3.morat,
);
