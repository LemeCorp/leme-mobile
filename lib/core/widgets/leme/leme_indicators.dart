import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../brand/leme_wheel.dart';

/// Barra de progresso arredondada (trilha grafite, preenchimento latão).
class LemeProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color color;
  final Color trackColor;

  const LemeProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color = AppColors.lataoClaro,
    this.trackColor = AppColors.linha,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: clamped,
        minHeight: height,
        color: color,
        backgroundColor: LiquidGlass.adapt(trackColor),
        borderRadius: BorderRadius.circular(height),
      ),
    );
  }
}

class LemeBarSegment {
  final double value;
  final Color color;

  const LemeBarSegment(this.value, this.color);
}

/// Barra dividida em segmentos proporcionais (alocação, fixas × variáveis).
class LemeSegmentBar extends StatelessWidget {
  final List<LemeBarSegment> segments;
  final double height;

  const LemeSegmentBar({super.key, required this.segments, this.height = 10});

  @override
  Widget build(BuildContext context) {
    final visible = segments.where((s) => s.value > 0).toList();
    if (visible.isEmpty) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: LiquidGlass.adapt(AppColors.linha),
          borderRadius: BorderRadius.circular(height),
        ),
      );
    }
    final total = visible.fold<double>(0, (sum, s) => sum + s.value);

    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) const SizedBox(width: 3),
              Expanded(
                flex: ((visible[i].value / total) * 1000).round().clamp(1, 1000),
                child: ColoredBox(color: visible[i].color),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Item de legenda: quadradinho colorido + rótulo.
class LemeLegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const LemeLegendItem({super.key, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: AppColors.textoSuave, fontSize: 12),
        ),
      ],
    );
  }
}

enum LemeTone { success, error, warning, brand, neutral }

extension LemeToneColor on LemeTone {
  Color get color {
    switch (this) {
      case LemeTone.success:
        return AppColors.success;
      case LemeTone.error:
        return AppColors.error;
      case LemeTone.warning:
        return AppColors.warning;
      case LemeTone.brand:
        return AppColors.lataoClaro;
      case LemeTone.neutral:
        return AppColors.textoSuave;
    }
  }
}

/// Selo arredondado ("Saudável", "+ R$ 4.888,09 · 6,91%").
class LemePill extends StatelessWidget {
  final String label;
  final LemeTone tone;
  final bool showDot;
  final IconData? icon;
  final double height;

  const LemePill({
    super.key,
    required this.label,
    this.tone = LemeTone.brand,
    this.showDot = false,
    this.icon,
    this.height = 24,
  });

  @override
  Widget build(BuildContext context) {
    final color = tone.color;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(height),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: height > 24 ? 13 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Par rótulo/valor das colunas de resumo ("Renda", "Comprometido"…).
class LemeStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final double valueSize;
  final CrossAxisAlignment alignment;

  const LemeStat({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.valueSize = 15,
    this.alignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: alignment,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: AppTextStyles.statLabel),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: alignment == CrossAxisAlignment.end
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppTextStyles.statValue.copyWith(
                fontSize: valueSize,
                color: valueColor ?? AppColors.marfim,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Indicador de carregamento do Leme: o timão girando, como na abertura.
/// Substitui o `CircularProgressIndicator` em todo o app.
class LemeLoader extends StatelessWidget {
  final double size;
  final Color color;

  const LemeLoader({super.key, this.size = 36, this.color = AppColors.marfim});

  @override
  Widget build(BuildContext context) {
    // Com "reduzir movimento" ligado, o timão fica parado.
    final Widget wheel = MediaQuery.disableAnimationsOf(context)
        ? LemeWheel(size: size, color: color)
        : RepeatingAnimationBuilder<double>(
            animatable: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1200),
            builder: (_, turns, _) =>
                LemeWheel(size: size, color: color, turns: turns),
          );

    return Semantics(label: 'Carregando', child: wheel);
  }
}
