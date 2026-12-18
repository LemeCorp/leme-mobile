import 'dart:async';

import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/support/domain/entities/support_conversation.dart';
import 'package:finance_app_mobile/features/support/domain/entities/support_message.dart';
import 'package:finance_app_mobile/features/support/domain/entities/support_send_result.dart';
import 'package:finance_app_mobile/features/support/domain/repositories/support_repository.dart';
import 'package:finance_app_mobile/features/support/domain/usecases/support_usecases.dart';
import 'package:finance_app_mobile/features/support/presentation/controllers/support_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class FakeSupportRepository implements SupportRepository {
  Either<ApiFailure, SupportConversation?> conversationResult = const Right(null);
  final List<Either<ApiFailure, SupportSendResult>> sendResults = [];
  Either<ApiFailure, void> readResult = const Right(null);

  Completer<Either<ApiFailure, SupportConversation?>>? nextConversation;
  Completer<Either<ApiFailure, SupportSendResult>>? nextSend;

  int getCalls = 0;
  int sendCalls = 0;
  int readCalls = 0;
  final List<String> sentTexts = [];

  @override
  Future<Either<ApiFailure, SupportConversation?>> getConversation() async {
    getCalls++;
    final pending = nextConversation;
    if (pending != null) {
      nextConversation = null;
      return pending.future;
    }
    return conversationResult;
  }

  @override
  Future<Either<ApiFailure, SupportSendResult>> sendMessage(String text) async {
    sendCalls++;
    sentTexts.add(text);
    final pending = nextSend;
    if (pending != null) {
      nextSend = null;
      return pending.future;
    }
    if (sendResults.isNotEmpty) return sendResults.removeAt(0);
    return Right(
      SupportSendResult(
        message: message('sent-$sendCalls', SupportSender.user, text),
        conversationId: 'conv-1',
        conversationStatus: SupportConversationStatus.open,
      ),
    );
  }

  @override
  Future<Either<ApiFailure, void>> markRead() async {
    readCalls++;
    return readResult;
  }
}

SupportMessage message(
  String id,
  SupportSender from,
  String text, {
  DateTime? at,
}) {
  return SupportMessage(
    id: id,
    from: from,
    text: text,
    createdAt: at ?? DateTime(2026, 12, 17, 10, 30),
  );
}

SupportConversation conversation({
  String id = 'conv-1',
  SupportConversationStatus status = SupportConversationStatus.open,
  int unreadCount = 0,
  List<SupportMessage>? messages,
}) {
  final list = messages ?? const <SupportMessage>[];
  return SupportConversation(
    id: id,
    status: status,
    lastMessageAt: list.isEmpty ? null : list.last.createdAt,
    unreadCount: unreadCount,
    messages: list,
  );
}

SupportController buildController(
  FakeSupportRepository repository, {
  Duration pollInterval = SupportController.defaultPollInterval,
}) {
  return SupportController(
    GetSupportConversationUseCase(repository),
    SendSupportMessageUseCase(repository),
    MarkSupportReadUseCase(repository),
    pollInterval: pollInterval,
  );
}

