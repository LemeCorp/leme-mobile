import 'package:finance_app_mobile/features/home/domain/entities/salary_cycle.dart';
import 'package:finance_app_mobile/features/home/presentation/widgets/budget_hero_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SalaryCycle _buildCycle({
  double dailyBudget = 100.0,
  double weeklyBudget = 700.0,
  double budgetRemaining = 1000.0,
  int daysRemainingInCycle = 10,
  SalaryCycleStatus status = SalaryCycleStatus.green,
}) {
  return SalaryCycle(
    startDate: DateTime(2026, 2, 5),
    endDate: DateTime(2026, 3, 4),
    label: '05/02 → 04/03',
    monthlyIncome: 5000.0,
    expenses: 1200.0,
    fixedExpenses: 800.0,
    installments: 300.0,
    committed: 2300.0,
    available: 1700.0,
    healthyLimit: 3500.0,
    spendingLimitMonthly: 4000.0,
    savingsGoalMonthly: 1000.0,
    salaryDay: 5,
    paymentDay: 5,
    status: status,
    budgetRemaining: budgetRemaining,
    daysRemainingInCycle: daysRemainingInCycle,
    dailyBudget: dailyBudget,
    weeklyBudget: weeklyBudget,
  );
}

Future<void> _pump(WidgetTester tester, SalaryCycle cycle) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: BudgetHeroCard(cycle: cycle)),
      ),
    ),
  );
}

void main() {
  group('BudgetHeroCard', () {
    testWidgets('shows daily budget by default', (tester) async {
      await _pump(tester, _buildCycle(dailyBudget: 120.5, weeklyBudget: 843.5));

      expect(find.text('Você pode gastar hoje'), findsOneWidget);
      expect(find.text('R\$\u00A0120,50'), findsOneWidget);
      expect(find.text('por dia até 04/03 · faltam 10 dias'), findsOneWidget);
    });

    testWidgets('switches to weekly budget when "Semana" is tapped', (tester) async {
      await _pump(tester, _buildCycle(dailyBudget: 120.5, weeklyBudget: 843.5));

      await tester.tap(find.text('Semana'));
      await tester.pump();

      expect(find.text('Você pode gastar na semana'), findsOneWidget);
      expect(find.text('R\$\u00A0843,50'), findsOneWidget);
      expect(find.text('por semana até 04/03 · faltam 10 dias'), findsOneWidget);
    });

    testWidgets('shows zero and warning when budget is exhausted', (tester) async {
      await _pump(
        tester,
        _buildCycle(dailyBudget: 0.0, weeklyBudget: 0.0, budgetRemaining: -50.0),
      );

      expect(find.text('R\$\u00A00,00'), findsOneWidget);
      expect(
        find.text('Você já atingiu o limite saudável de gastos deste ciclo.'),
        findsOneWidget,
      );
    });

    testWidgets('shows cycle period, status and summary values', (tester) async {
      await _pump(tester, _buildCycle(status: SalaryCycleStatus.yellow));

      expect(find.text('Ciclo 05/02 → 04/03'), findsOneWidget);
      expect(find.text('Atenção'), findsOneWidget);
      expect(find.text('R\$\u00A05.000,00'), findsOneWidget);
      expect(find.text('R\$\u00A02.300,00'), findsOneWidget);
      expect(find.text('R\$\u00A01.700,00'), findsOneWidget);
    });

    testWidgets('tocar em "Atenção" mostra o balão com o significado', (
      tester,
    ) async {
      await _pump(tester, _buildCycle(status: SalaryCycleStatus.yellow));

      expect(find.textContaining('limite saudável de'), findsNothing);

      await tester.tap(find.text('Atenção'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Seus gastos passaram do limite saudável de R\$ 3.500,00 '
          '(renda menos a meta de economia). A meta de economia de '
          'R\$ 1.000,00 deste ciclo está em risco.',
        ),
        findsOneWidget,
      );

      // O balão some sozinho depois de alguns segundos.
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(find.textContaining('limite saudável de'), findsNothing);
    });

    testWidgets('"Crítico" e "Saudável" também explicam o status', (
      tester,
    ) async {
      await _pump(tester, _buildCycle(status: SalaryCycleStatus.red));
      await tester.tap(find.text('Crítico'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Seus gastos já consumiram toda a renda do ciclo '
          '(R\$ 5.000,00).',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();

      await _pump(tester, _buildCycle(status: SalaryCycleStatus.green));
      await tester.tap(find.text('Saudável'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('abaixo do limite saudável de R\$ 3.500,00'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
    });

    testWidgets('uses singular when one day is left', (tester) async {
      await _pump(tester, _buildCycle(daysRemainingInCycle: 1));

      expect(find.text('por dia até 04/03 · falta 1 dia'), findsOneWidget);
    });
  });
}
