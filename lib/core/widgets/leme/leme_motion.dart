import 'package:flutter/material.dart';

/// Entrada suave: o [child] surge com fade e um leve crescimento.
class LemeEntrance extends StatelessWidget {
  final Widget child;
  final Duration duration;

  /// Escala de partida; a entrada termina na escala 1.
  final double beginScale;

  const LemeEntrance({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 600),
    this.beginScale = 0.94,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(
          scale: beginScale + (1 - beginScale) * t,
          child: child,
        ),
      ),
      child: child,
    );
  }
}
