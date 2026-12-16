import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_session.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_webhook_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_account_detail_page.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_accounts_page.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_bank_page.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_login_page.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/widgets/open_finance_bank_card.dart';
import 'package:finance_app_mobile/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../../auth/auth_session_fakes.dart';
import '../../fakes.dart';
import '../../webhook_fakes.dart';

const _session = OpenFinanceSession(clientId: 'meu-client-id');

const _nubankId = '241abc67-8762-401a-80d1-a8d69866616c';

final _nubank = fakeBank(
  itemId: _nubankId,
  name: 'Nubank',
  connectorName: 'MeuPluggy',
  primaryColor: '820ad1',
  accounts: [
    fakeAccount(
      id: 'acc-1',
      itemId: _nubankId,
      name: 'Nu Pagamentos S.A. - Instituição de Pagamento',
      // A API não usa a razão social como nome do produto.
      productName: '',
      number: '05257977-1',
      balance: 0,
    ),
    fakeAccount(
      id: 'acc-2',
      itemId: _nubankId,
      name: 'ultraviolet-black',
      productName: 'Ultraviolet Black',
      type: OpenFinanceAccountType.creditCard,
      number: '**** 4321',
      balance: 9812.56,
      creditData: const OpenFinanceCreditData(
        creditLimit: 20000,
        availableCreditLimit: 10187.44,
        usedCreditLimit: 9812.56,
      ),
    ),
  ],
);

final _inter = fakeBank(
  itemId: 'item-inter',
  name: 'Inter',
  primaryColor: 'ff7a00',
  status: 'OUTDATED',
  accounts: [
    fakeAccount(id: 'acc-3', itemId: 'item-inter', name: 'Conta Inter'),
  ],
);

