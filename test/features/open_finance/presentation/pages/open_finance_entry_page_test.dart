import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_credentials.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_accounts_page.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_login_page.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/widgets/open_finance_bank_card.dart';
import 'package:finance_app_mobile/routes/app_pages.dart';
import 'package:finance_app_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../fakes.dart';

const _credentials = OpenFinanceCredentials(
  clientId: 'meu-client-id',
  clientSecret: 'meu-segredo',
);

final _nubank = fakeBank(
  itemId: 'item-nu',
  name: 'Nubank',
  accounts: [fakeAccount(id: 'acc-1', itemId: 'item-nu', name: 'NuConta')],
);

void main() {
  late FakeOpenFinanceRepository repository;

  setUp(() {
    repository = FakeOpenFinanceRepository(
      pluggyItems: {'item-nu': _nubank},
      linked: ['item-nu'],
    );
    registerOpenFinance(repository);
  });

  tearDown(() => GetIt.instance.reset());

  /// Abre o Open Finance como as Configurações abrem: pela rota, sem
  /// argumentos.
  Future<void> openOpenFinance(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(420, 1500)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: AppTheme.dark,
        routes: AppPages.routes,
        initialRoute: AppRoutes.openFinance,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets('com login guardado, pula o login e abre as contas', (
    tester,
  ) async {
    repository.session = _credentials;

    await openOpenFinance(tester);

    expect(find.byType(OpenFinanceLoginPage), findsNothing);
    expect(find.text('Client Secret'), findsNothing);
    final page = tester.widget<OpenFinanceAccountsPage>(
      find.byType(OpenFinanceAccountsPage),
    );
    expect(page.credentials.clientId, 'meu-client-id');
    expect(find.byType(OpenFinanceBankCard), findsOneWidget);
    expect(repository.authenticated, isEmpty);
  });

  testWidgets('sem login guardado, pede o Client ID e o Client Secret', (
    tester,
  ) async {
    await openOpenFinance(tester);

    expect(find.byType(OpenFinanceLoginPage), findsOneWidget);
    expect(find.text('Client ID'), findsOneWidget);
    expect(find.text('Client Secret'), findsOneWidget);
    expect(find.byType(OpenFinanceAccountsPage), findsNothing);
  });

  testWidgets('depois de entrar uma vez, as próximas aberturas pulam o '
      'login e trazem os bancos guardados', (tester) async {
    await openOpenFinance(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'meu-client-id');
    await tester.enterText(find.byType(TextFormField).at(1), 'meu-segredo');
    await tester.tap(find.text('Entrar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(OpenFinanceBankCard), findsOneWidget);

    await openOpenFinance(tester);

    expect(find.byType(OpenFinanceLoginPage), findsNothing);
    expect(find.byType(OpenFinanceBankCard), findsOneWidget);
    expect(find.text('Nubank'), findsOneWidget);
    expect(repository.authenticated, hasLength(1));
  });
}
