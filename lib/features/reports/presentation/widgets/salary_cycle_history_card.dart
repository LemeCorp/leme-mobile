import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../home/domain/entities/salary_cycle.dart';
import 'section_card.dart';

class SalaryCycleHistoryCard extends StatelessWidget {
  final List<SalaryCycle> cycles;

  const SalaryCycleHistoryCard({super.key, required this.cycles});

  @override
  Widget build(BuildContext context) {
    if (cycles.isEmpty) return const SizedBox.shrink();

    return SectionCard(
      title: 'Ciclos salariais',
      caption: cycles.length == 1 ? 'último' : 'últimos ${cycles.length}',
      child: Column(
        children: [
          for (var i = 0; i < cycles.length; i++) ...[
            if (i > 0) const Divider(height: 28),
            _CycleRow(cycle: cycles[i]),
          ],
        ],
      ),
    );
  }
}

class _CycleRow extends StatelessWidget {
  final SalaryCycle cycle;

  const _CycleRow({required this.cycle});

  (String, LemeTone) get _status {
    switch (cycle.status) {
      case SalaryCycleStatus.green:
        return ('Saudável', LemeTone.success);
      case SalaryCycleStatus.yellow:
        return ('Atenção', LemeTone.warning);
      case SalaryCycleStatus.red:
        return ('Crítico', LemeTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, tone) = _status;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${formatDayMonth(cycle.startDate)} → ${formatDayMonth(cycle.endDate)}',
                  style: const TextStyle(
                    color: AppColors.marfim,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              LemePill(label: label, tone: tone, showDot: true),
            ],
          ),
          const SizedBox(height: 10),
          LemeProgressBar(
            value: cycle.committedPercentage,
            height: 6,
            color: tone == LemeTone.error ? AppColors.error : AppColors.lataoClaro,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Comprometido ${formatMoney(cycle.committed)}',
                  style: AppTextStyles.caption,
                ),
              ),
              Text(
                'Sobrou ${formatMoney(cycle.available)}',
                style: AppTextStyles.caption.copyWith(
                  color: cycle.available >= 0 ? AppColors.success : AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
