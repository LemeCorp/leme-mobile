/// Despesa vinda de fora do app (uma transação do Open Finance), com o id
/// da transação de origem: a API nunca a importa duas vezes.
class ExternalExpense {
  /// Id da transação no Pluggy.
  final String externalId;
  final String description;
  final double value;

  /// Uma das categorias do Leme (`FOOD`, `TRANSPORT`…), para o planejamento
  /// e os relatórios.
  final String category;
  final String paymentMethod;
  final DateTime date;
  final String? cardId;
  final int? installments;

  /// Categoria do Pluggy, mostrada na lista de despesas.
  final String? externalCategoryId;
  final String? externalCategory;

  const ExternalExpense({
    required this.externalId,
    required this.description,
    required this.value,
    required this.category,
    required this.paymentMethod,
    required this.date,
    this.cardId,
    this.installments,
    this.externalCategoryId,
    this.externalCategory,
  });

  ExternalExpense withCard(String cardId) => ExternalExpense(
    externalId: externalId,
    description: description,
    value: value,
    category: category,
    paymentMethod: paymentMethod,
    date: date,
    cardId: cardId,
    installments: installments,
    externalCategoryId: externalCategoryId,
    externalCategory: externalCategory,
  );
}

/// Quantas despesas entraram, quantas já importadas foram corrigidas (data
/// ou descrição mudou) e quantas já estavam em dia.
class ExpenseImportResult {
  final int created;
  final int updated;
  final int skipped;

  const ExpenseImportResult({
    required this.created,
    required this.skipped,
    this.updated = 0,
  });

  /// Despesas novas ou corrigidas: o que muda a lista do mês.
  int get changed => created + updated;
}
