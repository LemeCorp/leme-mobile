import 'package:flutter/material.dart';

import '../../../../core/widgets/brand/brand.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Emblema da abertura: surge na tela e o timão gira enquanto o app carrega.
class SplashEmblem extends StatelessWidget {
  const SplashEmblem({super.key});

  @override
  Widget build(BuildContext context) {
    return LemeEntrance(
      child: RepeatingAnimationBuilder<double>(
        animatable: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 2400),
        builder: (_, turns, _) => LemeEmblem(width: 220, turns: turns),
      ),
    );
  }
}
