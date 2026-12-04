import 'package:equatable/equatable.dart';

/// De onde o lançamento veio na lista do mês.
enum ExpenseKind {
  /// Despesa fixa projetada no mês.
  fixed,

  /// Parcela de empréstimo gerada pela API.
  loan,

  /// Sincronizada de uma conta do Open Finance.
  openFinance,

  /// Lançada à mão pelo usuário.
  manual,
}

class Expense extends Equatable {
  final String id;
  final String description;
  final double value;
  final String category;
  final String paymentMethod;
  final String date;
  final String? cardId;
  final int? installments;
  final String type;

  /// `MANUAL` ou `OPEN_FINANCE` (veio da sincronização de uma conta).
  final String source;

  /// Categoria do Pluggy, nas despesas do Open Finance.
  final String? externalCategory;

  const Expense({
    required this.id,
    required this.description,
    required this.value,
    required this.category,
    required this.paymentMethod,
    required this.date,
    this.cardId,
    this.installments,
    this.type = 'EXPENSE',
    this.source = 'MANUAL',
    this.externalCategory,
  });

  bool get isLoanInstallment => type == 'LOAN_INSTALLMENT';

  bool get isFromOpenFinance => source == 'OPEN_FINANCE';

  /// Despesas fixas entram na lista com o id prefixado (ver HomeController).
  bool get isFixed => id.startsWith('fixed_');

  /// Um só tipo por lançamento, na mesma prioridade da etiqueta da lista.
  ExpenseKind get kind {
    if (isFixed) return ExpenseKind.fixed;
    if (isLoanInstallment) return ExpenseKind.loan;
    if (isFromOpenFinance) return ExpenseKind.openFinance;
    return ExpenseKind.manual;
  }

  @override
  List<Object?> get props => [
        id,
        description,
        value,
        category,
        paymentMethod,
        date,
        cardId,
        installments,
        type,
        source,
        externalCategory,
      ];
}
