import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/chart_fixed_vs_variable.dart';
import 'section_card.dart';

class FixedVsVariableCard extends StatelessWidget {
  final ChartFixedVsVariable data;
  final String? caption;

  const FixedVsVariableCard({super.key, required this.data, this.caption});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Fixas e variáveis',
      caption: caption,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: LemeSegmentBar(
              segments: [
                LemeBarSegment(data.fixedTotal, AppColors.lataoClaro),
                LemeBarSegment(data.variableTotal, AppColors.azul),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _LegendRow(
            color: AppColors.lataoClaro,
            label: 'Fixas',
            value: data.fixedTotal,
            percentage: data.fixedPercentage,
          ),
          const SizedBox(height: 8),
          _LegendRow(
            color: AppColors.azul,
            label: 'Variáveis',
            value: data.variableTotal,
            percentage: data.variablePercentage,
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final double value;
  final double percentage;

  const _LegendRow({
    required this.color,
    required this.label,
    required this.value,
    required this.percentage,
  });

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Row(
        children: [
          LemeLegendItem(color: color, label: label),
          const Spacer(),
          Text.rich(
            TextSpan(
              text: formatMoney(value),
              style: const TextStyle(fontWeight: FontWeight.w600),
              children: [
                TextSpan(
                  text: '  ${percentage.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: AppColors.cinza,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
            style: const TextStyle(color: AppColors.marfim, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
