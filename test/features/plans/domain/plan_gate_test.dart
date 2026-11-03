import 'package:finance_app_mobile/features/plans/domain/entities/plan.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan_feature.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan_gate.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalog_snapshot.dart';
import '../fakes.dart';

Plan _planWith(List<PlanFeature> features) => Plan(
  id: 'plan-test',
  type: 'TEST',
  name: 'Teste',
  price: 1,
  billingPeriod: 'MONTHLY',
  active: true,
  features: features,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  group('matriz de travas do catálogo atual', () {
    // Quais travas cada plano libera; espelha a tabela de docs/travas-de-plano.md
    final expected = <Plan, Set<PlanGate>>{
      catalogFree: {PlanGate.manualExpenses, PlanGate.basicReports},
      catalogPlus: {
        PlanGate.manualExpenses,
        PlanGate.basicReports,
        PlanGate.advancedReports,
      },
      catalogPro: PlanGate.values.toSet(),
    };

    for (final MapEntry(key: plan, value: unlocked) in expected.entries) {
      for (final gate in PlanGate.values) {
        final expectation = unlocked.contains(gate);
        test(
          '${plan.name} ${expectation ? 'libera' : 'barra'} ${gate.name}',
          () {
            expect(plan.unlocks(gate), expectation);
          },
        );
      }
    }

    test('limite de cartões por plano', () {
      expect(catalogFree.limitOf(PlanFeatureCode.maxCards), 1);
      expect(catalogPlus.limitOf(PlanFeatureCode.maxCards), 3);
      expect(catalogPro.limitOf(PlanFeatureCode.maxCards), isNull);
    });
  });

  group('regras de leitura das features', () {
    test('feature ligada mas não incluída não libera a trava', () {
      final plan = _planWith([feature('AI_INSIGHTS', 'IA', included: false)]);
      expect(plan.unlocks(PlanGate.aiInsights), isFalse);
    });

    test('feature fora do plano não libera a trava', () {
      expect(_planWith([]).unlocks(PlanGate.patrimony), isFalse);
    });

    test('relatórios avançados liberam os básicos', () {
      final plan = _planWith([feature('ADVANCED_REPORTS', 'Avançados')]);
      expect(plan.unlocks(PlanGate.basicReports), isTrue);
    });

    test('code desconhecido pelo app não libera nada', () {
      final plan = _planWith([feature('NOVA_FEATURE', 'Nova')]);
      for (final gate in PlanGate.values) {
        expect(plan.unlocks(gate), isFalse);
      }
    });

    test('limite: sem a feature ligada é ilimitado, como no backend', () {
      expect(_planWith([]).limitOf(PlanFeatureCode.maxCards), isNull);
    });

    test('limite: vale o limit mesmo com included false, como no backend', () {
      final plan = _planWith([
        feature('MAX_CARDS', 'Cartões', included: false, limit: 0),
      ]);
      expect(plan.limitOf(PlanFeatureCode.maxCards), 0);
    });
  });
}
