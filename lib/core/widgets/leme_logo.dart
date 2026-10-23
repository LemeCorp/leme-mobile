import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Assinatura Leme (símbolo + nome) para fundo escuro.
class LemeLogo extends StatelessWidget {
  final double markSize;
  final double fontSize;
  final double spacing;

  const LemeLogo({
    super.key,
    this.markSize = 36,
    this.fontSize = 22,
    this.spacing = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Leme',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LemeMark(size: markSize),
            SizedBox(width: spacing),
            Text(
              'Leme',
              style: TextStyle(
                color: AppColors.marfim,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.04 * fontSize,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
    const center = Offset(512, 512);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 1024, 1024),
        const Radius.circular(256),
      ),
      Paint()..color = tileColor,
    );

    final ink = Paint()..color = inkColor;
    final ring = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, 170, ring..strokeWidth = 56);

    for (var i = 0; i < 6; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * math.pi / 3);
      canvas.translate(-center.dx, -center.dy);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(495, 241, 34, 219),
          const Radius.circular(17),
        ),
        ink,
      );
      canvas.drawRRect(
        i == 0
            ? RRect.fromRectAndRadius(
                const Rect.fromLTWH(483, 192, 58, 104),
                const Radius.circular(29),
              )
            : RRect.fromRectAndRadius(
                const Rect.fromLTWH(483, 212, 58, 78),
                const Radius.circular(29),
              ),
        i == 0 ? (Paint()..color = AppColors.latao) : ink,
      );
      canvas.restore();
    }

    canvas.drawCircle(center, 49.5, ring..strokeWidth = 41);
  }

  @override
  bool shouldRepaint(covariant _LemeMarkPainter oldDelegate) =>
      oldDelegate.tileColor != tileColor || oldDelegate.inkColor != inkColor;
}
