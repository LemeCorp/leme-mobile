import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/formatters/currency_input_formatter.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Quanto do valor livre vai para uma categoria.
class BudgetAmountRow extends StatelessWidget {
  final ExpenseOption category;
  final TextEditingController controller;

  /// Já comprometido no ciclo: o backend soma ao valor informado.
  final double committed;
  final String? reason;
  final ValueChanged<String> onChanged;

  const BudgetAmountRow({
    super.key,
    required this.category,
    required this.controller,
    required this.committed,
    this.reason,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LemeIconBox(
                icon: category.icon,
                background: AppColors.superficie,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(category.label, style: AppTextStyles.rowTitle),
                    if (committed > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        '+ ${formatMoney(committed)} já comprometidos',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(width: 136, child: _buildField()),
            ],
          ),
          if (reason != null) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 52),
              child: Text(reason!, style: AppTextStyles.caption),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildField() {
    return Semantics(
      label: category.label,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        inputFormatters: const [CurrencyInputFormatter()],
        textAlign: TextAlign.end,
        onChanged: onChanged,
        style: const TextStyle(color: AppColors.marfim, fontSize: 15),
        decoration: const InputDecoration(
          hintText: '0,00',
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          prefixIcon: Padding(
            padding: EdgeInsetsDirectional.only(start: 12, end: 4),
            child: Center(
              widthFactor: 1,
              child: Text(
                'R\$',
                style: TextStyle(color: AppColors.cinza, fontSize: 14),
              ),
            ),
          ),
          prefixIconConstraints: BoxConstraints(minHeight: 44),
        ),
      ),
    );
  }
}
