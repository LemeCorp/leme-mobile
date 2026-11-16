import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/widgets/open_finance_style.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  // O nome do produto vem pronto da API (vazio na razão social).
  test('sem nome de produto (razão social), o título é o tipo da conta', () {
    final account = fakeAccount(
      id: 'a',
      name: 'Nu Pagamentos S.A. - Instituição de Pagamento',
      productName: '',
    );

    expect(account.title, 'Conta corrente');
  });

  test('com nome de produto, o título é ele', () {
    final account = fakeAccount(
      id: 'a',
      name: 'ultraviolet-black',
      productName: 'Ultraviolet Black',
      type: OpenFinanceAccountType.creditCard,
    );

    expect(account.title, 'Ultraviolet Black');
    expect(fakeAccount(id: 'a', marketingName: 'NuConta').title, 'NuConta');
  });

  test('o subtítulo não repete o tipo quando ele já é o título', () {
    final legalName = fakeAccount(
      id: 'a',
      name: 'Nu Pagamentos S.A. - Instituição de Pagamento',
      productName: '',
      number: '05257977-1',
    );
    final named = fakeAccount(id: 'a', name: 'Conta Inter', number: '123-4');
    final card = fakeAccount(
      id: 'a',
      name: 'ultraviolet-black',
      productName: 'Ultraviolet Black',
      type: OpenFinanceAccountType.creditCard,
      number: '**** 8841',
    );

    expect(legalName.summary, 'Nº 05257977-1');
    expect(named.summary, 'Conta corrente · Nº 123-4');
    expect(card.summary, 'Cartão de crédito · •••• 8841');
  });
}
