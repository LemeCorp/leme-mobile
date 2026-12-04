import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/monthly_summary.dart';
import '../../domain/entities/salary_cycle.dart';

enum _BudgetPeriod { daily, weekly }

/// Card principal da Home: quanto dá para gastar hoje (ou na semana) e como
/// está o ciclo salarial.
class BudgetHeroCard extends StatefulWidget {
  final SalaryCycle cycle;

  const BudgetHeroCard({super.key, required this.cycle});

  @override
  State<BudgetHeroCard> createState() => _BudgetHeroCardState();
}

class _BudgetHeroCardState extends State<BudgetHeroCard> {
  _BudgetPeriod _period = _BudgetPeriod.daily;

  (String, LemeTone) _status(SalaryCycleStatus status) {
    switch (status) {
      case SalaryCycleStatus.green:
        return ('Saudável', LemeTone.success);
      case SalaryCycleStatus.yellow:
        return ('Atenção', LemeTone.warning);
      case SalaryCycleStatus.red:
        return ('Crítico', LemeTone.error);
    }
  }

  /// Texto do balão do selo. Segue a regra da API: vermelho quando o
  /// comprometido chega à renda; amarelo quando chega ao limite saudável
  /// (renda menos a meta de economia).
  String _statusHint(SalaryCycle cycle) {
    final limit = formatMoney(cycle.healthyLimit);
    final hasGoal = cycle.savingsGoalMonthly > 0;
    switch (cycle.status) {
      case SalaryCycleStatus.green:
        return hasGoal
            ? 'Seus gastos estão abaixo do limite saudável de $limit '
                '(renda menos a meta de economia). Sua meta está garantida.'
            : 'Seus gastos estão abaixo da sua renda do ciclo.';
      case SalaryCycleStatus.yellow:
        return 'Seus gastos passaram do limite saudável de $limit '
            '(renda menos a meta de economia). A meta de economia de '
            '${formatMoney(cycle.savingsGoalMonthly)} deste ciclo está em risco.';
      case SalaryCycleStatus.red:
        return 'Seus gastos já consumiram toda a renda do ciclo '
            '(${formatMoney(cycle.monthlyIncome)}).';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cycle = widget.cycle;
    final weekly = _period == _BudgetPeriod.weekly;
    final budget = weekly ? cycle.weeklyBudget : cycle.dailyBudget;
    final hasBudget = cycle.budgetRemaining > 0 && budget > 0;
    final endLabel = formatDayMonth(cycle.endDate);
    final days = cycle.daysRemainingInCycle;
    final daysText = days == 1 ? 'falta 1 dia' : 'faltam $days dias';
    final (statusLabel, statusTone) = _status(cycle.status);
    final usedPct = (cycle.committedPercentage * 100).round();

    final caption = hasBudget
        ? '${weekly ? 'por semana' : 'por dia'} até $endLabel · $daysText'
        : 'Você já atingiu o limite saudável de gastos deste ciclo.';

    final footer = cycle.savingsGoalMonthly > 0
        ? '$usedPct% do teto de gastos usado · meta de economia '
            '${formatMoney(cycle.savingsGoalMonthly)} já reservada'
        : '$usedPct% do teto de gastos usado';

    return LemeCard(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  weekly ? 'Você pode gastar na semana' : 'Você pode gastar hoje',
                  style: const TextStyle(
                    color: AppColors.textoSuave,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              LemeSegmented<_BudgetPeriod>(
                compact: true,
                semanticLabel: 'Período',
                selected: _period,
                onChanged: (value) => setState(() => _period = value),
                segments: const [
                  LemeSegment(_BudgetPeriod.daily, 'Dia'),
                  LemeSegment(_BudgetPeriod.weekly, 'Semana'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatMoney(hasBudget ? budget : 0),
                    style: AppTextStyles.display.copyWith(
                      color: hasBudget ? AppColors.marfim : AppColors.error,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  caption,
                  style: TextStyle(
                    color: hasBudget ? AppColors.cinza : AppColors.error,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.linha),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ciclo ${formatDayMonth(cycle.startDate)} → $endLabel',
                  style: const TextStyle(color: AppColors.cinza, fontSize: 13),
                ),
              ),
              // Toque no selo abre o balão com o significado do status.
              Tooltip(
                message: _statusHint(cycle),
                triggerMode: TooltipTriggerMode.tap,
                showDuration: const Duration(seconds: 6),
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: LemePill(
                  label: statusLabel,
                  tone: statusTone,
                  showDot: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            label: '$usedPct% do teto de gastos usado',
            excludeSemantics: true,
            child: LemeProgressBar(
              value: cycle.committedPercentage,
              color: cycle.status == SalaryCycleStatus.red
                  ? AppColors.error
                  : AppColors.lataoClaro,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: LemeStat(
                  label: 'Renda',
                  value: formatMoney(cycle.monthlyIncome),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LemeStat(
                  label: 'Comprometido',
                  value: formatMoney(cycle.committed),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LemeStat(
                  label: 'Disponível',
                  value: formatMoney(cycle.available),
                  valueColor: cycle.available >= 0
                      ? AppColors.success
                      : AppColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(footer, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

/// Alternativa ao card do ciclo quando só há o resumo mensal.
class MonthSummaryHeroCard extends StatelessWidget {
  final MonthlySummary summary;
  final String monthLabel;

  const MonthSummaryHeroCard({
    super.key,
    required this.summary,
    required this.monthLabel,
  });

  @override
  Widget build(BuildContext context) {
    final limit = summary.spendingLimitMonthly;
    final used = summary.totalOutgoing;
    final progress = limit <= 0 ? 0.0 : (used / limit).clamp(0.0, 1.0);
    final pct = (progress * 100).round();
    final positive = summary.remaining >= 0;

    return LemeCard(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Balanço de $monthLabel',
            style: const TextStyle(
              color: AppColors.textoSuave,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatMoney(summary.remaining),
                    style: AppTextStyles.display.copyWith(
                      color: positive ? AppColors.marfim : AppColors.error,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Renda menos todas as despesas do mês, incluindo as fixas',
                  style: TextStyle(color: AppColors.cinza, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.linha),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Limite de gastos',
                  style: TextStyle(color: AppColors.cinza, fontSize: 13),
                ),
              ),
              LemePill(
                label: '$pct%',
                tone: progress >= 0.8 ? LemeTone.warning : LemeTone.brand,
              ),
            ],
          ),
          const SizedBox(height: 10),
          LemeProgressBar(
            value: progress,
            color: progress >= 0.8 ? AppColors.warning : AppColors.lataoClaro,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: LemeStat(label: 'Renda', value: formatMoney(summary.monthlyIncome)),
              ),
              const SizedBox(width: 8),
              Expanded(child: LemeStat(label: 'Gasto', value: formatMoney(used))),
              const SizedBox(width: 8),
              Expanded(child: LemeStat(label: 'Limite', value: formatMoney(limit))),
            ],
          ),
        ],
      ),
    );
  }
}
