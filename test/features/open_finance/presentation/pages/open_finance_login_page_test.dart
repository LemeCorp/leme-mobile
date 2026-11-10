import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_accounts_page.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_login_page.dart';
import 'package:finance_app_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpPage(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: const OpenFinanceLoginPage(),
      routes: {
        AppRoutes.openFinanceAccounts: (_) => const OpenFinanceAccountsPage(),
      },
    ),
  );
  await tester.pumpAndSettle();
}

final _clientId = find.byType(TextFormField).at(0);
final _clientSecret = find.byType(TextFormField).at(1);

EditableText _editable(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );

void main() {
  testWidgets('pede Client ID e Client Secret antes de entrar', (tester) async {
    await _pumpPage(tester);

    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.text('Client ID é obrigatório'), findsOneWidget);
    expect(find.text('Client Secret é obrigatório'), findsOneWidget);
    expect(find.byType(OpenFinanceAccountsPage), findsNothing);
  });

  testWidgets('com as credenciais, entra e abre a tela de contas',
      (tester) async {
    await _pumpPage(tester);

    await tester.enterText(_clientId, 'meu-client-id');
    await tester.enterText(_clientSecret, 'meu-segredo');
    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.bySemanticsLabel('Entrar, carregando'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(OpenFinanceAccountsPage), findsOneWidget);
    expect(find.byType(OpenFinanceLoginPage), findsNothing);
  });

  testWidgets('Client Secret começa oculto e pode ser revelado',
      (tester) async {
    await _pumpPage(tester);

    expect(_editable(tester, _clientSecret).obscureText, isTrue);

    await tester.tap(find.byTooltip('Mostrar Client Secret'));
    await tester.pump();

    expect(_editable(tester, _clientSecret).obscureText, isFalse);
    expect(find.byTooltip('Ocultar Client Secret'), findsOneWidget);
  });
}
