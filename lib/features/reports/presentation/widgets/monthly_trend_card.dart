import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/chart_highest_month.dart';
import '../../domain/entities/chart_monthly_trend.dart';

/// Gasto por mês do ano em barras, com o mês atual em latão e o de maior
/// gasto em destaque neutro.
class MonthlyTrendCard extends StatelessWidget {
  final List<ChartMonthlyTrend> data;
  final ChartHighestMonth? highestMonth;
  final int year;

  const MonthlyTrendCard({
    super.key,
    required this.data,
    required this.year,
    this.highestMonth,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isCurrentYear = year == now.year;
    final totals = List<double>.filled(12, 0);
    for (final d in data) {
      if (d.month >= 1 && d.month <= 12) totals[d.month - 1] += d.total;
    }
    final maxTotal = totals.fold<double>(0, (m, t) => t > m ? t : m);
    final highest = highestMonth != null && highestMonth!.year == year
        ? highestMonth!.month
        : null;

    final String headline;
    final double headlineValue;
    final String averageLabel;
    final double average;
    if (isCurrentYear) {
      headline = '${monthName(now.month, capitalized: true)} até agora';
      headlineValue = totals[now.month - 1];
      final past = totals.sublist(0, now.month - 1);
      average = past.isEmpty ? 0 : past.reduce((a, b) => a + b) / past.length;
      averageLabel = now.month > 2
          ? 'Média ${monthShortNames[0]}–${monthShortNames[now.month - 2]}'
          : 'Média do ano';
    } else {
      headline = 'Total de $year';
      headlineValue = totals.reduce((a, b) => a + b);
      final withData = totals.where((t) => t > 0).toList();
      average = withData.isEmpty
          ? 0
          : withData.reduce((a, b) => a + b) / withData.length;
      averageLabel = 'Média mensal';
    }

    String? highestText;
    if (highestMonth != null && highestMonth!.year == year) {
      highestText = '${monthName(highestMonth!.month)}, ${formatMoney(highestMonth!.total)}';
    }

    return LemeCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headline,
                        style: const TextStyle(color: AppColors.textoSuave, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatMoney(headlineValue),
                          style: AppTextStyles.amount.copyWith(fontSize: 30),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (average > 0) ...[
                const SizedBox(width: 12),
                LemeStat(
                  label: averageLabel,
                  value: formatMoney(average),
                  valueSize: 14,
                  alignment: CrossAxisAlignment.end,
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Semantics(
            label: highestText == null
                ? 'Gasto mensal em $year'
                : 'Gasto mensal em $year: maior em $highestText',
            child: SizedBox(
              height: 120,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var m = 1; m <= 12; m++) ...[
                    if (m > 1) const SizedBox(width: 6),
                    Expanded(
                      child: _Bar(
                        month: m,
                        total: totals[m - 1],
                        maxTotal: maxTotal,
                        future: isCurrentYear && m > now.month,
                        current: isCurrentYear && m == now.month,
                        highest: m == highest,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var m = 1; m <= 12; m++) ...[
                  if (m > 1) const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      monthInitials[m - 1],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: (isCurrentYear && m == now.month) || m == highest
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: isCurrentYear && m == now.month
                            ? AppColors.lataoClaro
                            : m == highest
                                ? AppColors.marfim
                                : isCurrentYear && m > now.month
                                    ? AppColors.nevoa
                                    : AppColors.cinza,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (highestText != null) ...[
            const SizedBox(height: 14),
            Text.rich(
              TextSpan(
                text: 'Maior gasto do ano: ',
                children: [
                  TextSpan(
                    text: highestText,
                    style: const TextStyle(
                      color: AppColors.marfim,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              style: const TextStyle(color: AppColors.cinza, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final int month;
  final double total;
  final double maxTotal;
  final bool future;
  final bool current;
  final bool highest;

  const _Bar({
    required this.month,
    required this.total,
    required this.maxTotal,
    required this.future,
    required this.current,
    required this.highest,
  });

  @override
  Widget build(BuildContext context) {
    final height = future || maxTotal <= 0 || total <= 0
        ? 4.0
        : (total / maxTotal * 116).clamp(6.0, 116.0);
    final color = future
        ? AppColors.divisor
        : current
            ? AppColors.lataoClaro
            : highest
                ? AppColors.realce
                : AppColors.grafite;

    return Tooltip(
      message: '${monthName(month, capitalized: true)}: ${formatMoney(total)}',
      triggerMode: TooltipTriggerMode.tap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}
