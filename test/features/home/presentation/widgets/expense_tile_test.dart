import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/home/data/models/expense_model.dart';
import 'package:finance_app_mobile/features/home/domain/entities/expense.dart';
import 'package:finance_app_mobile/features/home/presentation/widgets/expense_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Expense expense) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: ExpenseTile(expense: expense)),
  ),
);

void main() {
  testWidgets('despesa do Open Finance mostra a categoria do Pluggy e a '
      'origem', (tester) async {
    await _pump(
      tester,
      const Expense(
        id: '1',
        description: 'IFOOD',
        value: 42.9,
        category: 'FOOD',
        paymentMethod: 'CREDIT_CARD',
        date: '2026-11-10',
        source: 'OPEN_FINANCE',
        externalCategory: 'Delivery de comida',
      ),
    );

    expect(find.textContaining('Delivery de comida · Crédito'), findsOneWidget);
    expect(find.textContaining('Open Finance'), findsOneWidget);
    expect(find.textContaining('Alimentação'), findsNothing);
  });

  testWidgets('categoria longa: a origem vem antes e não é cortada', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: ExpenseTile(
                expense: const Expense(
                  id: '1',
                  description: 'CANTINA DO HONOFRE',
                  value: 18.89,
                  category: 'FOOD',
                  paymentMethod: 'CREDIT_CARD',
                  date: '2026-11-12',
                  source: 'OPEN_FINANCE',
                  externalCategory: 'Restaurantes, bares e lanchonetes',
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // Sem estouro de layout, e a origem abre a legenda.
    expect(tester.takeException(), isNull);
    expect(
      find.textContaining('Open Finance · Restaurantes, bares e lanchonetes'),
      findsOneWidget,
    );
  });

  testWidgets('despesa manual continua com a categoria do Leme', (
    tester,
  ) async {
    await _pump(
      tester,
      const Expense(
        id: '1',
        description: 'Almoço',
        value: 30,
        category: 'FOOD',
        paymentMethod: 'PIX',
        date: '2026-11-10',
      ),
    );

    expect(find.textContaining('Alimentação · Pix'), findsOneWidget);
    expect(find.textContaining('Open Finance'), findsNothing);
  });

  test('a lista do mês traz a origem e a categoria do Pluggy', () {
    final model = ExpenseModel.fromJson({
      'id': '1',
      'description': 'IFOOD',
      'value': 42.9,
      'category': 'FOOD',
      'paymentMethod': 'CREDIT_CARD',
      'date': '2026-11-10T00:00:00.000Z',
      'source': 'OPEN_FINANCE',
      'externalCategory': 'Delivery de comida',
    });
    final manual = ExpenseModel.fromJson({
      'id': '2',
      'description': 'Almoço',
      'value': 30,
      'category': 'FOOD',
      'paymentMethod': 'PIX',
      'date': '2026-11-10T00:00:00.000Z',
    });

    expect(model.source, 'OPEN_FINANCE');
    expect(model.externalCategory, 'Delivery de comida');
    expect(manual.source, 'MANUAL');
    expect(manual.externalCategory, isNull);
  });
}
