import 'package:finance_app_mobile/core/formatters/display_formatters.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:finance_app_mobile/features/assistant/presentation/widgets/assistant_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _draft = AssistantExpenseDraftView(
  description: 'Almoço no restaurante',
  value: 35,
  category: 'FOOD',
  paymentMethod: 'PIX',
  date: '2020-03-10',
);

Future<void> _pump(
  WidgetTester tester,
  AssistantProposalView proposal, {
  VoidCallback? onConfirm,
  VoidCallback? onEdit,
  VoidCallback? onCancel,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: AssistantExpenseCard(
            proposal: proposal,
            onConfirm: onConfirm,
            onEdit: onEdit,
            onCancel: onCancel,
          ),
        ),
      ),
    ),
  );
}

void _noop() {}

void main() {
  group('pendente', () {
    testWidgets('mostra valor, descrição, categoria, data e pagamento', (
      tester,
    ) async {
      await _pump(
        tester,
        const AssistantProposalView(draft: _draft),
        onConfirm: _noop,
        onEdit: _noop,
        onCancel: _noop,
      );

      expect(find.text('Confira antes de salvar'), findsOneWidget);
      expect(find.text('Nada é salvo sem a sua confirmação.'), findsOneWidget);
      expect(find.text(formatMoney(35)), findsOneWidget);
      expect(find.text('Almoço no restaurante'), findsOneWidget);
      expect(find.text('Alimentação'), findsOneWidget);
      expect(find.text('10/03/2020'), findsOneWidget);
      expect(find.text('Pix'), findsOneWidget);
      // Fora do crédito não há cartão nem parcelas.
      expect(find.text('Cartão'), findsNothing);
      expect(find.text('Parcelas'), findsNothing);
      expect(find.text('Falta informar'), findsNothing);
    });

    testWidgets('mostra Confirmar, Editar e Cancelar e chama cada callback', (
      tester,
    ) async {
      final calls = <String>[];
      await _pump(
        tester,
        const AssistantProposalView(draft: _draft),
        onConfirm: () => calls.add('confirmar'),
        onEdit: () => calls.add('editar'),
        onCancel: () => calls.add('cancelar'),
      );

      await tester.tap(find.text('Confirmar'));
      await tester.tap(find.text('Editar'));
      await tester.tap(find.text('Cancelar'));

      expect(calls, ['confirmar', 'editar', 'cancelar']);
    });

    testWidgets('crédito mostra cartão e parcelas', (tester) async {
      await _pump(
        tester,
        const AssistantProposalView(
          draft: AssistantExpenseDraftView(
            description: 'Geladeira',
            value: 3000,
            category: 'HOUSING',
            paymentMethod: 'CREDIT_CARD',
            cardLabel: 'Nubank •••• 1234',
            installments: 10,
            date: '2020-03-10',
          ),
        ),
        onConfirm: _noop,
        onEdit: _noop,
        onCancel: _noop,
      );

      expect(find.text('Crédito'), findsOneWidget);
      expect(find.text('Cartão'), findsOneWidget);
      expect(find.text('Nubank •••• 1234'), findsOneWidget);
      expect(find.text('Parcelas'), findsOneWidget);
      expect(find.text('10x'), findsOneWidget);
    });

    testWidgets('crédito em uma parcela vira "À vista"', (tester) async {
      await _pump(
        tester,
        const AssistantProposalView(
          draft: AssistantExpenseDraftView(
            description: 'Livro',
            value: 60,
            category: 'EDUCATION',
            paymentMethod: 'CREDIT_CARD',
            cardLabel: 'Nubank',
            installments: 1,
            date: '2020-03-10',
          ),
        ),
        onConfirm: _noop,
        onEdit: _noop,
      );

      expect(find.text('À vista'), findsOneWidget);
    });

    testWidgets('sem onConfirm não há Confirmar', (tester) async {
      await _pump(
        tester,
        const AssistantProposalView(draft: _draft),
        onEdit: _noop,
        onCancel: _noop,
      );

      expect(find.text('Confirmar'), findsNothing);
      expect(find.text('Editar'), findsOneWidget);
    });

    testWidgets(
      'com dados faltando não há Confirmar e a lista diz o que falta',
      (tester) async {
        await _pump(
          tester,
          const AssistantProposalView(
            draft: AssistantExpenseDraftView(
              description: 'Mercado',
              paymentMethod: 'PIX',
              date: '2020-03-10',
            ),
            missingFields: ['value', 'category'],
          ),
          // Mesmo com o callback, o botão não aparece.
          onConfirm: _noop,
          onEdit: _noop,
          onCancel: _noop,
        );

        expect(find.text('Falta informação'), findsOneWidget);
        expect(find.text('Falta informar: Valor e Categoria'), findsOneWidget);
        expect(find.text('Valor: falta informar'), findsOneWidget);
        expect(
          find.text('Falta informar'),
          findsOneWidget,
        ); // linha da categoria
        expect(find.text('Confirmar'), findsNothing);
        expect(find.text('Editar'), findsOneWidget);
        expect(find.text('Cancelar'), findsOneWidget);
      },
    );

    testWidgets('aviso de duplicidade lista as despesas parecidas', (
      tester,
    ) async {
      await _pump(
        tester,
        const AssistantProposalView(
          draft: _draft,
          duplicate: AssistantDuplicateView(
            message: 'Parece que você já lançou esta despesa.',
            matches: [
              AssistantDuplicateMatchView(
                description: 'Restaurante',
                value: 35,
                date: '2020-03-10',
                isOpenFinance: true,
              ),
              AssistantDuplicateMatchView(
                description: 'Almoço',
                value: 35,
                date: '2020-03-09',
              ),
            ],
          ),
        ),
        onConfirm: _noop,
        onEdit: _noop,
        onCancel: _noop,
      );

      expect(
        find.text('Parece que você já lançou esta despesa.'),
        findsOneWidget,
      );
      expect(
        find.text('Restaurante · ${formatMoney(35)} · 10/03 · Open Finance'),
        findsOneWidget,
      );
      expect(
        find.text('Almoço · ${formatMoney(35)} · 09/03 · Lançamento manual'),
        findsOneWidget,
      );
      // O aviso não esconde a decisão do usuário.
      expect(find.text('Confirmar'), findsOneWidget);
    });

    testWidgets('campos recusados pedem revisão', (tester) async {
      await _pump(
        tester,
        const AssistantProposalView(
          draft: _draft,
          invalidFields: ['value', 'date'],
        ),
        onConfirm: _noop,
        onEdit: _noop,
        onCancel: _noop,
      );

      expect(
        find.text('Revise: Valor e Data. Toque em Editar para corrigir.'),
        findsOneWidget,
      );
      expect(find.text('Confirmar'), findsOneWidget);
    });

    testWidgets('ocupado: Confirmar carrega e nenhum botão responde', (
      tester,
    ) async {
      final calls = <String>[];
      await _pump(
        tester,
        const AssistantProposalView(draft: _draft, busy: true),
        onConfirm: () => calls.add('confirmar'),
        onEdit: () => calls.add('editar'),
        onCancel: () => calls.add('cancelar'),
      );

      expect(find.byType(LemeLoader), findsOneWidget);
      expect(find.text('Confirmar'), findsNothing);

      await tester.tap(find.byType(LemePrimaryButton), warnIfMissed: false);
      await tester.tap(find.text('Editar'), warnIfMissed: false);
      await tester.tap(find.text('Cancelar'), warnIfMissed: false);

      expect(calls, isEmpty);
    });
  });

  group('já decidida', () {
    Future<void> pumpStatus(
      WidgetTester tester,
      AssistantProposalStatus status,
    ) {
      return _pump(
        tester,
        const AssistantProposalView(draft: _draft).copyWith(status: status),
        onConfirm: _noop,
        onEdit: _noop,
        onCancel: _noop,
      );
    }

    void expectNoButtons() {
      expect(find.text('Confirmar'), findsNothing);
      expect(find.text('Editar'), findsNothing);
      expect(find.text('Cancelar'), findsNothing);
    }

    testWidgets('registrada', (tester) async {
      await pumpStatus(tester, AssistantProposalStatus.confirmed);

      expect(find.text('Despesa registrada'), findsOneWidget);
      expect(find.text('Almoço no restaurante'), findsOneWidget);
      expect(find.text(formatMoney(35)), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expectNoButtons();
    });

    testWidgets('cancelada', (tester) async {
      await pumpStatus(tester, AssistantProposalStatus.cancelled);

      expect(find.text('Despesa cancelada'), findsOneWidget);
      expect(find.text('Nada foi salvo.'), findsOneWidget);
      expectNoButtons();
    });

    testWidgets('expirada', (tester) async {
      await pumpStatus(tester, AssistantProposalStatus.expired);

      expect(find.text('Confirmação expirada'), findsOneWidget);
      expect(
        find.text('Peça de novo ao Timão para registrar.'),
        findsOneWidget,
      );
      expectNoButtons();
    });
  });

  group('modelos', () {
    test('canConfirm só vale para pendente e completa', () {
      expect(const AssistantProposalView(draft: _draft).canConfirm, isTrue);
      expect(
        const AssistantProposalView(
          draft: _draft,
          missingFields: ['value'],
        ).canConfirm,
        isFalse,
      );
      expect(
        const AssistantProposalView(
          draft: _draft,
          status: AssistantProposalStatus.expired,
        ).canConfirm,
        isFalse,
      );
    });

    test('nomes dos campos em português', () {
      expect(assistantFieldLabel('paymentMethod'), 'Forma de pagamento');
      expect(assistantFieldList(['value']), 'Valor');
      expect(assistantFieldList(['value', 'date']), 'Valor e Data');
      expect(
        assistantFieldList(['value', 'category', 'date']),
        'Valor, Categoria e Data',
      );
    });

    test('cota: restante, ilimitada e esgotada', () {
      const some = AssistantQuotaView(used: 12, limit: 50);
      expect(some.remaining, 38);
      expect(some.exhausted, isFalse);
      expect(const AssistantQuotaView(used: 50, limit: 50).exhausted, isTrue);
      expect(const AssistantQuotaView(used: 55, limit: 50).remaining, 0);
      expect(const AssistantQuotaView(used: 999).unlimited, isTrue);
      expect(const AssistantQuotaView(used: 999).exhausted, isFalse);
    });
  });
}
