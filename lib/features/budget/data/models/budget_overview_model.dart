import 'package:equatable/equatable.dart';

import '../../domain/entities/budget_overview.dart';
import '../../domain/entities/budget_plan.dart';

double _money(Object? value) => (value as num?)?.toDouble() ?? 0;

class BudgetCategoryModel extends Equatable {
  final String category;
  final double planned;
  final double reserved;
  final double allocated;
  final double spent;
  final double remaining;
  final double dailyRemaining;
  final String? status;

  const BudgetCategoryModel({
    required this.category,
    required this.planned,
    required this.reserved,
    required this.allocated,
    required this.spent,
    required this.remaining,
    required this.dailyRemaining,
    this.status,
  });

  factory BudgetCategoryModel.fromJson(Map<String, dynamic> json) {
    return BudgetCategoryModel(
      category: json['category'] as String,
      planned: _money(json['planned']),
      reserved: _money(json['reserved']),
      allocated: _money(json['allocated']),
      spent: _money(json['spent']),
      remaining: _money(json['remaining']),
      dailyRemaining: _money(json['dailyRemaining']),
      status: json['status'] as String?,
    );
  }

  BudgetCategory toEntity() {
    return BudgetCategory(
      category: category,
      planned: planned,
      reserved: reserved,
      allocated: allocated,
      spent: spent,
      remaining: remaining,
      dailyRemaining: dailyRemaining,
      status: BudgetCategoryStatus.fromString(status),
    );
  }

  @override
  List<Object?> get props => [
    category,
    planned,
    reserved,
    allocated,
    spent,
    remaining,
    dailyRemaining,
    status,
  ];
}

class BudgetPlanModel extends Equatable {
  final String id;
  final String? source;
  final double income;
  final double savingsGoal;
  final double totalPlanned;
  final double totalSpent;
  final double totalRemaining;
  final DateTime updatedAt;
  final List<BudgetCategoryModel> items;

  const BudgetPlanModel({
    required this.id,
    this.source,
    required this.income,
    required this.savingsGoal,
    required this.totalPlanned,
    required this.totalSpent,
    required this.totalRemaining,
    required this.updatedAt,
    required this.items,
  });

  factory BudgetPlanModel.fromJson(Map<String, dynamic> json) {
    return BudgetPlanModel(
      id: json['id'] as String,
      source: json['source'] as String?,
      income: _money(json['income']),
      savingsGoal: _money(json['savingsGoal']),
      totalPlanned: _money(json['totalPlanned']),
      totalSpent: _money(json['totalSpent']),
      totalRemaining: _money(json['totalRemaining']),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      items: (json['items'] as List<dynamic>? ?? const [])
          .map((e) => BudgetCategoryModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  BudgetPlan toEntity() {
    return BudgetPlan(
      id: id,
      source: BudgetSource.fromString(source),
      income: income,
      savingsGoal: savingsGoal,
      totalPlanned: totalPlanned,
      totalSpent: totalSpent,
      totalRemaining: totalRemaining,
      updatedAt: updatedAt,
      items: items.map((item) => item.toEntity()).toList(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    source,
    income,
    savingsGoal,
    totalPlanned,
    totalSpent,
    totalRemaining,
    updatedAt,
    items,
  ];
}

class BudgetCycleModel extends Equatable {
  final int year;
  final int month;
  final DateTime startDate;
  final DateTime endDate;
  final String label;
  final int daysRemaining;

  const BudgetCycleModel({
    required this.year,
    required this.month,
    required this.startDate,
    required this.endDate,
    required this.label,
    required this.daysRemaining,
  });

  factory BudgetCycleModel.fromJson(Map<String, dynamic> json) {
    return BudgetCycleModel(
      year: json['year'] as int,
      month: json['month'] as int,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      label: json['label'] as String,
      daysRemaining: json['daysRemaining'] as int,
    );
  }

  BudgetCycle toEntity() {
    return BudgetCycle(
      year: year,
      month: month,
      startDate: startDate,
      endDate: endDate,
      label: label,
      daysRemaining: daysRemaining,
    );
  }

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

class BudgetCommitmentsModel extends Equatable {
  final double fixedExpenses;
  final double installments;
  final double loans;
  final double expenses;
  final double total;

  const BudgetCommitmentsModel({
    required this.fixedExpenses,
    required this.installments,
    required this.loans,
    required this.expenses,
    required this.total,
  });

  factory BudgetCommitmentsModel.fromJson(Map<String, dynamic> json) {
    return BudgetCommitmentsModel(
      fixedExpenses: _money(json['fixedExpenses']),
      installments: _money(json['installments']),
      loans: _money(json['loans']),
      expenses: _money(json['expenses']),
      total: _money(json['total']),
    );
  }

  BudgetCommitments toEntity() {
    return BudgetCommitments(
      fixedExpenses: fixedExpenses,
      installments: installments,
      loans: loans,
      expenses: expenses,
      total: total,
    );
  }

  @override
  List<Object?> get props => [
    fixedExpenses,
    installments,
    loans,
    expenses,
    total,
  ];
}

class BudgetOverviewModel extends Equatable {
  final BudgetCycleModel cycle;
  final double income;
  final double savingsGoal;
  final BudgetCommitmentsModel commitments;
  final Map<String, double> committedByCategory;
  final double distributable;
  final double availableWithoutGoal;
  final BudgetPlanModel? budget;

  const BudgetOverviewModel({
    required this.cycle,
    required this.income,
    required this.savingsGoal,
    required this.commitments,
    required this.committedByCategory,
    required this.distributable,
    required this.availableWithoutGoal,
    this.budget,
  });

  factory BudgetOverviewModel.fromJson(Map<String, dynamic> json) {
    final committed = json['committedByCategory'] as List<dynamic>? ?? const [];
    final budget = json['budget'] as Map<String, dynamic>?;

    return BudgetOverviewModel(
      cycle: BudgetCycleModel.fromJson(json['cycle'] as Map<String, dynamic>),
      income: _money(json['income']),
      savingsGoal: _money(json['savingsGoal']),
      commitments: BudgetCommitmentsModel.fromJson(
        json['commitments'] as Map<String, dynamic>,
      ),
      committedByCategory: {
        for (final item in committed.cast<Map<String, dynamic>>())
          item['category'] as String: _money(item['amount']),
      },
      distributable: _money(json['distributable']),
      availableWithoutGoal: _money(json['availableWithoutGoal']),
      budget: budget == null ? null : BudgetPlanModel.fromJson(budget),
    );
  }

  BudgetOverview toEntity() {
    return BudgetOverview(
      cycle: cycle.toEntity(),
      income: income,
      savingsGoal: savingsGoal,
      commitments: commitments.toEntity(),
      committedByCategory: committedByCategory,
      distributable: distributable,
      availableWithoutGoal: availableWithoutGoal,
      budget: budget?.toEntity(),
    );
  }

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
