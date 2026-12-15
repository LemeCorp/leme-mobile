import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/features/reports/data/datasources/reports_remote_datasource.dart';
import 'package:finance_app_mobile/features/reports/data/repositories/reports_repository_impl.dart';
import 'package:finance_app_mobile/features/reports/domain/repositories/reports_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../auth/auth_session_fakes.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.status, this.body);

  final int status;
  final Object body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

ReportsRepositoryImpl _repository(int status, Object body) {
  final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
    ..httpClientAdapter = _StubAdapter(status, body);
  return ReportsRepositoryImpl(
    ReportsRemoteDataSource(dio, MemoryStorage({'user_id': 'user-1'})),
  );
}

void main() {
  test('/ai/generate 403 FEATURE_NOT_IN_PLAN vira o convite padrão de plano', () async {
    final result = await _repository(403, {
      'error': 'Recurso fora do plano',
      'code': 'FEATURE_NOT_IN_PLAN',
    }).generateAi(prompt: 'oi');

    expect(result.getLeft().toNullable(), aiFeatureNotInPlanMessage);
  });

  test('outro erro mantém a mensagem genérica de falha', () async {
    final result = await _repository(500, {
      'error': 'boom',
    }).generateAi(prompt: 'oi');

    expect(result.getLeft().toNullable(), startsWith('Erro ao gerar resposta'));
  });

  test('resposta da IA passa sem mudança', () async {
    final result = await _repository(200, {
      'response': 'Dica do Analista',
    }).generateAi(prompt: 'oi');

    expect(result.getRight().toNullable(), 'Dica do Analista');
  });
}
