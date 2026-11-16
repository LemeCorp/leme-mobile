/// Push que chegou com o app aberto.
class PushNotice {
  /// Gastos novos do Open Finance que a API acabou de cadastrar.
  static const openFinanceExpenses = 'OPEN_FINANCE_EXPENSES';

  final String? type;
  final String? title;
  final String? body;

  /// Quantos itens o push anuncia (ex.: gastos novos).
  final int count;

  const PushNotice({this.type, this.title, this.body, this.count = 0});

  bool get isOpenFinanceExpenses => type == openFinanceExpenses;
}
