import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/expense.dart';

/// Linha de gasto dentro do grupo "Gastos do mês". Toque abre as ações;
/// deslizar para a direita edita e para a esquerda exclui.
class ExpenseTile extends StatelessWidget {
  final Expense expense;
  final bool isFixed;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ExpenseTile({
    super.key,
    required this.expense,
    this.isFixed = false,
    this.onEdit,
    this.onDelete,
  });

  bool get _editable => onEdit != null || onDelete != null;

  void _showActions(BuildContext context) {
    showLemeActions(
      context,
      title: expense.description,
      subtitle: '${formatExpense(expense.value)} · ${categoryOption(expense.category).label}',
      actions: [
        if (onEdit != null)
          LemeSheetAction(
            icon: Icons.edit_outlined,
            label: 'Editar despesa',
            onTap: onEdit!,
          ),
        if (onDelete != null)
          LemeSheetAction(
            icon: Icons.delete_outline_rounded,
            label: 'Excluir despesa',
            destructive: true,
            onTap: onDelete!,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final category = categoryOption(expense.category);
    final payment = paymentOption(expense.paymentMethod);
    final date = parseApiDate(expense.date);
    final tag = isFixed
        ? 'Fixa'
        : expense.isLoanInstallment
            ? 'Empréstimo'
            : null;

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          LemeIconBox(icon: category.icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.rowTitle,
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    text: '${category.label} · ${payment.label}',
                    children: [
                      if (tag != null)
                        TextSpan(
                          text: ' · $tag',
                          style: const TextStyle(
                            color: AppColors.lataoClaro,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatExpense(expense.value), style: AppTextStyles.rowValue),
              const SizedBox(height: 2),
              Text(
                date == null ? expense.date : formatDayMonth(date),
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ],
      ),
    );

    if (!_editable) return row;

    return Dismissible(
      key: ValueKey('expense_${expense.id}'),
      direction: DismissDirection.horizontal,
      background: const _SwipeBackground(
        color: AppColors.elevado,
        icon: Icons.edit_outlined,
        iconColor: AppColors.lataoClaro,
        label: 'Editar',
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: _SwipeBackground(
        color: AppColors.error.withValues(alpha: 0.18),
        icon: Icons.delete_outline_rounded,
        iconColor: AppColors.error,
        label: 'Excluir',
        alignment: Alignment.centerRight,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onEdit?.call();
        } else {
          onDelete?.call();
        }
        return false;
      },
      child: Semantics(
        hint: 'Toque para editar ou excluir',
        child: InkWell(onTap: () => _showActions(context), child: row),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  final Color color;
  final IconData icon;
  final Color iconColor;
  final String label;
  final Alignment alignment;

  const _SwipeBackground({
    required this.color,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.alignment,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: iconColor,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
