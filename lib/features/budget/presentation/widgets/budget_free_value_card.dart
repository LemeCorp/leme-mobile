import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/budget_overview.dart';
import 'budget_cycle_caption.dart';

/// Primeiro passo: quanto há para distribuir antes de existir um planejamento.
class BudgetFreeValueCard extends StatelessWidget {
  final BudgetOverview overview;
  final VoidCallback onDistribute;
  final VoidCallback onAdjustGoals;

  const BudgetFreeValueCard({
    super.key,
    required this.overview,
    required this.onDistribute,
    required this.onAdjustGoals,
  });

  String get _nothingLeftMessage {
    final withoutGoal = overview.availableWithoutGoal;
    if (withoutGoal <= 0) {
      return 'Seus compromissos já usam todo o salário deste ciclo.';
    }
    return 'Seus compromissos e a meta de economia já usam todo o salário '
        'deste ciclo. Sem a meta, sobrariam ${formatMoney(withoutGoal)}.';
  }

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Valor livre para distribuir',
                  style: TextStyle(color: AppColors.textoSuave, fontSize: 14),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatMoney(overview.distributable),
                    style: AppTextStyles.amount,
                  ),
                ),
                const SizedBox(height: 6),
                BudgetCycleCaption(cycle: overview.cycle),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (overview.canDistribute)
            LemePrimaryButton(
              label: 'Distribuir valor livre',
              onPressed: onDistribute,
            )
          else ...[
            Text(_nothingLeftMessage, style: AppTextStyles.body),
            const SizedBox(height: 16),
            LemeSecondaryButton(
              label: 'Ajustar renda e metas',
              onPressed: onAdjustGoals,
            ),
          ],
        ],
      ),
    );
  }
}
