import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/budget_overview.dart';

/// De onde vem o valor livre: salário menos meta de economia e compromissos.
class BudgetBreakdownCard extends StatelessWidget {
  final BudgetOverview overview;

  const BudgetBreakdownCard({super.key, required this.overview});

  @override
  Widget build(BuildContext context) {
    final commitments = overview.commitments;
    final deductions = <(String, double)>[
      ('Meta de economia', overview.savingsGoal),
      ('Contas fixas', commitments.fixedExpenses),
      ('Parcelas', commitments.installments),
      ('Empréstimos', commitments.loans),
      ('Gastos já lançados', commitments.expenses),
    ].where((row) => row.$2 > 0);

    return LemeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Row(label: 'Salário', value: formatMoney(overview.income)),
          for (final (label, value) in deductions)
            _Row(label: label, value: formatExpense(value)),
          const SizedBox(height: 4),
          const Divider(height: 1, color: AppColors.linha),
          const SizedBox(height: 4),
          _Row(
            label: 'Valor livre',
            value: formatMoney(overview.distributable),
            emphasized: true,
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasized;

  const _Row({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: emphasized
                    ? AppTextStyles.rowTitle
                    : const TextStyle(
                        color: AppColors.textoSuave,
                        fontSize: 14,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              value,
              style: emphasized
                  ? AppTextStyles.rowValue
                  : const TextStyle(color: AppColors.marfim, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
