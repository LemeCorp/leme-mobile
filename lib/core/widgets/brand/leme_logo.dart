import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'leme_mark.dart';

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
