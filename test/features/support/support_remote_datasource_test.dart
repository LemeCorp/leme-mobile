import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/features/support/data/datasources/support_remote_datasource.dart';
import 'package:finance_app_mobile/features/support/data/repositories/support_repository_impl.dart';
import 'package:finance_app_mobile/features/support/domain/entities/support_conversation.dart';
import 'package:finance_app_mobile/features/support/domain/entities/support_message.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Object? body;
  int statusCode = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (statusCode == 204) return ResponseBody.fromString('', 204);
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingAdapter adapter;
  late Dio dio;
  late SupportRemoteDataSource datasource;
  late SupportRepositoryImpl repository;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'user_id': 'user-1'});
    adapter = _RecordingAdapter();
    dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
      ..httpClientAdapter = adapter;
    datasource = SupportRemoteDataSource(dio, const FlutterSecureStorage());
    repository = SupportRepositoryImpl(datasource);
  });

  test('GET /users/:userId/support lê a conversa e as mensagens em ordem', () async {
    adapter.body = {
      'conversation': {
        'id': 'conv-1',
        'status': 'OPEN',
        'lastMessageAt': '2026-12-17T12:00:00.000Z',
        'unreadCount': 1,
        'messages': [
          {
            'id': 'm1',
            'from': 'USER',
            'text': 'Oi',
            'createdAt': '2026-12-17T11:58:00.000Z',
          },
          {
            'id': 'm2',
            'from': 'ADMIN',
            'text': 'Olá!',
            'createdAt': '2026-12-17T12:00:00.000Z',
          },
        ],
      },
    };

    final result = await repository.getConversation();

    expect(result.isRight(), isTrue);
    final conversation = result.getOrElse((_) => null)!;
    expect(conversation.id, 'conv-1');
    expect(conversation.status, SupportConversationStatus.open);
    expect(conversation.unreadCount, 1);
    expect(conversation.messages.map((m) => m.from), [
      SupportSender.user,
      SupportSender.admin,
    ]);
    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.path, '/users/user-1/support');
  });

  test('GET sem conversa devolve null', () async {
    adapter.body = {'conversation': null};

    final result = await repository.getConversation();

    expect(result.isRight(), isTrue);
    expect(result.fold((_) => 'falhou', (conversation) => conversation), isNull);
  });

  test('POST .../support/messages manda o texto e lê a resposta do envio', () async {
    adapter.statusCode = 201;
    adapter.body = {
      'message': {
        'id': 'm3',
        'from': 'USER',
        'text': 'Preciso de ajuda',
        'createdAt': '2026-12-17T12:05:00.000Z',
      },
      'conversation': {'id': 'conv-1', 'status': 'OPEN'},
    };

    final result = await repository.sendMessage('Preciso de ajuda');

    expect(result.isRight(), isTrue);
    final sent = result.getOrElse((_) => throw StateError('falhou'));
    expect(sent.message.id, 'm3');
    expect(sent.message.text, 'Preciso de ajuda');
    expect(sent.conversationId, 'conv-1');
    expect(sent.conversationStatus, SupportConversationStatus.open);
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/users/user-1/support/messages');
    expect(request.data, {'text': 'Preciso de ajuda'});
  });

  test('POST .../support/read aceita 204', () async {
    adapter.statusCode = 204;

    final result = await repository.markRead();

    expect(result.isRight(), isTrue);
    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/users/user-1/support/read');
  });

  test('403 SUPPORT_REQUIRES_PAID_PLAN mantém o código no ApiFailure', () async {
    adapter.statusCode = 403;
    adapter.body = {
      'message': 'O suporte é exclusivo para assinantes',
      'code': 'SUPPORT_REQUIRES_PAID_PLAN',
    };

    final result = await repository.getConversation();

    expect(result.isLeft(), isTrue);
    final failure = result.fold((f) => f, (_) => throw StateError('não falhou'));
    expect(failure.code, 'SUPPORT_REQUIRES_PAID_PLAN');
    expect(failure.statusCode, 403);
    expect(failure.message, 'O suporte é exclusivo para assinantes');
  });

  test('sem user_id no armazenamento devolve falha amigável', () async {
    FlutterSecureStorage.setMockInitialValues({});

    final result = await repository.getConversation();

    expect(result.isLeft(), isTrue);
    expect(adapter.requests, isEmpty);
  });
}
