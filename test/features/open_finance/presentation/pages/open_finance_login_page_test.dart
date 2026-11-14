import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_credentials.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_accounts_page.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_login_page.dart';
import 'package:finance_app_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../fakes.dart';

final _clientId = find.byType(TextFormField).at(0);
final _clientSecret = find.byType(TextFormField).at(1);

EditableText _editable(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );

void main() {
  late FakeOpenFinanceRepository repository;

  setUp(() {
    repository = FakeOpenFinanceRepository();
    registerOpenFinance(repository);
  });

  tearDown(() => GetIt.instance.reset());

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const OpenFinanceLoginPage(),
        routes: {
          AppRoutes.openFinanceAccounts: (context) => OpenFinanceAccountsPage(
            credentials:
                ModalRoute.of(context)!.settings.arguments!
                    as OpenFinanceCredentials,
          ),
        },
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillAndEnter(WidgetTester tester) async {
    await tester.enterText(_clientId, 'meu-client-id');
    await tester.enterText(_clientSecret, 'meu-segredo');
    await tester.tap(find.text('Entrar'));
    await tester.pump();
  }

  testWidgets('pede Client ID e Client Secret antes de entrar', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.text('Client ID é obrigatório'), findsOneWidget);
    expect(find.text('Client Secret é obrigatório'), findsOneWidget);
    expect(repository.authenticated, isEmpty);
  });

  testWidgets('entra no Pluggy e abre a tela de contas', (tester) async {
    await pumpPage(tester);

    await fillAndEnter(tester);

    expect(find.bySemanticsLabel('Entrar, carregando'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(OpenFinanceAccountsPage), findsOneWidget);
    expect(find.byType(OpenFinanceLoginPage), findsNothing);

    final sent = repository.authenticated.single;
    expect(sent.clientId, 'meu-client-id');
    expect(sent.clientSecret, 'meu-segredo');
    final credentials = tester
        .widget<OpenFinanceAccountsPage>(find.byType(OpenFinanceAccountsPage))
        .credentials;
    expect(credentials.clientId, 'meu-client-id');
  });

  testWidgets('credenciais recusadas mostram o erro e ficam na tela', (
    tester,
  ) async {
    repository.authFailure = const ApiFailure(
      'Client ID ou Client Secret inválidos.',
      statusCode: 401,
    );
    await pumpPage(tester);

    await fillAndEnter(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Client ID ou Client Secret inválidos.'), findsOneWidget);
    expect(find.byType(OpenFinanceLoginPage), findsOneWidget);
    expect(find.byType(OpenFinanceAccountsPage), findsNothing);
  });

  testWidgets('Client Secret começa oculto e pode ser revelado', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(_editable(tester, _clientSecret).obscureText, isTrue);

    await tester.tap(find.byTooltip('Mostrar Client Secret'));
    await tester.pump();

    expect(_editable(tester, _clientSecret).obscureText, isFalse);
    expect(find.byTooltip('Ocultar Client Secret'), findsOneWidget);
  });

  testWidgets('editando, abre preenchido e devolve o login novo ao salvar', (
    tester,
  ) async {
    OpenFinanceCredentials? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.push<OpenFinanceCredentials>(
                context,
                MaterialPageRoute(
                  builder: (_) => const OpenFinanceLoginPage(
                    initialCredentials: OpenFinanceCredentials(
                      clientId: 'id-antigo',
                      clientSecret: 'segredo-antigo',
                    ),
                  ),
                ),
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Editar login'), findsOneWidget);
    expect(find.text('Entrar'), findsNothing);
    expect(_editable(tester, _clientId).controller.text, 'id-antigo');
    expect(_editable(tester, _clientSecret).controller.text, 'segredo-antigo');

    await tester.enterText(_clientSecret, 'segredo-novo');
    await tester.tap(find.text('Salvar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(OpenFinanceLoginPage), findsNothing);
    expect(result?.clientId, 'id-antigo');
    expect(result?.clientSecret, 'segredo-novo');
  });
}
