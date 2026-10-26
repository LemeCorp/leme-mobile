import 'package:finance_app_mobile/features/plans/domain/entities/plan_comparison.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  test('planGains: o que o Plus libera em relação ao Free', () {
    expect(planGains(freePlan, plusPlan), [
      'Cartões de crédito ilimitados',
      'Sincronização bancária',
    ]);
  });

  test('planLosses: downgrade do Pro para o Plus', () {
    expect(planLosses(proPlan, plusPlan), ['Insights com IA']);
  });

  test('planLosses: limite de cartões aparece com o novo limite', () {
    expect(planLosses(plusPlan, freePlan), [
      'Cartões de crédito ilimitados (o Free permite até 2)',
      'Sincronização bancária',
    ]);
  });

  test('freePlanRestrictions: como fica a conta no Free', () {
    expect(freePlanRestrictions(proPlan, freePlan), [
      'Até 2 cartões de crédito',
      'Sem sincronização bancária',
      'Sem insights com IA',
    ]);
  });
}
