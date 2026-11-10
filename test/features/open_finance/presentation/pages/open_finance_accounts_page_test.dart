import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_accounts_page.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/widgets/open_finance_account_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpPage(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(420, 1500)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.dark, home: const OpenFinanceAccountsPage()),
  );
  await tester.pumpAndSettle();
}

final _submitButton = find.widgetWithText(ElevatedButton, 'Adicionar conta');

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Adicionar conta'));
  await tester.pumpAndSettle();
}

Future<void> _addAccount(WidgetTester tester, String id) async {
  await _openSheet(tester);
  await tester.enterText(find.byType(TextFormField), id);
  await tester.tap(_submitButton);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sem contas mostra o estado vazio e o botão +', (tester) async {
    await _pumpPage(tester);

    expect(find.text('Nenhuma conta por aqui'), findsOneWidget);
    expect(find.byTooltip('Adicionar conta'), findsOneWidget);
  });

  testWidgets('o + abre a sheet com o campo ID da conta', (tester) async {
    await _pumpPage(tester);

    await _openSheet(tester);

    expect(find.text('ID da conta'), findsOneWidget);
    expect(_submitButton, findsOneWidget);
  });

  testWidgets('adicionar uma conta mostra o card do Nubank', (tester) async {
    await _pumpPage(tester);

    await _addAccount(tester, 'conta-1');

    expect(find.byType(OpenFinanceAccountCard), findsOneWidget);
    expect(find.text('Nubank'), findsOneWidget);
    expect(find.text('Conta corrente'), findsOneWidget);
    expect(find.text('Saldo disponível'), findsOneWidget);
    expect(find.text('ID conta-1'), findsOneWidget);
    expect(find.text('Conta Nubank adicionada'), findsOneWidget);
    expect(find.text('Nenhuma conta por aqui'), findsNothing);
  });

  testWidgets('cada ID vira um card próprio', (tester) async {
    await _pumpPage(tester);

    await _addAccount(tester, 'conta-1');
    await _addAccount(tester, 'conta-2');

    expect(find.byType(OpenFinanceAccountCard), findsNWidgets(2));
    expect(find.text('ID conta-1'), findsOneWidget);
    expect(find.text('ID conta-2'), findsOneWidget);
  });

  testWidgets('não adiciona a mesma conta duas vezes', (tester) async {
    await _pumpPage(tester);

    await _addAccount(tester, 'conta-1');
    await _openSheet(tester);
    await tester.enterText(find.byType(TextFormField), ' conta-1 ');
    await tester.tap(_submitButton);
    await tester.pump();

    expect(find.text('Essa conta já foi adicionada'), findsOneWidget);
    expect(find.byType(OpenFinanceAccountCard), findsOneWidget);
  });

  testWidgets('pede o ID antes de adicionar', (tester) async {
    await _pumpPage(tester);

    await _openSheet(tester);
    await tester.tap(_submitButton);
    await tester.pump();

    expect(find.text('Informe o ID da conta'), findsOneWidget);
  });
}
