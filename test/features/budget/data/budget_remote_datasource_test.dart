import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/budget/data/datasources/budget_remote_datasource.dart';
import 'package:finance_app_mobile/features/budget/data/repositories/budget_repository_impl.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_allocation.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_plan.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../budget_fixtures.dart';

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
  late BudgetRepositoryImpl repository;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'user_id': 'user-1'});
    adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
      ..httpClientAdapter = adapter;
    repository = BudgetRepositoryImpl(
      BudgetRemoteDataSource(dio, const FlutterSecureStorage()),
    );
  });

  test('busca o resumo do ciclo do usuário logado', () async {
    adapter.body = overviewJson();

    final result = await repository.getOverview();

    expect(result.isRight(), isTrue);
    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.path, '/users/user-1/budget');
  });

  test('salva com a origem e os valores por categoria', () async {
    adapter.body = overviewJson();

    await repository.saveBudget(
      source: BudgetSource.ai,
      items: const [BudgetAllocation(category: 'FOOD', amount: 150.5)],
    );

    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/users/user-1/budget');
    expect(request.data, {
      'source': 'AI',
      'items': [
        {'category': 'FOOD', 'amount': 150.5},
      ],
    });
  });

  test('sugestão espera a IA além do tempo padrão do cliente', () async {
    adapter.body = {
      'origin': 'AI',
      'summary': 'Resumo',
      'distributable': 100,
      'suggestionsLeft': 9,
      'items': const [],
    };

    await repository.suggestBudget(
      categories: const ['FOOD'],
      priority: 'Saúde',
    );

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/users/user-1/budget/suggestion');
    expect(request.data, {
      'categories': ['FOOD'],
      'priority': 'Saúde',
    });
    expect(request.receiveTimeout, const Duration(seconds: 75));
  });

  test('sugestão sem prioridade não envia o campo', () async {
    adapter.body = {
      'origin': 'DEFAULT',
      'summary': 'Resumo',
      'distributable': 100,
      'suggestionsLeft': 10,
      'items': const [],
    };

    await repository.suggestBudget(categories: const ['FOOD']);

    expect(adapter.requests.single.data, {
      'categories': ['FOOD'],
    });
  });

  test('erro da API mantém a mensagem e o code', () async {
    adapter
      ..statusCode = 409
      ..body = {
        'message': 'Informe seu salário em Renda e metas',
        'code': 'INCOME_REQUIRED',
      };

    final result = await repository.getOverview();

    expect(
      result,
      const Left<ApiFailure, Never>(
        ApiFailure(
          'Informe seu salário em Renda e metas',
          code: 'INCOME_REQUIRED',
          statusCode: 409,
        ),
      ),
    );
  });

  test('sem usuário logado devolve a mensagem padrão', () async {
    FlutterSecureStorage.setMockInitialValues({});

    final result = await repository.getOverview();

    expect(adapter.requests, isEmpty);
    expect(
      result.getLeft().toNullable()?.message,
      'Erro ao carregar o planejamento',
    );
  });
}
