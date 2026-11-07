import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/budget_overview.dart';

/// "Ciclo 26/10 → 25/11 · faltam 19 dias".
class BudgetCycleCaption extends StatelessWidget {
  final BudgetCycle cycle;

  const BudgetCycleCaption({super.key, required this.cycle});

  @override
  Widget build(BuildContext context) {
    final days = cycle.daysRemaining;
    final daysText = days == 1 ? 'falta 1 dia' : 'faltam $days dias';
    return Text(
      'Ciclo ${cycle.label} · $daysText',
      style: const TextStyle(color: AppColors.cinza, fontSize: 13),
    );
  }
}
