import 'package:finance_app_mobile/features/plans/domain/entities/plan.dart';
import 'package:finance_app_mobile/features/plans/domain/repositories/plan_repository.dart';
import 'package:fpdart/fpdart.dart';

import 'fakes.dart';

// Retrato de GET /plans em 03/11/2026. Ao mudar planos ou features no ADM,
// atualize este arquivo e a matriz de plan_gate_test.dart (ver
// docs/travas-de-plano.md).

final catalogFree = Plan(
  id: 'plan_free_001',
  type: 'FREE',
  name: 'Grátis',
  price: 0,
  billingPeriod: 'MONTHLY',
  active: true,
  features: [
    feature('MANUAL_EXPENSES', 'Controle manual de despesas e receitas'),
    feature('MAX_CARDS', 'Cartões de crédito', limit: 1),
    feature('BASIC_REPORTS', 'Relatórios básicos de gastos'),
    feature('BANK_SYNC', 'Sincronização bancária automática', included: false),
  ],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final catalogPlus = Plan(
  id: 'plan_plus_002',
  type: 'PLUS',
  name: 'Plus',
  price: 5.9,
  billingPeriod: 'MONTHLY',
  active: true,
  features: [
    feature('MANUAL_EXPENSES', 'Controle manual de despesas e receitas'),
    feature('MAX_CARDS', 'Cartões de crédito', limit: 3),
    feature('BANK_SYNC', 'Sincronização bancária automática'),
    feature('ADVANCED_REPORTS', 'Relatórios avançados por ciclo'),
    feature(
      'PATRIMONY_TRACKING',
      'Acompanhamento patrimonial',
      included: false,
    ),
    feature('AI_INSIGHTS', 'Inteligência Financeira com IA', included: false),
  ],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final catalogPro = Plan(
  id: 'plan_pro_003',
  type: 'PRO',
  name: 'Pro',
  price: 8.5,
  billingPeriod: 'MONTHLY',
  active: true,
  features: [
    feature('MANUAL_EXPENSES', 'Controle manual de despesas e receitas'),
    feature('MAX_CARDS', 'Cartões de crédito'),
    feature('BANK_SYNC', 'Sincronização bancária automática'),
    feature('ADVANCED_REPORTS', 'Relatórios avançados por ciclo'),
    feature('PATRIMONY_TRACKING', 'Acompanhamento patrimonial'),
    feature('AI_INSIGHTS', 'Inteligência Financeira com IA'),
    feature('PRIORITY_SUPPORT', 'Suporte prioritário'),
  ],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final catalog = [catalogFree, catalogPlus, catalogPro];

/// Devolve o catálogo acima e [userPlan] como plano efetivo.
class CatalogPlanRepository implements PlanRepository {
  Plan? userPlan;
  bool shouldFail = false;
  int userPlanCalls = 0;

  /// Segura a resposta de `getUserPlan` até completar (rede lenta).
  Future<void>? userPlanDelay;

  @override
  Future<Either<String, List<Plan>>> getPlans() async {
    if (shouldFail) return const Left('Erro ao buscar planos');
    return Right(catalog);
  }

  @override
  Future<Either<String, Plan?>> getUserPlan() async {
    userPlanCalls++;
    if (userPlanDelay != null) await userPlanDelay;
    if (shouldFail) return const Left('Erro ao buscar seu plano');
    return Right(userPlan);
  }
}
