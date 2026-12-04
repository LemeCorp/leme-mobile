import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/home/domain/entities/expense.dart';
import 'package:finance_app_mobile/features/home/presentation/widgets/filter_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Abre o sheet como na Home e guarda o que ele devolve ao aplicar.
Future<FilterResult? Function()> _open(
  WidgetTester tester, {
  ExpenseKind? selectedKind,
}) async {
  FilterResult? result;
  final now = DateTime.now();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<FilterResult>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => FilterBottomSheet(
                    selectedMonth: now.month,
                    selectedYear: now.year,
                    selectedKind: selectedKind,
                  ),
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return () => result;
}

Future<void> _tapChip(WidgetTester tester, String label) async {
  final chip = find.text(label);
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<void> _apply(WidgetTester tester) async {
  await tester.tap(find.text('Aplicar filtros'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mostra as opções de tipo', (tester) async {
    await _open(tester);

    expect(find.text('Tipo'), findsOneWidget);
    expect(find.text('Fixas'), findsOneWidget);
    expect(find.text('Empréstimos'), findsOneWidget);
    expect(find.text('Open Finance'), findsOneWidget);
    expect(find.text('Avulsas'), findsOneWidget);
  });

  testWidgets('devolve o tipo escolhido ao aplicar', (tester) async {
    final result = await _open(tester);

    await _tapChip(tester, 'Empréstimos');
    await _apply(tester);

    expect(result()?.kind, ExpenseKind.loan);
  });

  testWidgets('tocar de novo no tipo desmarca', (tester) async {
    final result = await _open(tester, selectedKind: ExpenseKind.fixed);

    await _tapChip(tester, 'Fixas');
    await _apply(tester);

    expect(result()?.kind, isNull);
  });

  testWidgets('Limpar tira o tipo', (tester) async {
    final result = await _open(tester, selectedKind: ExpenseKind.fixed);

    await tester.tap(find.text('Limpar'));
    await tester.pumpAndSettle();
    await _apply(tester);

    expect(result()?.kind, isNull);
  });
}
