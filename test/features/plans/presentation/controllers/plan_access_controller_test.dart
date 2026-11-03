import 'package:finance_app_mobile/features/plans/domain/entities/plan_feature.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan_gate.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_plans_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_user_plan_usecase.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plan_access_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../catalog_snapshot.dart';

void main() {
  late CatalogPlanRepository repository;
  late PlanAccessController controller;

  setUp(() {
    repository = CatalogPlanRepository();
    controller = PlanAccessController(
      GetUserPlanUseCase(repository),
      GetPlansUseCase(repository),
    );
  });

  test('antes de carregar, nenhuma trava barra', () {
    expect(controller.isLoaded, isFalse);
    for (final gate in PlanGate.values) {
      expect(controller.canUse(gate), isTrue);
    }
    expect(controller.limitOf(PlanFeatureCode.maxCards), isNull);
  });

  test('aplica as travas do plano efetivo', () async {
    repository.userPlan = catalogPlus;

    await controller.load();

    expect(controller.status, PlanAccessStatus.success);
    expect(controller.currentPlan, catalogPlus);
    expect(controller.canUse(PlanGate.advancedReports), isTrue);
    expect(controller.canUse(PlanGate.aiInsights), isFalse);
    expect(controller.limitOf(PlanFeatureCode.maxCards), 3);
  });

  test('sem plano informado o usuário fica no Free do catálogo', () async {
    await controller.load();

    expect(controller.currentPlan, catalogFree);
    expect(controller.canUse(PlanGate.patrimony), isFalse);
  });

  test('em erro mantém o último plano conhecido', () async {
    repository.userPlan = catalogPro;
    await controller.load();

    repository.shouldFail = true;
    await controller.load();

    expect(controller.status, PlanAccessStatus.error);
    expect(controller.currentPlan, catalogPro);
    expect(controller.canUse(PlanGate.aiInsights), isTrue);
  });

  test('sugere o plano mais barato que libera a trava', () async {
    await controller.load();

    expect(
      controller.cheapestPlanUnlocking(PlanGate.advancedReports),
      catalogPlus,
    );
    expect(controller.cheapestPlanUnlocking(PlanGate.aiInsights), catalogPro);
    expect(
      controller.cheapestPlanUnlocking(PlanGate.manualExpenses),
      catalogFree,
    );
  });

  test('chamadas simultâneas fazem uma busca só', () async {
    await Future.wait([controller.load(), controller.load()]);

    expect(repository.userPlanCalls, 1);
  });
}
