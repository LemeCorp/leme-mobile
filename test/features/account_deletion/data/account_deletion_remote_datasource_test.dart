import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/features/account_deletion/data/datasources/account_deletion_remote_datasource.dart';
import 'package:finance_app_mobile/features/account_deletion/data/models/account_deletion_token_model.dart';
import 'package:finance_app_mobile/features/account_deletion/data/repositories/account_deletion_repository_impl.dart';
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
  late AccountDeletionRepositoryImpl repository;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'user_id': 'user-1'});
    adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
      ..httpClientAdapter = adapter;
    repository = AccountDeletionRepositoryImpl(
      AccountDeletionRemoteDataSource(dio, const FlutterSecureStorage()),
    );
  });

  test('model lê a resposta da API', () {
    final model = AccountDeletionTokenModel.fromJson({
      'token': 'K7QMX2PD',
      'expiresAt': '2026-12-03T12:02:00.000Z',
      'expiresInSeconds': 120,
    });

    final entity = model.toEntity();
    expect(entity.value, 'K7QMX2PD');
    expect(entity.validity, const Duration(seconds: 120));
  });

  test('pede o token em POST /users/{id}/account-deletion/token', () async {
    adapter.body = {
      'token': 'K7QMX2PD',
      'expiresAt': '2026-12-03T12:02:00.000Z',
      'expiresInSeconds': 120,
    };

    final result = await repository.generateToken();

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/users/user-1/account-deletion/token');
    final token = result.getOrElse((_) => throw StateError('esperava Right'));
    expect(token.value, 'K7QMX2PD');
    expect(token.validity.inSeconds, 120);
  });

  test('devolve o code e a mensagem do servidor quando falha', () async {
    adapter
      ..statusCode = 404
      ..body = {'message': 'Usuário não encontrado', 'code': 'USER_NOT_FOUND'};

    final result = await repository.generateToken();

    result.match(
      (failure) {
        expect(failure.message, 'Usuário não encontrado');
        expect(failure.code, 'USER_NOT_FOUND');
        expect(failure.statusCode, 404);
      },
      (_) => fail('esperava Left'),
    );
  });

  test('sem usuário logado nem chama a API', () async {
    FlutterSecureStorage.setMockInitialValues({});

    final result = await repository.generateToken();

    expect(result.isLeft(), isTrue);
    expect(adapter.requests, isEmpty);
  });
}
