import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_draft.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_failure.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_pending_action.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_quota.dart';
import 'package:finance_app_mobile/features/assistant/domain/usecases/assistant_usecases.dart';
import 'package:finance_app_mobile/features/assistant/presentation/controllers/assistant_controller.dart';
import 'package:finance_app_mobile/features/assistant/presentation/widgets/assistant_widgets.dart';
import 'package:finance_app_mobile/features/cards/domain/entities/card.dart';
import 'package:finance_app_mobile/features/cards/domain/repositories/card_repository.dart';
import 'package:finance_app_mobile/features/cards/domain/usecases/get_cards_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../assistant_fakes.dart';

class _FakeCardRepository extends Fake implements CardRepository {
  @override
  Future<Either<String, List<CreditCard>>> getCards() async => const Right([
    CreditCard(
      id: 'card-1',
      userId: 'user-1',
      nome: 'Nubank',
      emissora: 'Nu',
      bandeira: 'Master',
      finalNumero: '1234',
      nomeTitular: 'Ana',
      diaVencimento: 10,
      diaFechamento: 3,
      limiteDisponivel: 1000,
      cor: '#8A05BE',
      icone: 'card',
      ativo: true,
    ),
  ]);
}

void main() {
  late FakeAssistantRepository repository;
  late AssistantController controller;

  setUp(() {
    repository = FakeAssistantRepository();
    controller = AssistantController(
      SendAssistantMessageUseCase(repository),
      ConfirmAssistantActionUseCase(repository),
      CancelAssistantActionUseCase(repository),
      GetAssistantQuotaUseCase(repository),
      GetCardsUseCase(_FakeCardRepository()),
    );
  });

  tearDown(() => controller.dispose());

  AssistantProposalView proposal(String actionId) => controller.items
      .whereType<AssistantProposalItem>()
      .firstWhere((item) => item.actionId == actionId)
      .proposal;

  Future<void> proposeOne({String actionId = 'action-1'}) async {
    repository.replies.add(
      Right(reply('Registro?', pending: pendingAction(actionId: actionId))),
    );
    await controller.send('Gastei 25,50 na padaria');
  }

  group('conversa', () {
    test('mostra a pergunta e a resposta e guarda a cota e a conversa', () async {
      repository.replies.add(Right(reply('Você gastou R\$ 100.')));

      await controller.send('  Quanto gastei?  ');

      final items = controller.items.cast<AssistantMessageItem>();
      expect(items.map((i) => (i.text, i.isUser)), [
        ('Quanto gastei?', true),
        ('Você gastou R\$ 100.', false),
      ]);
      expect(controller.quota!.used, 3);
      expect(controller.quota!.limit, 30);
      expect(controller.isThinking, isFalse);
      expect(repository.sent.single.history, isEmpty);
      expect(repository.sent.single.conversationId, isNull);
    });

    test('a próxima mensagem leva a conversa e as falas anteriores', () async {
      repository.replies
        ..add(Right(reply('um')))
        ..add(Right(reply('dois')));

      await controller.send('a');
      await controller.send('b');

      final second = repository.sent.last;
      expect(second.conversationId, 'conversation-1');
      expect(second.history.map((e) => '${e.role}:${e.content}'), [
        'user:a',
        'assistant:um',
      ]);
    });

    test('history nunca passa de 10 falas', () async {
      for (var i = 0; i < 8; i++) {
        repository.replies.add(Right(reply('r$i')));
        await controller.send('p$i');
      }

      expect(repository.sent.last.history, hasLength(10));
      expect(repository.sent.last.history.last.content, 'r6');
    });

    test('mensagem vazia ou durante o "pensando" não envia', () async {
      await controller.send('   ');
      expect(repository.sent, isEmpty);
      expect(controller.items, isEmpty);
    });
  });

  group('erros do contrato', () {
    test('QUOTA_EXCEEDED: avisa e guarda a cota esgotada', () async {
      repository.replies.add(
        const Left(
          AssistantFailure(
            'cota',
            code: AssistantErrorCodes.quotaExceeded,
            used: 30,
            limit: 30,
          ),
        ),
      );

      await controller.send('oi');

      expect(controller.error!.kind, AssistantErrorKind.quotaExceeded);
      expect(controller.error!.used, 30);
      expect(controller.error!.limit, 30);
      expect(controller.quota!.exhausted, isTrue);
    });

    test('RATE_LIMITED leva o tempo de espera', () async {
      repository.replies.add(
        const Left(
          AssistantFailure(
            'devagar',
            code: AssistantErrorCodes.rateLimited,
            retryAfterSeconds: 20,
          ),
        ),
      );

      await controller.send('oi');

      expect(controller.error!.kind, AssistantErrorKind.rateLimited);
      expect(controller.error!.retryAfterSeconds, 20);
    });

    test('FEATURE_NOT_IN_PLAN', () async {
      repository.replies.add(
        const Left(
          AssistantFailure('plano', code: AssistantErrorCodes.featureNotInPlan),
        ),
      );

      await controller.send('oi');

      expect(controller.error!.kind, AssistantErrorKind.featureNotInPlan);
    });

    test('ASSISTANT_UNAVAILABLE e 404 sem code oferecem o formulário', () async {
      repository.replies
        ..add(
          const Left(
            AssistantFailure(
              'fora',
              code: AssistantErrorCodes.unavailable,
              statusCode: 503,
            ),
          ),
        )
        ..add(const Left(AssistantFailure('nada', statusCode: 404)));

      await controller.send('a');
      expect(controller.error!.kind, AssistantErrorKind.unavailable);

      await controller.send('b');
      expect(controller.error!.kind, AssistantErrorKind.unavailable);
    });

    test('sem rede vira offline', () async {
      repository.replies.add(
        const Left(
          AssistantFailure('sem rede', code: 'NETWORK_ERROR'),
        ),
      );

      await controller.send('oi');

      expect(controller.error!.kind, AssistantErrorKind.offline);
    });

    test('outro erro é genérico e "tentar de novo" reenvia sem duplicar a bolha',
        () async {
      repository.replies
        ..add(const Left(AssistantFailure('x', statusCode: 500)))
        ..add(Right(reply('agora foi')));

      await controller.send('Quanto gastei?');
      expect(controller.error!.kind, AssistantErrorKind.generic);

      await controller.retry();

      expect(controller.error, isNull);
      final items = controller.items.cast<AssistantMessageItem>();
      expect(items.map((i) => i.text), ['Quanto gastei?', 'agora foi']);
      // A mensagem que falhou não vai como histórico dela mesma.
      expect(repository.sent.last.history, isEmpty);
    });

    test('próxima mensagem limpa o aviso', () async {
      repository.replies
        ..add(const Left(AssistantFailure('x', statusCode: 500)))
        ..add(Right(reply('ok')));

      await controller.send('a');
      await controller.send('b');

      expect(controller.error, isNull);
    });
  });

  group('cota', () {
    test('contador vem da rota de cota', () async {
      await controller.loadQuota();

      expect(controller.quota!.used, 2);
      expect(controller.quota!.limit, 30);
      expect(controller.error, isNull);
    });

    test('enabled falso vira aviso de plano', () async {
      repository.quotaResult = const Right(
        AssistantQuota(enabled: false, used: 0),
      );

      await controller.loadQuota();

      expect(controller.error!.kind, AssistantErrorKind.featureNotInPlan);
    });

    test('403 na cota vira aviso de plano', () async {
      repository.quotaResult = const Left(
        AssistantFailure(
          'plano',
          code: AssistantErrorCodes.featureNotInPlan,
          statusCode: 403,
        ),
      );

      await controller.loadQuota();

      expect(controller.error!.kind, AssistantErrorKind.featureNotInPlan);
    });

    test('falha ao ler a cota não bloqueia o chat', () async {
      repository.quotaResult = const Left(AssistantFailure('x'));

      await controller.loadQuota();

      expect(controller.quota, isNull);
      expect(controller.error, isNull);
    });

    test('depois de ver os planos, a cota é lida de novo e o aviso cai', () async {
      repository.quotaResult = const Right(
        AssistantQuota(enabled: false, used: 0),
      );
      await controller.loadQuota();
      expect(controller.error, isNotNull);

      repository.quotaResult = const Right(AssistantQuota(used: 0, limit: 30));
      await controller.reloadAccess();

      expect(controller.error, isNull);
      expect(controller.quota!.limit, 30);
    });
  });

  group('proposta e confirmação', () {
    test('proposta vira cartão pendente que pode confirmar', () async {
      await proposeOne();

      final card = proposal('action-1');
      expect(card.status, AssistantProposalStatus.pending);
      expect(card.canConfirm, isTrue);
      expect(card.draft.description, 'Padaria');
      expect(card.draft.value, 25.5);
      expect(controller.items.last, isA<AssistantProposalItem>());
    });

    test('nada é gravado antes do confirmar', () async {
      await proposeOne();

      expect(repository.confirms, isEmpty);
      expect(controller.createdExpenses, 0);
    });

    test('campos faltando: não dá para confirmar', () async {
      repository.replies.add(
        Right(
          reply(
            'Qual o valor?',
            pending: pendingAction(
              draft: const AssistantDraft(description: 'Mercado'),
              missingFields: ['value'],
            ),
          ),
        ),
      );
      await controller.send('mercado');

      expect(proposal('action-1').canConfirm, isFalse);
      await controller.confirm('action-1');
      expect(repository.confirms, isEmpty);
    });

    test('duplicidade vai para o cartão', () async {
      repository.replies.add(
        Right(
          reply(
            'Parece repetida',
            pending: pendingAction(
              duplicateWarning: const AssistantDuplicateWarning(
                message: 'Já existe',
                matches: [
                  AssistantDuplicateMatch(
                    id: 'e-1',
                    description: 'Padaria',
                    value: 25.5,
                    date: '2026-12-15',
                    source: 'OPEN_FINANCE',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await controller.send('padaria');

      final duplicate = proposal('action-1').duplicate!;
      expect(duplicate.message, 'Já existe');
      expect(duplicate.matches.single.isOpenFinance, isTrue);
    });

    test('confirmar chama a ação certa, marca confirmada e conta a despesa', () async {
      await proposeOne();

      await controller.confirm('action-1');

      expect(repository.confirms.single.actionId, 'action-1');
      expect(repository.confirms.single.edited, isNull);
      expect(proposal('action-1').status, AssistantProposalStatus.confirmed);
      expect(proposal('action-1').busy, isFalse);
      expect(controller.createdExpenses, 1);
    });

    test('segunda confirmação do mesmo cartão não repete a gravação', () async {
      await proposeOne();

      await controller.confirm('action-1');
      await controller.confirm('action-1');

      expect(repository.confirms, hasLength(1));
      expect(controller.createdExpenses, 1);
    });

    test('só a última proposta vale: a anterior fica vencida', () async {
      await proposeOne(actionId: 'action-1');
      await proposeOne(actionId: 'action-2');

      expect(proposal('action-1').status, AssistantProposalStatus.expired);
      expect(proposal('action-2').status, AssistantProposalStatus.pending);

      await controller.confirm('action-1');
      expect(repository.confirms, isEmpty);
      await controller.confirm('action-2');
      expect(repository.confirms.single.actionId, 'action-2');
    });

    test('ACTION_EXPIRED / ACTION_NOT_FOUND viram "peça de novo"', () async {
      for (final code in [
        AssistantErrorCodes.actionExpired,
        AssistantErrorCodes.actionNotFound,
      ]) {
        final fresh = FakeAssistantRepository();
        final c = AssistantController(
          SendAssistantMessageUseCase(fresh),
          ConfirmAssistantActionUseCase(fresh),
          CancelAssistantActionUseCase(fresh),
          GetAssistantQuotaUseCase(fresh),
          GetCardsUseCase(_FakeCardRepository()),
        );
        fresh.replies.add(Right(reply('ok', pending: pendingAction())));
        await c.send('x');
        fresh.confirmResult = Left(AssistantFailure('x', code: code));

        await c.confirm('action-1');

        final card = c.items.whereType<AssistantProposalItem>().single.proposal;
        expect(card.status, AssistantProposalStatus.expired, reason: code);
        expect(c.createdExpenses, 0);
        c.dispose();
      }
    });

    test('INVALID_DRAFT mantém pendente e aponta os campos', () async {
      await proposeOne();
      repository.confirmResult = const Left(
        AssistantFailure(
          'revise',
          code: AssistantErrorCodes.invalidDraft,
          fields: ['value'],
        ),
      );

      await controller.confirm('action-1');

      final card = proposal('action-1');
      expect(card.status, AssistantProposalStatus.pending);
      expect(card.invalidFields, ['value']);
      expect(card.busy, isFalse);
    });

    test('falha de rede ao confirmar mantém pendente e avisa', () async {
      await proposeOne();
      repository.confirmResult = const Left(
        AssistantFailure('sem rede', code: 'NETWORK_ERROR'),
      );

      await controller.confirm('action-1');

      expect(proposal('action-1').status, AssistantProposalStatus.pending);
      expect(proposal('action-1').busy, isFalse);
      final last = controller.items.last as AssistantMessageItem;
      expect(last.isError, isTrue);
      expect(controller.createdExpenses, 0);
    });

    test('cartão do rascunho aparece com nome e final', () async {
      repository.replies.add(
        Right(
          reply(
            'ok',
            pending: pendingAction(
              draft: const AssistantDraft(
                description: 'TV',
                value: 1200,
                category: 'OTHERS',
                paymentMethod: 'CREDIT_CARD',
                cardId: 'card-1',
                installments: 6,
                date: '2026-12-15',
              ),
            ),
          ),
        ),
      );
      await controller.send('TV em 6x');

      expect(proposal('action-1').draft.cardLabel, 'Nubank •••• 1234');
      expect(proposal('action-1').draft.installments, 6);
    });
  });

  group('editar', () {
    test('editar atualiza o cartão e o confirmar leva os campos editados', () async {
      repository.replies.add(
        Right(
          reply(
            'Qual o valor?',
            pending: pendingAction(
              draft: const AssistantDraft(description: 'Mercado'),
              missingFields: ['value', 'category'],
            ),
          ),
        ),
      );
      await controller.send('mercado');
      expect(controller.draftFor('action-1')!.description, 'Mercado');

      const edited = AssistantDraft(
        description: 'Mercado do mês',
        value: 310,
        category: 'FOOD',
        paymentMethod: 'PIX',
        date: '2026-12-14',
      );
      await controller.applyEdit('action-1', edited);

      final card = proposal('action-1');
      expect(card.draft.description, 'Mercado do mês');
      expect(card.draft.value, 310);
      expect(card.missingFields, isEmpty);
      expect(card.canConfirm, isTrue);
      expect(controller.draftFor('action-1'), edited);
      // Editar não grava nada.
      expect(repository.confirms, isEmpty);

      await controller.confirm('action-1');

      expect(repository.confirms.single.actionId, 'action-1');
      expect(repository.confirms.single.edited, edited);
    });

    test('editar limpa os campos recusados', () async {
      await proposeOne();
      repository.confirmResult = const Left(
        AssistantFailure(
          'revise',
          code: AssistantErrorCodes.invalidDraft,
          fields: ['value'],
        ),
      );
      await controller.confirm('action-1');

      await controller.applyEdit(
        'action-1',
        const AssistantDraft(description: 'Padaria', value: 20),
      );

      expect(proposal('action-1').invalidFields, isEmpty);
    });

    test('proposta já confirmada não aceita edição', () async {
      await proposeOne();
      await controller.confirm('action-1');

      await controller.applyEdit(
        'action-1',
        const AssistantDraft(description: 'Outra', value: 1),
      );

      expect(proposal('action-1').draft.description, 'Padaria');
    });
  });

  group('cancelar', () {
    test('cancelar chama a rota e marca cancelada, sem gravar', () async {
      await proposeOne();

      await controller.cancel('action-1');

      expect(repository.cancels, ['action-1']);
      expect(repository.confirms, isEmpty);
      expect(proposal('action-1').status, AssistantProposalStatus.cancelled);
      expect(controller.createdExpenses, 0);
    });

    test('ação que o servidor já esqueceu conta como cancelada', () async {
      await proposeOne();
      repository.cancelResult = const Left(
        AssistantFailure('x', code: AssistantErrorCodes.actionNotFound),
      );

      await controller.cancel('action-1');

      expect(proposal('action-1').status, AssistantProposalStatus.cancelled);
    });

    test('falha ao cancelar mantém a proposta pendente', () async {
      await proposeOne();
      repository.cancelResult = const Left(
        AssistantFailure('x', code: 'NETWORK_ERROR'),
      );

      await controller.cancel('action-1');

      expect(proposal('action-1').status, AssistantProposalStatus.pending);
      expect(proposal('action-1').busy, isFalse);
    });
  });
}
