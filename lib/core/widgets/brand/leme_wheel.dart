import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Timão Leme sem ladrilho: seis raios e o pegador de latão apontando o rumo.
class LemeWheel extends StatelessWidget {
  final double size;
  final Color color;

  /// Rotação do timão, em voltas.
  final double turns;

  const LemeWheel({
    super.key,
    this.size = 36,
    this.color = AppColors.marfim,
    this.turns = 0,
  });

  /// Área da grade 1024 do ícone que o timão ocupa em qualquer ângulo.
  static const bounds = Rect.fromLTRB(192, 192, 832, 832);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _LemeWheelPainter(color: color, turns: turns),
    );
  }
}

class _LemeWheelPainter extends CustomPainter {
  final Color color;
  final double turns;

  const _LemeWheelPainter({required this.color, required this.turns});

  @override
  void paint(Canvas canvas, Size size) {
    const bounds = LemeWheel.bounds;
    canvas.scale(size.width / bounds.width);
    canvas.translate(-bounds.left, -bounds.top);
    paintLemeWheel(canvas, color: color, turns: turns);
  }

  @override
  bool shouldRepaint(covariant _LemeWheelPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.turns != turns;
}

/// Pinta o timão na grade 1024×1024 do ícone, centrado em (512, 512).
///
/// Todos os desenhos da marca usam essa grade, então o timão se combina sem
/// conversão com o ladrilho do símbolo ou com o nome manuscrito.
void paintLemeWheel(Canvas canvas, {required Color color, double turns = 0}) {
  const center = Offset(512, 512);

  final ink = Paint()..color = color;
  final ring = Paint()
    ..color = color
    ..style = PaintingStyle.stroke;

  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(turns * 2 * math.pi);
  canvas.translate(-center.dx, -center.dy);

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
  canvas.restore();
}
