import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_draft.dart';
import 'package:finance_app_mobile/features/cards/domain/entities/card.dart';
import 'package:finance_app_mobile/features/cards/domain/repositories/card_repository.dart';
import 'package:finance_app_mobile/features/cards/domain/usecases/get_cards_usecase.dart';
import 'package:finance_app_mobile/features/expenses/presentation/widgets/expense_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

class _FakeCardRepository extends Fake implements CardRepository {
  @override
  Future<Either<String, List<CreditCard>>> getCards() async => const Right([]);
}

void main() {
  setUp(() {
    GetIt.instance.registerSingleton<GetCardsUseCase>(
      GetCardsUseCase(_FakeCardRepository()),
    );
  });

  tearDown(() => GetIt.instance.reset());

  Future<AssistantDraft?> openDraft(
    WidgetTester tester,
    AssistantDraft draft,
  ) async {
    AssistantDraft? result;
    var closed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<AssistantDraft>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => ExpenseFormSheet(draft: draft),
                );
                closed = true;
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(closed, isFalse);
    return result;
  }

  testWidgets('rascunho do Timão abre preenchido e revisável', (tester) async {
    await openDraft(
      tester,
      const AssistantDraft(
        description: 'Padaria',
        value: 25.5,
        category: 'FOOD',
        paymentMethod: 'PIX',
        date: '2026-12-15',
      ),
    );

    expect(find.text('Revisar despesa'), findsOneWidget);
    expect(find.text('Usar estes dados'), findsOneWidget);
    expect(find.text('Padaria'), findsOneWidget);
    expect(find.textContaining('25,50'), findsOneWidget);
    // Despesa fixa não faz sentido na revisão.
    expect(find.text('Adicionar despesa fixa'), findsNothing);
  });

  testWidgets('"Usar estes dados" devolve o rascunho editado sem gravar', (
    tester,
  ) async {
    AssistantDraft? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<AssistantDraft>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const ExpenseFormSheet(
                    draft: AssistantDraft(
                      description: 'Padaria',
                      value: 25.5,
                      category: 'FOOD',
                      paymentMethod: 'PIX',
                      date: '2026-12-15',
                    ),
                  ),
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Padaria'),
      'Café',
    );
    await tester.tap(find.text('Usar estes dados'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.description, 'Café');
    expect(result!.value, 25.5);
    expect(result!.category, 'FOOD');
    expect(result!.paymentMethod, 'PIX');
    expect(result!.cardId, isNull);
    expect(result!.date, '2026-12-15');
  });
}
