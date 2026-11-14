import 'package:finance_app_mobile/features/open_finance/data/models/open_finance_account_model.dart';
import 'package:finance_app_mobile/features/open_finance/data/models/open_finance_item_model.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_bank.dart';
import 'package:flutter_test/flutter_test.dart';

OpenFinanceBank _bank(String connector, List<(String, String?)> accounts) {
  final item = OpenFinanceItemModel.fromJson({
    'id': 'item-1',
    'connector': {'name': connector, 'primaryColor': 'ef294b'},
  });
  return item.toEntity([
    for (final (i, (name, subtype)) in accounts.indexed)
      OpenFinanceAccountModel.fromJson({
        'id': 'acc-$i',
        'itemId': 'item-1',
        'type': subtype == 'CREDIT_CARD' ? 'CREDIT' : 'BANK',
        'subtype': subtype,
        'name': name,
        'number': '0000',
        'balance': 0,
      }).toEntity(),
  ]);
}

void main() {
  test('Nubank pelo MeuPluggy vira "Nubank", na cor da marca', () {
    final bank = _bank('MeuPluggy', [
      ('Nu Pagamentos S.A. - Instituição de Pagamento', 'CHECKING_ACCOUNT'),
      ('ultraviolet-black', 'CREDIT_CARD'),
    ]);

    expect(bank.name, 'Nubank');
    expect(bank.connectorName, 'MeuPluggy');
    expect(bank.isViaAggregator, isTrue);
    expect(bank.primaryColor, '820ad1');
  });

  test('o produto do cartão basta para reconhecer o banco', () {
    final bank = _bank('MeuPluggy', [('ultraviolet-black', 'CREDIT_CARD')]);

    expect(bank.name, 'Nubank');
  });

  test('banco fora da lista usa a razão social, sem a cor do MeuPluggy', () {
    final bank = _bank('MeuPluggy', [
      ('Banco Exemplo S.A. - Instituição de Pagamento', 'CHECKING_ACCOUNT'),
    ]);

    expect(bank.name, 'Banco Exemplo');
    expect(bank.primaryColor, isNull);
  });

  test('sem pista nas contas, fica o nome do conector', () {
    final bank = _bank('MeuPluggy', [('Conta', 'CHECKING_ACCOUNT')]);

    expect(bank.name, 'MeuPluggy');
    expect(bank.isViaAggregator, isFalse);
  });

  test('conector direto do banco mantém o nome e a cor do Pluggy', () {
    final bank = _bank('Itaú Personnalité', [
      ('Itaú Unibanco S.A.', 'CHECKING_ACCOUNT'),
    ]);

    expect(bank.name, 'Itaú Personnalité');
    expect(bank.primaryColor, 'ef294b');
  });
}
