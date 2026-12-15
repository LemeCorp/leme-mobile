import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/features/assistant/data/datasources/assistant_remote_datasource.dart';
import 'package:finance_app_mobile/features/assistant/data/repositories/assistant_repository_impl.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_draft.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_failure.dart';
import 'package:finance_app_mobile/features/assistant/domain/entities/assistant_history_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../auth/auth_session_fakes.dart';

/// Responde com um status e um corpo fixos (ou sem rede) e guarda a chamada.
class _StubAdapter implements HttpClientAdapter {
  int? status = 200;
  Object body = <String, dynamic>{};
  final calls = <RequestOptions>[];
  final bodies = <Object?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);
    bodies.add(options.data);
    final code = status;
    if (code == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'sem rede',
      );
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      code,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _StubAdapter adapter;
  late AssistantRepositoryImpl repository;

  setUp(() {
    adapter = _StubAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
      ..httpClientAdapter = adapter;
    repository = AssistantRepositoryImpl(
      AssistantRemoteDataSource(dio, MemoryStorage({'user_id': 'user-1'})),
    );
  });

  const messageBody = {
    'conversationId': 'c-1',
    'reply': 'Registro R\$ 25,50 na Padaria?',
    'pendingAction': {
      'actionId': 'a-1',
      'type': 'create_expense',
      'expiresAt': '2026-12-15T12:30:00.000Z',
      'draft': {
        'description': 'Padaria',
        'value': 25.5,
        'category': 'FOOD',
        'paymentMethod': 'CREDIT_CARD',
        'cardId': 'card-1',
        'installments': 2,
        'date': '2026-12-15',
      },
      'duplicateWarning': {
        'message': 'Parece duplicada',
        'matches': [
          {
            'id': 'e-1',
            'description': 'Padaria',
            'value': 25.5,
            'date': '2026-12-15',
            'source': 'OPEN_FINANCE',
          },
        ],
      },
      'missingFields': <String>[],
    },
    'quota': {'used': 3, 'limit': 30, 'remaining': 27},
  };

  group('mensagens', () {
    test('manda message, history, conversationId e attachments vazio', () async {
      adapter.body = messageBody;

      final result = await repository.sendMessage(
        message: 'Gastei 25,50 na padaria',
        history: const [
          AssistantHistoryEntry(role: 'user', content: 'oi'),
          AssistantHistoryEntry(role: 'assistant', content: 'olá'),
        ],
        conversationId: 'c-0',
      );

      final call = adapter.calls.single;
      expect(call.method, 'POST');
      expect(call.path, '/users/user-1/assistant/messages');
      expect(adapter.bodies.single, {
        'conversationId': 'c-0',
        'message': 'Gastei 25,50 na padaria',
        'history': [
          {'role': 'user', 'content': 'oi'},
          {'role': 'assistant', 'content': 'olá'},
        ],
        'attachments': <Object>[],
      });
      expect(result.isRight(), isTrue);
    });

    test('primeira mensagem não manda conversationId', () async {
      adapter.body = messageBody;

      await repository.sendMessage(message: 'oi', history: const []);

      expect(
        (adapter.bodies.single as Map).containsKey('conversationId'),
        isFalse,
      );
    });

    test('lê resposta, proposta, duplicidade e cota', () async {
      adapter.body = messageBody;

      final reply = (await repository.sendMessage(
        message: 'x',
        history: const [],
      )).getOrElse((_) => throw StateError('falhou'));

      expect(reply.conversationId, 'c-1');
      final action = reply.pendingAction!;
      expect(action.actionId, 'a-1');
      expect(action.draft.value, 25.5);
      expect(action.draft.cardId, 'card-1');
      expect(action.draft.installments, 2);
      expect(action.duplicateWarning!.matches.single.isOpenFinance, isTrue);
      expect(reply.quota!.used, 3);
      expect(reply.quota!.limit, 30);
    });

    test('rascunho incompleto vem com campos nulos e missingFields', () async {
      adapter.body = {
        'conversationId': 'c-1',
        'reply': 'Qual o valor?',
        'pendingAction': {
          'actionId': 'a-2',
          'type': 'create_expense',
          'draft': {'description': 'Mercado'},
          'duplicateWarning': null,
          'missingFields': ['value', 'category'],
        },
        'quota': {'used': 1, 'limit': null, 'remaining': null},
      };

      final reply = (await repository.sendMessage(
        message: 'x',
        history: const [],
      )).getOrElse((_) => throw StateError('falhou'));

      expect(reply.pendingAction!.missingFields, ['value', 'category']);
      expect(reply.pendingAction!.draft.value, isNull);
      expect(reply.pendingAction!.duplicateWarning, isNull);
      expect(reply.quota!.unlimited, isTrue);
    });
  });

  group('erros do contrato', () {
    Future<AssistantFailure> failWith(int status, Map<String, dynamic> body) async {
      adapter
        ..status = status
        ..body = body;
      final result = await repository.sendMessage(
        message: 'x',
        history: const [],
      );
      return result.swap().getOrElse((_) => throw StateError('deu certo'));
    }

    test('QUOTA_EXCEEDED traz usado e limite', () async {
      final failure = await failWith(429, {
        'code': 'QUOTA_EXCEEDED',
        'message': 'cota',
        'used': 30,
        'limit': 30,
      });
      expect(failure.code, AssistantErrorCodes.quotaExceeded);
      expect(failure.used, 30);
      expect(failure.limit, 30);
    });

    test('RATE_LIMITED traz retryAfterSeconds', () async {
      final failure = await failWith(429, {
        'code': 'RATE_LIMITED',
        'message': 'devagar',
        'retryAfterSeconds': 42,
      });
      expect(failure.code, AssistantErrorCodes.rateLimited);
      expect(failure.retryAfterSeconds, 42);
    });

    test('FEATURE_NOT_IN_PLAN', () async {
      final failure = await failWith(403, {
        'code': 'FEATURE_NOT_IN_PLAN',
        'message': 'plano',
      });
      expect(failure.code, AssistantErrorCodes.featureNotInPlan);
    });

    test('ASSISTANT_UNAVAILABLE é indisponível, não offline', () async {
      final failure = await failWith(503, {
        'code': 'ASSISTANT_UNAVAILABLE',
        'message': 'fora',
      });
      expect(failure.isUnavailable, isTrue);
      expect(failure.isOffline, isFalse);
    });

    test('rota ainda inexistente (404 sem code) conta como indisponível', () async {
      adapter
        ..status = 404
        ..body = {'message': 'Not found'};
      final result = await repository.getQuota();
      expect(result.swap().toNullable()!.isUnavailable, isTrue);
    });

    test('sem rede é offline', () async {
      adapter.status = null;
      final result = await repository.sendMessage(
        message: 'x',
        history: const [],
      );
      final failure = result.swap().toNullable()!;
      expect(failure.isOffline, isTrue);
      expect(failure.isUnavailable, isFalse);
    });
  });

  group('confirmar, cancelar e cota', () {
    test('confirm sem edição não manda corpo e devolve a despesa', () async {
      adapter.body = {
        'status': 'confirmed',
        'expense': {
          'id': 'e-9',
          'userId': 'user-1',
          'description': 'Padaria',
          'value': 25.5,
          'category': 'FOOD',
          'paymentMethod': 'PIX',
          'date': '2026-12-15',
          'createdAt': '2026-12-15T10:00:00.000Z',
          'updatedAt': '2026-12-15T10:00:00.000Z',
        },
      };

      final result = await repository.confirmAction('a-1');

      expect(adapter.calls.single.path, '/users/user-1/assistant/actions/a-1/confirm');
      expect(adapter.bodies.single, isNull);
      expect(result.toNullable()!.id, 'e-9');
    });

    test('confirm leva só os campos corrigidos em draft', () async {
      adapter.body = {'status': 'confirmed'};

      final result = await repository.confirmAction(
        'a-1',
        edited: const AssistantDraft(description: 'Padaria Pão', value: 30),
      );

      expect(adapter.bodies.single, {
        'draft': {'description': 'Padaria Pão', 'value': 30.0},
      });
      expect(result.isRight(), isTrue);
    });

    test('INVALID_DRAFT devolve os campos recusados', () async {
      adapter
        ..status = 400
        ..body = {
          'code': 'INVALID_DRAFT',
          'message': 'revise',
          'fields': ['value', 'cardId'],
        };

      final result = await repository.confirmAction('a-1');

      expect(result.swap().toNullable()!.fields, ['value', 'cardId']);
    });

    test('ACTION_EXPIRED e ACTION_NOT_FOUND são "ação perdida"', () async {
      for (final code in ['ACTION_EXPIRED', 'ACTION_NOT_FOUND']) {
        adapter
          ..status = code == 'ACTION_EXPIRED' ? 410 : 404
          ..body = {'code': code, 'message': 'x'};
        final result = await repository.cancelAction('a-1');
        expect(result.swap().toNullable()!.isActionGone, isTrue);
      }
    });

    test('cancel chama a rota de cancelamento', () async {
      adapter.body = {'status': 'cancelled'};

      final result = await repository.cancelAction('a-1');

      expect(adapter.calls.single.path, '/users/user-1/assistant/actions/a-1/cancel');
      expect(result.isRight(), isTrue);
    });

    test('cota lê enabled, used e limit', () async {
      adapter.body = {
        'enabled': true,
        'used': 4,
        'limit': 30,
        'remaining': 26,
        'periodYear': 2026,
        'periodMonth': 12,
      };

      final quota = (await repository.getQuota()).toNullable()!;

      expect(adapter.calls.single.method, 'GET');
      expect(adapter.calls.single.path, '/users/user-1/assistant/quota');
      expect(quota.enabled, isTrue);
      expect(quota.used, 4);
      expect(quota.limit, 30);
      expect(quota.exhausted, isFalse);
    });

    test('cota com enabled falso e sem limite', () async {
      adapter.body = {'enabled': false, 'used': 0, 'limit': null, 'remaining': null};

      final quota = (await repository.getQuota()).toNullable()!;

      expect(quota.enabled, isFalse);
      expect(quota.unlimited, isTrue);
    });
  });
}