void main() {
  late FakeOpenFinanceRepository repository;

  setUp(() {
    repository = FakeOpenFinanceRepository(
      pluggyItems: {_nubankId: _nubank, 'item-inter': _inter},
    );
    registerOpenFinance(repository);
    GetIt.instance.registerFactory<OpenFinanceWebhookController>(
      () => OpenFinanceWebhookController(
        FakeOpenFinanceWebhookRepository(),
        FakeBiometrics(),
      ),
    );
  });

  tearDown(() => GetIt.instance.reset());

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(420, 1800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const OpenFinanceAccountsPage(session: _session),
        routes: AppPages.routes,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  final submitButton = find.descendant(
    of: find.byType(LemeSheet),
    matching: find.widgetWithText(ElevatedButton, 'Adicionar banco'),
  );

  Finder bankCard(String name) => find.ancestor(
    of: find.text(name),
    matching: find.byType(OpenFinanceBankCard),
  );

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Adicionar banco vinculado'));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester, String itemId) async {
    await tester.enterText(find.byType(TextFormField), itemId);
    await tester.tap(submitButton);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> addItem(WidgetTester tester, String itemId) async {
    await openSheet(tester);
    await submit(tester, itemId);
  }

  testWidgets('sem bancos vinculados mostra o estado vazio', (tester) async {
    await pumpPage(tester);

    expect(find.text('Nenhum banco vinculado por aqui'), findsOneWidget);
    expect(find.byTooltip('Adicionar banco vinculado'), findsOneWidget);
  });

  testWidgets('o botão de chave abre as credenciais do webhook', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Credenciais do webhook'));
    await tester.pumpAndSettle();

    expect(find.text('Credenciais do webhook'), findsWidgets);
    expect(find.text('Gerar credenciais'), findsOneWidget);
    expect(find.byTooltip('Editar login'), findsOneWidget);
  });

  testWidgets('os bancos guardados carregam sozinhos ao abrir', (tester) async {
    repository.linked.addAll([_nubankId, 'item-inter']);

    await pumpPage(tester);

    expect(find.byType(OpenFinanceBankCard), findsNWidgets(2));
    expect(find.text('Saldo em contas'), findsOneWidget);
    expect(find.text('Bancos vinculados'), findsOneWidget);
  });

  Future<void> openBank(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  testWidgets('o banco aparece como um card simples, com o nome dele', (
    tester,
  ) async {
    await pumpPage(tester);

    await addItem(tester, _nubankId);

    expect(find.byType(OpenFinanceBankCard), findsOneWidget);
    final card = bankCard('Nubank');
    expect(
      find.descendant(of: card, matching: find.textContaining('2 contas ·')),
      findsOneWidget,
    );
    expect(find.text('Conta corrente'), findsNothing);
    expect(find.text('Ultraviolet Black'), findsNothing);
    expect(find.text('Nubank adicionado com 2 contas'), findsOneWidget);
    expect(repository.linked, [_nubankId]);
  });

  testWidgets('tocar no banco abre a página com as duas contas', (
    tester,
  ) async {
    repository.linked.add(_nubankId);
    await pumpPage(tester);

    await openBank(tester, 'Nubank');

    expect(find.byType(OpenFinanceBankPage), findsOneWidget);
    expect(find.textContaining('via MeuPluggy'), findsOneWidget);
    expect(find.text('2 contas'), findsOneWidget);
    expect(find.text('Conta corrente'), findsOneWidget);
    expect(find.text('Nº 05257977-1'), findsOneWidget);
    expect(find.text('Ultraviolet Black'), findsOneWidget);
    expect(find.text('Cartão de crédito · •••• 4321'), findsOneWidget);
    expect(find.text('Saldo em contas'), findsOneWidget);
    expect(find.text('Faturas abertas'), findsOneWidget);
    expect(find.text('49% do limite'), findsOneWidget);
  });

  testWidgets('banco desatualizado mostra o status no card', (tester) async {
    repository.linked.add('item-inter');

    await pumpPage(tester);

    expect(
      find.descendant(
        of: bankCard('Inter'),
        matching: find.text('Desatualizado'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('na página do banco, tocar numa conta abre o detalhe dela', (
    tester,
  ) async {
    repository.linked.add(_nubankId);
    await pumpPage(tester);
    await openBank(tester, 'Nubank');

    await tester.tap(find.text('Ultraviolet Black'));
    await tester.pumpAndSettle();

    final page = tester.widget<OpenFinanceAccountDetailPage>(
      find.byType(OpenFinanceAccountDetailPage),
    );
    expect(page.account.id, 'acc-2');
    expect(page.bank.itemId, _nubankId);
  });

  testWidgets('aceita a URL do Pluggy com ?itemId=', (tester) async {
    await pumpPage(tester);

    await addItem(tester, 'https://api.pluggy.ai/accounts?itemId=$_nubankId');

    expect(find.byType(OpenFinanceBankCard), findsOneWidget);
    expect(repository.linked, [_nubankId]);
  });

  testWidgets('ID desconhecido mostra o erro e mantém a sheet aberta', (
    tester,
  ) async {
    await pumpPage(tester);

    await addItem(tester, 'nao-existe');

    expect(
      find.text('Banco vinculado não encontrado. Confira o ID no Pluggy.'),
      findsOneWidget,
    );
    expect(submitButton, findsOneWidget);
    expect(find.byType(OpenFinanceBankCard), findsNothing);
  });

  testWidgets('não adiciona o mesmo banco duas vezes', (tester) async {
    await pumpPage(tester);
    await addItem(tester, _nubankId);

    await openSheet(tester);
    await tester.enterText(find.byType(TextFormField), ' $_nubankId ');
    await tester.tap(submitButton);
    await tester.pump();

    expect(find.text('Esse banco já está na lista'), findsOneWidget);
    expect(find.byType(OpenFinanceBankCard), findsOneWidget);
  });

  testWidgets('pede o ID antes de adicionar', (tester) async {
    await pumpPage(tester);

    await openSheet(tester);
    await tester.tap(submitButton);
    await tester.pump();

    expect(find.text('Informe o ID do banco vinculado'), findsOneWidget);
  });

  testWidgets('remover pela página do banco tira o banco da lista', (
    tester,
  ) async {
    repository.linked.addAll([_nubankId, 'item-inter']);
    await pumpPage(tester);
    await openBank(tester, 'Nubank');

    await tester.tap(find.byTooltip('Remover banco vinculado'));
    await tester.pumpAndSettle();
    expect(find.text('Remover Nubank?'), findsOneWidget);
    await tester.tap(find.text('Remover'));
    await tester.pumpAndSettle();

    expect(find.byType(OpenFinanceBankPage), findsNothing);
    expect(find.byType(OpenFinanceBankCard), findsOneWidget);
    expect(find.text('Nubank'), findsNothing);
    expect(find.text('Inter'), findsOneWidget);
    expect(find.text('Nubank removido'), findsOneWidget);
    expect(repository.linked, ['item-inter']);
  });

  testWidgets('desistir de remover mantém o banco', (tester) async {
    repository.linked.add(_nubankId);
    await pumpPage(tester);
    await openBank(tester, 'Nubank');

    await tester.tap(find.byTooltip('Remover banco vinculado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(OpenFinanceBankCard), findsOneWidget);
    expect(repository.linked, [_nubankId]);
  });

  testWidgets('erro ao carregar mostra a mensagem e tenta de novo', (
    tester,
  ) async {
    repository
      ..linked.add(_nubankId)
      ..loadFailure = const ApiFailure('O servidor demorou para responder.');
    await pumpPage(tester);

    expect(find.text('O servidor demorou para responder.'), findsOneWidget);

    repository.loadFailure = null;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(OpenFinanceBankCard), findsOneWidget);
  });

  testWidgets('login recusado pelo Pluggy volta para o Client ID e o '
      'Client Secret', (tester) async {
    repository
      ..linked.add(_nubankId)
      ..rejectSession = true;

    await pumpPage(tester);

    expect(find.byType(OpenFinanceAccountsPage), findsNothing);
    expect(find.byType(OpenFinanceLoginPage), findsOneWidget);
    expect(find.text('Client Secret'), findsOneWidget);
    expect(find.text(sessionExpiredFailure.message), findsOneWidget);
  });

  testWidgets('login recusado ao adicionar fecha a sheet e volta para o '
      'login', (tester) async {
    await pumpPage(tester);
    await openSheet(tester);
    repository.rejectSession = true;

    await submit(tester, _nubankId);

    expect(find.byType(LemeSheet), findsNothing);
    expect(find.byType(OpenFinanceAccountsPage), findsNothing);
    expect(find.byType(OpenFinanceLoginPage), findsOneWidget);
    expect(find.text(sessionExpiredFailure.message), findsOneWidget);
  });

  testWidgets('o ícone de editar login abre o login com o Client ID', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Editar login'));
    await tester.pumpAndSettle();

    expect(find.byType(OpenFinanceLoginPage), findsOneWidget);
    expect(find.text('Editar login'), findsOneWidget);
    expect(find.text('meu-client-id'), findsOneWidget);
    expect(find.text('Salvar'), findsOneWidget);
  });

  testWidgets('salvar o login volta e recarrega os bancos', (tester) async {
    repository.linked.add(_nubankId);
    await pumpPage(tester);
    final loadsBefore = repository.loads;

    await tester.tap(find.byTooltip('Editar login'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'segredo-novo');
    await tester.tap(find.text('Salvar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(OpenFinanceLoginPage), findsNothing);
    expect(find.text('Login atualizado'), findsOneWidget);
    expect(repository.authenticated.last.clientSecret, 'segredo-novo');
    expect(repository.loads, loadsBefore + 1);
    expect(find.byType(OpenFinanceBankCard), findsOneWidget);

    await tester.tap(find.byTooltip('Editar login'));
    await tester.pumpAndSettle();

    // O Client Secret fica só na API.
    expect(find.text('meu-client-id'), findsOneWidget);
    expect(find.text('segredo-novo'), findsNothing);
  });

  testWidgets('voltar do editar login mantém o login anterior', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Editar login'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'descartado');
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Login atualizado'), findsNothing);

    await tester.tap(find.byTooltip('Editar login'));
    await tester.pumpAndSettle();

    expect(find.text('meu-client-id'), findsOneWidget);
  });
}
