import 'package:flutter/material.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../domain/entities/plan_gate.dart';
import '../controllers/plan_access_controller.dart';

/// Selo com cadeado e o plano que libera [gate]; some quando o recurso já
/// está no plano do usuário.
class PlanLockPill extends StatelessWidget {
  final PlanGate gate;

  const PlanLockPill({super.key, required this.gate});

  @override
  Widget build(BuildContext context) {
    final access = injector<PlanAccessController>();
    return ListenableBuilder(
      listenable: access,
      builder: (context, _) {
        if (access.canUse(gate)) return const SizedBox.shrink();
        final required = access.cheapestPlanUnlocking(gate);
        return LemePill(
          label: required?.name ?? 'Bloqueado',
          icon: Icons.lock_outline_rounded,
        );
      },
    );
  }
}
