import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/chart_top_expense.dart';
import 'section_card.dart';

class TopExpensesCard extends StatelessWidget {
  final List<ChartTopExpense> data;
  final String? caption;

  const TopExpensesCard({super.key, required this.data, this.caption});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Maiores despesas',
      caption: caption,
      child: Column(
        children: [
          for (var i = 0; i < data.length; i++) ...[
            if (i > 0) const Divider(height: 24),
            _TopExpenseRow(expense: data[i]),
          ],
        ],
      ),
    );
  }
}

class _TopExpenseRow extends StatelessWidget {
  final ChartTopExpense expense;

  const _TopExpenseRow({required this.expense});

  @override
  Widget build(BuildContext context) {
    final category = categoryOption(expense.category);
    final date = parseApiDate(expense.date);
    return MergeSemantics(
      child: Row(
        children: [
          LemeIconBox(icon: category.icon, size: 36, iconSize: 18, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.marfim,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  date == null ? category.label : '${category.label} · ${formatDayMonth(date)}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatExpense(expense.value),
            style: const TextStyle(
              color: AppColors.marfim,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