void main() {
  late FakeSupportRepository repository;
  late SupportController controller;

  setUp(() {
    repository = FakeSupportRepository();
    controller = buildController(repository);
  });

  tearDown(() {
    controller.stopPolling();
    controller.dispose();
  });

  group('load', () {
    test('sem conversa ainda: fica pronto e vazio', () async {
      final ok = await controller.load();

      expect(ok, isTrue);
      expect(controller.status, SupportStatus.ready);
      expect(controller.conversation, isNull);
      expect(controller.messages, isEmpty);
      expect(controller.isEmpty, isTrue);
      expect(controller.requiresPaidPlan, isFalse);
      expect(repository.getCalls, 1);
    });

    test('passa por loading enquanto busca a conversa', () async {
      final pending = Completer<Either<ApiFailure, SupportConversation?>>();
      repository.nextConversation = pending;

      final future = controller.load();
      expect(controller.status, SupportStatus.loading);

      pending.complete(Right(conversation()));
      await future;
      expect(controller.status, SupportStatus.ready);
    });

    test('conversa com respostas não lidas zera o contador ao ler', () async {
      repository.conversationResult = Right(
        conversation(
          unreadCount: 2,
          messages: [
            message('m1', SupportSender.user, 'Oi'),
            message('m2', SupportSender.admin, 'Olá!'),
          ],
        ),
      );

      await controller.load();
      await Future<void>.delayed(Duration.zero);

      expect(controller.messages.length, 2);
      expect(controller.conversation?.unreadCount, 0);
      expect(repository.readCalls, 1);
    });

    test('plano gratuito (403) vira estado bloqueado', () async {
      repository.conversationResult = const Left(
        ApiFailure('Chat exclusivo dos planos pagos', code: 'SUPPORT_REQUIRES_PAID_PLAN', statusCode: 403),
      );

      final ok = await controller.load();

      expect(ok, isTrue);
      expect(controller.status, SupportStatus.ready);
      expect(controller.requiresPaidPlan, isTrue);
      expect(controller.conversation, isNull);
      expect(repository.readCalls, 0);
    });

    test('erro inicial fica em error com a mensagem e Tentar de novo recupera', () async {
      repository.conversationResult = const Left(
        ApiFailure('O servidor demorou para responder.'),
      );

      final first = await controller.load();
      expect(first, isFalse);
      expect(controller.status, SupportStatus.error);
      expect(controller.errorMessage, 'O servidor demorou para responder.');

      repository.conversationResult = Right(
        conversation(messages: [message('m1', SupportSender.user, 'Oi')]),
      );
      final retry = await controller.load();

      expect(retry, isTrue);
      expect(controller.status, SupportStatus.ready);
      expect(controller.errorMessage, isNull);
      expect(controller.messages.single.text, 'Oi');
    });

    test('falha no refresh mantém a conversa na tela', () async {
      repository.conversationResult = Right(
        conversation(messages: [message('m1', SupportSender.user, 'Oi')]),
      );
      await controller.load();

      repository.conversationResult = const Left(
        ApiFailure('Sem conexão'),
      );
      final ok = await controller.refresh();

      expect(ok, isFalse);
      expect(controller.status, SupportStatus.ready);
      expect(controller.messages.single.text, 'Oi');
    });
  });

  group('send', () {
    test('cria a conversa quando ainda não existia', () async {
      repository.sendResults.add(
        Right(
          SupportSendResult(
            message: message('m1', SupportSender.user, 'Preciso de ajuda'),
            conversationId: 'conv-nova',
            conversationStatus: SupportConversationStatus.open,
          ),
        ),
      );

      final ok = await controller.send('  Preciso de ajuda  ');

      expect(ok, isTrue);
      expect(repository.sentTexts.single, 'Preciso de ajuda');
      expect(controller.status, SupportStatus.ready);
      expect(controller.conversation?.id, 'conv-nova');
      expect(controller.messages.single.text, 'Preciso de ajuda');
      expect(controller.sending, isFalse);
    });

    test('anexa a mensagem à conversa existente e reabre se estava encerrada', () async {
      repository.conversationResult = Right(
        conversation(
          status: SupportConversationStatus.closed,
          messages: [message('m1', SupportSender.admin, 'Encerrado')],
        ),
      );
      await controller.load();

      final ok = await controller.send('Voltei');

      expect(ok, isTrue);
      expect(controller.isClosed, isFalse);
      expect(controller.messages.map((m) => m.text), ['Encerrado', 'Voltei']);
      expect(controller.messages.last.isFromUser, isTrue);
    });

    test('não envia duas vezes enquanto o primeiro envio está em andamento', () async {
      final pending = Completer<Either<ApiFailure, SupportSendResult>>();
      repository.nextSend = pending;

      final first = controller.send('Oi');
      expect(controller.sending, isTrue);
      final second = await controller.send('Oi de novo');

      expect(second, isFalse);
      expect(repository.sendCalls, 1);

      pending.complete(
        Right(
          SupportSendResult(
            message: message('m1', SupportSender.user, 'Oi'),
            conversationId: 'conv-1',
            conversationStatus: SupportConversationStatus.open,
          ),
        ),
      );
      expect(await first, isTrue);
      expect(controller.sending, isFalse);
      expect(controller.messages.length, 1);
    });

    test('recusa texto vazio ou acima de 2000 sem chamar o backend', () async {
      expect(await controller.send('   '), isFalse);
      expect(controller.sendError, 'Escreva uma mensagem antes de enviar.');

      final long = 'a' * (SupportController.maxMessageLength + 1);
      expect(await controller.send(long), isFalse);
      expect(controller.sendError, contains('2000'));
      expect(repository.sendCalls, 0);
    });

    test('erro no envio guarda a mensagem de erro e mantém a conversa', () async {
      repository.conversationResult = Right(
        conversation(messages: [message('m1', SupportSender.user, 'Oi')]),
      );
      await controller.load();
      repository.sendResults.add(
        const Left(ApiFailure('Não foi possível enviar sua mensagem')),
      );

      final ok = await controller.send('Nova');

      expect(ok, isFalse);
      expect(controller.sending, isFalse);
      expect(controller.sendError, 'Não foi possível enviar sua mensagem');
      expect(controller.messages.length, 1);

      controller.clearSendError();
      expect(controller.sendError, isNull);
    });

    test('403 no envio bloqueia a tela', () async {
      repository.sendResults.add(
        const Left(
          ApiFailure('Chat exclusivo dos planos pagos', code: 'SUPPORT_REQUIRES_PAID_PLAN', statusCode: 403),
        ),
      );

      final ok = await controller.send('Oi');

      expect(ok, isFalse);
      expect(controller.requiresPaidPlan, isTrue);
      expect(controller.conversation, isNull);
    });

    test('leitura em andamento não sobrescreve a mensagem recém-enviada', () async {
      repository.conversationResult = Right(
        conversation(messages: [message('m1', SupportSender.user, 'Primeira')]),
      );
      await controller.load();

      final stale = Completer<Either<ApiFailure, SupportConversation?>>();
      repository.nextConversation = stale;
      final refreshing = controller.refresh();

      final sent = await controller.send('Segunda');
      expect(sent, isTrue);

      stale.complete(
        Right(
          conversation(messages: [message('m1', SupportSender.user, 'Primeira')]),
        ),
      );
      await refreshing;

      expect(controller.messages.map((m) => m.text), ['Primeira', 'Segunda']);
    });
  });

  group('polling e sessão', () {
    test('busca respostas novas, anexa e marca como lidas', () async {
      controller.stopPolling();
      controller.dispose();
      controller = buildController(
        repository,
        pollInterval: const Duration(milliseconds: 15),
      );
      repository.conversationResult = Right(
        conversation(messages: [message('m1', SupportSender.user, 'Oi')]),
      );
      await controller.load();

      repository.conversationResult = Right(
        conversation(
          unreadCount: 1,
          messages: [
            message('m1', SupportSender.user, 'Oi'),
            message('m2', SupportSender.admin, 'Olá, como posso ajudar?'),
          ],
        ),
      );
      controller.startPolling();
      await Future<void>.delayed(const Duration(milliseconds: 90));
      controller.stopPolling();
      await Future<void>.delayed(Duration.zero);

      expect(controller.messages.map((m) => m.text), [
        'Oi',
        'Olá, como posso ajudar?',
      ]);
      expect(controller.conversation?.unreadCount, 0);
      expect(repository.readCalls, greaterThanOrEqualTo(1));
    });

    test('reset (logout/troca de usuário) limpa o estado e para o polling', () async {
      controller.stopPolling();
      controller.dispose();
      controller = buildController(
        repository,
        pollInterval: const Duration(milliseconds: 10),
      );
      repository.conversationResult = Right(
        conversation(
          unreadCount: 1,
          messages: [message('m1', SupportSender.admin, 'Oi')],
        ),
      );
      await controller.load();
      controller.startPolling();
      await Future<void>.delayed(const Duration(milliseconds: 25));
      final callsBefore = repository.getCalls;

      controller.reset();
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(repository.getCalls, callsBefore);
      expect(controller.status, SupportStatus.idle);
      expect(controller.conversation, isNull);
      expect(controller.requiresPaidPlan, isFalse);
      expect(controller.sending, isFalse);
      expect(controller.polling, isFalse);
    });

    test('resposta atrasada de um usuário anterior é descartada após reset', () async {
      final pending = Completer<Either<ApiFailure, SupportConversation?>>();
      repository.nextConversation = pending;

      final loading = controller.load();
      controller.reset();
      pending.complete(
        Right(conversation(messages: [message('m1', SupportSender.user, 'Antiga')])),
      );
      await loading;

      expect(controller.status, SupportStatus.idle);
      expect(controller.conversation, isNull);
    });
  });
}
