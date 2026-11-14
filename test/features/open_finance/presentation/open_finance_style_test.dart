import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/widgets/open_finance_style.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  test('razão social no lugar do nome vira o tipo da conta', () {
    final account = fakeAccount(
      id: 'a',
      name: 'Nu Pagamentos S.A. - Instituição de Pagamento',
    );

    expect(account.title, 'Conta corrente');
  });

  test('nome de produto em minúsculas ganha maiúsculas', () {
    final account = fakeAccount(
      id: 'a',
      name: 'ultraviolet-black',
      type: OpenFinanceAccountType.creditCard,
    );

    expect(account.title, 'Ultraviolet Black');
  });

  test('nome comercial e nomes já escritos ficam como vieram', () {
    expect(fakeAccount(id: 'a', marketingName: 'NuConta').title, 'NuConta');
    expect(fakeAccount(id: 'a', name: 'Conta Inter').title, 'Conta Inter');
  });

  test('"Visa" e "Santander" não passam por razão social', () {
    expect(
      fakeAccount(id: 'a', name: 'Santander Free').title,
      'Santander Free',
    );
    expect(fakeAccount(id: 'a', name: 'Visa Infinite').title, 'Visa Infinite');
  });

  test('o subtítulo não repete o tipo quando ele já é o título', () {
    final legalName = fakeAccount(
      id: 'a',
      name: 'Nu Pagamentos S.A. - Instituição de Pagamento',
      number: '05257977-1',
    );
    final named = fakeAccount(id: 'a', name: 'Conta Inter', number: '123-4');
    final card = fakeAccount(
      id: 'a',
      name: 'ultraviolet-black',
      type: OpenFinanceAccountType.creditCard,
      number: '**** 8841',
    );

    expect(legalName.summary, 'Nº 05257977-1');
    expect(named.summary, 'Conta corrente · Nº 123-4');
    expect(card.summary, 'Cartão de crédito · •••• 8841');
  });
}
