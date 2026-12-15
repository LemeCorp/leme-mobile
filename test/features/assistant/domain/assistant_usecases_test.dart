import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_failure.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_history_entry.dart';
import 'package:finance_app_mobile/features/assistant/domain/usecases/assistant_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../assistant_fakes.dart';

void main() {
  test('envia só as últimas 10 falas no history', () async {
    final repository = FakeAssistantRepository()..replies.add(Right(reply('ok')));
    final history = [
      for (var i = 0; i < 14; i++)
        AssistantHistoryEntry(
          role: i.isEven ? 'user' : 'assistant',
          content: 'fala $i',
        ),
    ];

    await SendAssistantMessageUseCase(repository)(
      message: 'oi',
      history: history,
      conversationId: 'c1',
    );

    final sent = repository.sent.single;
    expect(sent.history, hasLength(10));
    expect(sent.history.first.content, 'fala 4');
    expect(sent.history.last.content, 'fala 13');
    expect(sent.conversationId, 'c1');
  });

  test('history curto segue inteiro', () async {
    final repository = FakeAssistantRepository()..replies.add(Right(reply('ok')));

    await SendAssistantMessageUseCase(repository)(
      message: 'oi',
      history: const [AssistantHistoryEntry(role: 'user', content: 'a')],
    );

    expect(repository.sent.single.history, hasLength(1));
  });

  test('falha do repositório volta como está', () async {
    final repository = FakeAssistantRepository()
      ..replies.add(
        const Left(AssistantFailure('x', code: AssistantErrorCodes.rateLimited)),
      );

    final result = await SendAssistantMessageUseCase(repository)(
      message: 'oi',
      history: const [],
    );

    expect(result.isLeft(), isTrue);
  });
}
