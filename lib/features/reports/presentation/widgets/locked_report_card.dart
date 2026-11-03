import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../plans/domain/entities/plan_gate.dart';
import '../../../plans/presentation/plan_access.dart';
import '../../../plans/presentation/widgets/plan_lock_pill.dart';

/// Card de relatório fora do plano do usuário: mostra o que ele libera e,
/// ao toque, convida a assinar.
class LockedReportCard extends StatelessWidget {
  final String title;
  final String description;
  final PlanGate gate;

  const LockedReportCard({
    super.key,
    required this.title,
    required this.description,
    required this.gate,
  });

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      radius: 24,
      onTap: () => ensurePlanAccess(context, gate),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: AppTextStyles.cardTitle),
                ),
              ),
              PlanLockPill(gate: gate),
            ],
          ),
          const SizedBox(height: 8),
          Text(description, style: AppTextStyles.body),
        ],
      ),
    );
  }
}
