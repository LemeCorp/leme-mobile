import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/budget_overview.dart';
import '../../domain/entities/budget_plan.dart';
import 'budget_cycle_caption.dart';

/// Situação geral do planejamento salvo.
class BudgetPlanSummaryCard extends StatelessWidget {
  final BudgetCycle cycle;
  final BudgetPlan plan;

  const BudgetPlanSummaryCard({
    super.key,
    required this.cycle,
    required this.plan,
  });

  @override
  Widget build(BuildContext context) {
    final over = plan.totalRemaining < 0;
    final usedPercent = formatPercent(plan.progress * 100);

    return LemeCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        over ? 'Acima do planejado' : 'Ainda pode gastar',
                        style: const TextStyle(
                          color: AppColors.textoSuave,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (plan.source == BudgetSource.ai)
                      const LemePill(
                        label: 'Sugerido pela IA',
                        icon: Icons.auto_awesome_outlined,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatMoney(plan.totalRemaining.abs()),
                    style: AppTextStyles.amount.copyWith(
                      color: over ? AppColors.error : AppColors.marfim,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                BudgetCycleCaption(cycle: cycle),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            label: '$usedPercent do planejado usado',
            excludeSemantics: true,
            child: LemeProgressBar(
              value: plan.progress,
              color: over ? AppColors.error : AppColors.lataoClaro,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: LemeStat(
                  label: 'Planejado',
                  value: formatMoney(plan.totalPlanned),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LemeStat(
                  label: 'Gasto',
                  value: formatMoney(plan.totalSpent),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
