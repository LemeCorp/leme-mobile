import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/budget_plan.dart';

/// Planejado e realizado de uma categoria.
class BudgetCategoryCard extends StatelessWidget {
  final BudgetCategory item;

  const BudgetCategoryCard({super.key, required this.item});

  (String, LemeTone) get _situation {
    if (item.isUnplanned) return ('Fora do plano', LemeTone.warning);
    if (item.isOverPlanned) return ('Acima do plano', LemeTone.error);
    return switch (item.status) {
      BudgetCategoryStatus.green => ('Dentro do plano', LemeTone.success),
      BudgetCategoryStatus.yellow => ('Perto do limite', LemeTone.warning),
      BudgetCategoryStatus.red => ('No limite', LemeTone.error),
    };
  }

  String get _usage => item.isUnplanned
      ? '${formatMoney(item.spent)} sem planejamento'
      : '${formatMoney(item.spent)} de ${formatMoney(item.planned)}';

  /// Sem planejado não há saldo: o selo e a linha de uso já dizem tudo.
  String? get _balance {
    if (item.isUnplanned) return null;
    if (item.isOverPlanned) return 'Passou ${formatMoney(-item.remaining)}';
    if (item.remaining == 0) {
      return item.isCommitmentsOnly
          ? 'Só compromissos do ciclo'
          : 'Nada restante nesta categoria';
    }
    final left = 'Restam ${formatMoney(item.remaining)}';
    return item.dailyRemaining > 0
        ? '$left · ${formatMoney(item.dailyRemaining)} por dia'
        : left;
  }

  @override
  Widget build(BuildContext context) {
    final option = categoryOption(item.category);
    final (label, tone) = _situation;

    return LemeCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LemeIconBox(icon: option.icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.rowTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(_usage, style: AppTextStyles.caption),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              LemePill(label: label, tone: tone),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            label: _usage,
            excludeSemantics: true,
            child: LemeProgressBar(
              value: item.progress,
              height: 6,
              color: tone.color,
            ),
          ),
          if (_balance != null) ...[
            const SizedBox(height: 8),
            Text(
              _balance!,
              style: TextStyle(
                color: item.isOverPlanned ? AppColors.error : AppColors.cinza,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
