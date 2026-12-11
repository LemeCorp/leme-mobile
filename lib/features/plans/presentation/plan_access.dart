import 'package:flutter/material.dart';

import '../../../di/injector.dart';
import '../../../routes/app_routes.dart';
import '../domain/entities/plan.dart';
import '../domain/entities/plan_feature.dart';
import '../domain/entities/plan_gate.dart';
import '../../telemetry/presentation/telemetry.dart';
import 'controllers/plan_access_controller.dart';
import 'widgets/plan_upgrade_sheet.dart';

/// Confere a trava antes de abrir [gate]. Bloqueado, convida a assinar e
/// devolve `false`; quem chama só segue com `true`.
Future<bool> ensurePlanAccess(BuildContext context, PlanGate gate) async {
  final access = injector<PlanAccessController>();
  bool allowed() => access.canUse(gate);

  if (!access.isLoaded) await access.load();
  if (allowed()) return true;
  if (!context.mounted) return false;

  final current = access.currentPlan!;
  final required = access.cheapestPlanUnlocking(gate);
  final name = _featureName(gate, required);
  Telemetry.paywallShown(_featureCode(gate, required));
  final openPlans = await showPlanUpgradeSheet(
    context,
    closeWhen: _recheck(access, allowed),
    title: required == null
        ? 'Recurso fora do seu plano'
        : 'Disponível no plano ${required.name}',
    message: required == null
        ? '$name não faz parte do plano ${current.name}.'
        : '$name não faz parte do plano ${current.name}. Assine o '
              '${required.name} para liberar este e outros recursos.',
  );
  if (allowed()) return true;
  if (openPlans && context.mounted) await openPlansPage(context);
  return false;
}

/// Confere o limite de [code] antes de cadastrar mais um item (o usuário já
/// tem [used]). No limite, convida a assinar e devolve `false`.
Future<bool> ensurePlanLimit(
  BuildContext context,
  PlanFeatureCode code, {
  required int used,
  required String Function(Plan plan, int limit) message,
}) async {
  final access = injector<PlanAccessController>();
  bool withinLimit() {
    final limit = access.limitOf(code);
    return limit == null || used < limit;
  }

  if (!access.isLoaded) await access.load();
  final plan = access.currentPlan;
  final limit = access.limitOf(code);
  if (plan == null || limit == null || used < limit) return true;
  if (!context.mounted) return false;

  Telemetry.paywallShown(code.value);
  final openPlans = await showPlanUpgradeSheet(
    context,
    closeWhen: _recheck(access, withinLimit),
    title: 'Você chegou ao limite do ${plan.name}',
    message: message(plan, limit),
  );
  if (withinLimit()) return true;
  if (openPlans && context.mounted) await openPlansPage(context);
  return false;
}

/// Abre a escolha de planos e, na volta, recarrega as travas.
Future<void> openPlansPage(BuildContext context) async {
  await Navigator.pushNamed(context, AppRoutes.plans);
  await injector<PlanAccessController>().load();
}

/// O plano em memória pode estar velho (acabou de assinar): recarrega com o
/// convite já aberto, sem segurar a sheet esperando a rede. Completa com
/// `true` se a recarga liberou o recurso, e o convite fecha sozinho.
Future<bool> _recheck(PlanAccessController access, bool Function() allowed) =>
    access.load().then((_) => allowed());

/// Código da feature que [gate] pede (`ADVANCED_REPORTS`): a mesma de
/// [_featureName], para o ADM juntar os convites por recurso.
String _featureCode(PlanGate gate, Plan? required) {
  for (final code in gate.unlockedBy) {
    final feature = required?.getFeature(code);
    if (feature != null && feature.included) return code.value;
  }
  return gate.unlockedBy.first.value;
}

/// Nome da feature como o ADM cadastrou no plano que libera [gate].
String _featureName(PlanGate gate, Plan? required) {
  for (final code in gate.unlockedBy) {
    final feature = required?.getFeature(code);
    if (feature != null && feature.included) return feature.name;
  }
  return gate.label;
}
