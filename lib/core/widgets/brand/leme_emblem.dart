import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'leme_lettering.dart';
import 'leme_wheel.dart';

/// Emblema Leme: o timão atrás do nome manuscrito, como no ícone.
class LemeEmblem extends StatelessWidget {
  final double width;

  /// Rotação do timão, em voltas.
  final double turns;

  /// Cor do fundo atrás do emblema, usada na folga em volta do nome.
  final Color backgroundColor;

  const LemeEmblem({
    super.key,
    this.width = 220,
    this.turns = 0,
    this.backgroundColor = AppColors.background,
  });

  static final _bounds = LemeWheel.bounds.expandToInclude(LemeLettering.bounds);

  @override
  Widget build(BuildContext context) {
    final scale = width / _bounds.width;
    final wheel = _place(LemeWheel.bounds, scale);
    final lettering = _place(LemeLettering.bounds, scale);

    return Semantics(
      label: 'Leme',
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          height: _bounds.height * scale,
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: wheel,
                child: RepaintBoundary(
                  child: LemeWheel(size: wheel.width, turns: turns),
                ),
              ),
              Positioned.fromRect(
                rect: lettering,
                child: LemeLettering(
                  width: lettering.width,
                  haloColor: backgroundColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Converte uma área da grade 1024 para a posição no emblema.
  static Rect _place(Rect area, double scale) => Rect.fromLTWH(
    (area.left - _bounds.left) * scale,
    (area.top - _bounds.top) * scale,
    area.width * scale,
    area.height * scale,
  );
}
