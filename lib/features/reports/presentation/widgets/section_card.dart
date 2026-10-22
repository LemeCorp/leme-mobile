import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Card de seção dos relatórios: título, legenda opcional e conteúdo.
class SectionCard extends StatelessWidget {
  final String title;
  final String? caption;
  final Widget child;

  const SectionCard({
    super.key,
    required this.title,
    this.caption,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: AppTextStyles.cardTitle),
                ),
              ),
              if (caption != null) Text(caption!, style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

/// Linha "rótulo · valor · %" com barra fina, usada em categorias e pagamentos.
class ShareRow extends StatelessWidget {
  final String label;
  final double value;
  final double percentage;
  final IconData? icon;

  const ShareRow({
    super.key,
    required this.label,
    required this.value,
    required this.percentage,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final pct = percentage.isNaN ? 0.0 : percentage;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: AppColors.cinza),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.marfim, fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              Text.rich(
                TextSpan(
                  text: formatMoney(value),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  children: [
                    TextSpan(
                      text: '  ${pct.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: AppColors.cinza,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                style: const TextStyle(color: AppColors.marfim, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LemeProgressBar(value: pct / 100, height: 6),
        ],
      ),
    );
  }
}
