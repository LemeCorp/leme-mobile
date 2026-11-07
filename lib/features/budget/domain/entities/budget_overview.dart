import 'package:equatable/equatable.dart';

import 'budget_plan.dart';

/// Ciclo salarial do planejamento, identificado pelo mês em que fecha.
class BudgetCycle extends Equatable {
  final int year;
  final int month;
  final DateTime startDate;
  final DateTime endDate;
  final String label;
  final int daysRemaining;

  const BudgetCycle({
    required this.year,
    required this.month,
    required this.startDate,
    required this.endDate,
    required this.label,
    required this.daysRemaining,
  });

  @override
  List<Object?> get props => [
    year,
    month,
    startDate,
    endDate,
    label,
    daysRemaining,
  ];
}

/// Compromissos do ciclo, que saem do salário antes da distribuição.
class BudgetCommitments extends Equatable {
  final double fixedExpenses;
  final double installments;
  final double loans;
  final double expenses;
  final double total;

  const BudgetCommitments({
    required this.fixedExpenses,
    required this.installments,
    required this.loans,
    required this.expenses,
    required this.total,
  });

  @override
  List<Object?> get props => [
    fixedExpenses,
    installments,
    loans,
    expenses,
    total,
  ];
}

/// Resumo do ciclo atual: quanto há para distribuir e, se já existir, o
/// planejamento salvo.
class BudgetOverview extends Equatable {
  final BudgetCycle cycle;
  final double income;
  final double savingsGoal;
  final BudgetCommitments commitments;

  /// Comprometido no ciclo por categoria (código da API → valor).
  final Map<String, double> committedByCategory;

  /// Salário - meta de economia - compromissos do ciclo. Nunca negativo.
  final double distributable;

  /// O que sobraria sem reservar a meta de economia.
  final double availableWithoutGoal;
  final BudgetPlan? budget;

  const BudgetOverview({
    required this.cycle,
    required this.income,
    required this.savingsGoal,
    required this.commitments,
    required this.committedByCategory,
    required this.distributable,
    required this.availableWithoutGoal,
    this.budget,
  });

  /// A API recusa salvar ou sugerir quando não sobra nada para distribuir.
  bool get canDistribute => distributable > 0;

  double committedIn(String category) => committedByCategory[category] ?? 0;

  @override
  List<Object?> get props => [
    cycle,
    income,
    savingsGoal,
    commitments,
    committedByCategory,
    distributable,
    availableWithoutGoal,
    budget,
  ];
}
