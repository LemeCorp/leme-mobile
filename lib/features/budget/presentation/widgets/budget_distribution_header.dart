import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Quanto do valor livre já foi distribuído. Fica fixo enquanto a lista rola.
class BudgetDistributionHeader extends StatelessWidget {
  final double distributable;
  final double distributed;

  /// Negativo: passou do valor livre.
  final double left;

  const BudgetDistributionHeader({
    super.key,
    required this.distributable,
    required this.distributed,
    required this.left,
  });

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (left) {
      < 0 => ('Acima do valor livre', AppColors.error),
      0 => ('Tudo distribuído', AppColors.success),
      _ => ('Falta distribuir', AppColors.marfim),
    };

    return LemeCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: AppTextStyles.label),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatMoney(left.abs()),
                          style: AppTextStyles.pageTitle.copyWith(color: color),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'de ${formatMoney(distributable)}',
                  style: AppTextStyles.caption,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ExcludeSemantics(
            child: LemeProgressBar(
              value: distributable > 0 ? distributed / distributable : 0,
              height: 6,
              color: left < 0 ? AppColors.error : AppColors.lataoClaro,
            ),
          ),
        ],
      ),
    );
  }
}
