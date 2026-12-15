import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Ícone do Timão Agente: o timão (a roda do leme, a mesma do ícone do app)
/// com estrelinhas de "IA" no canto. Desenhado em código para seguir a [color]
/// do tema e ficar nítido em qualquer tamanho. É decorativo: quem o usa dá o
/// rótulo de acessibilidade.
class TimaoIcon extends StatelessWidget {
  final double size;
  final Color color;

  const TimaoIcon({super.key, required this.color, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _TimaoPainter(color),
      ),
    );
  }
}

class _TimaoPainter extends CustomPainter {
  final Color color;

  const _TimaoPainter(this.color);

  // Desenho numa grade de 24 x 24.
  static const _grid = 24.0;
  static const _hub = Offset(11.5, 13.6);
  static const _ringRadius = 5.4;
  static const _spokeStart = 1.6;
  static const _spokeEnd = 8.2;
  static const _spokes = 6;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _grid);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Aro.
    stroke.strokeWidth = 1.9;
    canvas.drawCircle(_hub, _ringRadius, stroke);

    // Raios, com a empunhadura (bolinha) na ponta.
    stroke.strokeWidth = 1.6;
    for (var i = 0; i < _spokes; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / _spokes;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        _hub + direction * _spokeStart,
        _hub + direction * _spokeEnd,
        stroke,
      );
      canvas.drawCircle(_hub + direction * (_spokeEnd + 0.5), 1.35, fill);
    }

    // Cubo.
    canvas.drawCircle(_hub, 1.5, fill);

    // Estrelinhas.
    canvas.drawPath(_sparkle(const Offset(19.7, 4.1), 3.5), fill);
    canvas.drawPath(_sparkle(const Offset(4.1, 3.7), 2.1), fill);
  }

  /// Estrela de quatro pontas, de lados côncavos.
  static Path _sparkle(Offset center, double radius) {
    final waist = Offset(radius * 0.18, radius * 0.18);
    return Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + waist.dx,
        center.dy - waist.dy,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + waist.dx,
        center.dy + waist.dy,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - waist.dx,
        center.dy + waist.dy,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - waist.dx,
        center.dy - waist.dy,
        center.dx,
        center.dy - radius,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant _TimaoPainter oldDelegate) =>
      oldDelegate.color != color;
}
