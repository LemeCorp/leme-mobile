import 'package:equatable/equatable.dart';

/// Parte do valor livre dada a uma categoria ao salvar. O que já está
/// comprometido nela é somado pelo backend.
class BudgetAllocation extends Equatable {
  final String category;
  final double amount;

  const BudgetAllocation({required this.category, required this.amount});

  @override
  List<Object?> get props => [category, amount];
}
