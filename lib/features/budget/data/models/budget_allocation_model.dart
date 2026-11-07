import 'package:equatable/equatable.dart';

import '../../domain/entities/budget_allocation.dart';

class BudgetAllocationModel extends Equatable {
  final String category;
  final double amount;

  const BudgetAllocationModel({required this.category, required this.amount});

  factory BudgetAllocationModel.fromEntity(BudgetAllocation allocation) {
    return BudgetAllocationModel(
      category: allocation.category,
      amount: allocation.amount,
    );
  }

  Map<String, dynamic> toJson() => {'category': category, 'amount': amount};

  @override
  List<Object?> get props => [category, amount];
}
