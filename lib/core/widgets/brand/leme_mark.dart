import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'leme_wheel.dart';

/// Símbolo Leme: o timão de seis raios com o pegador de latão apontando o rumo.
class LemeMark extends StatelessWidget {
  final double size;
  final Color tileColor;
  final Color inkColor;

  const LemeMark({
    super.key,
    this.size = 36,
    this.tileColor = AppColors.marfim,
    this.inkColor = AppColors.background,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _LemeMarkPainter(tileColor: tileColor, inkColor: inkColor),
    );
  }
}

class _LemeMarkPainter extends CustomPainter {
  final Color tileColor;
  final Color inkColor;

  const _LemeMarkPainter({required this.tileColor, required this.inkColor});

  @override
  void paint(Canvas canvas, Size size) {
    // Desenhado na grade 1024×1024 do ícone original.
    canvas.scale(size.width / 1024, size.height / 1024);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 1024, 1024),
        const Radius.circular(256),
      ),
      Paint()..color = tileColor,
    );

    paintLemeWheel(canvas, color: inkColor);
  }

  @override
  bool shouldRepaint(covariant _LemeMarkPainter oldDelegate) =>
      oldDelegate.tileColor != tileColor || oldDelegate.inkColor != inkColor;
}
