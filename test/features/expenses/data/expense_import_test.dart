import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/features/expenses/data/datasources/expense_remote_datasource.dart';
import 'package:finance_app_mobile/features/expenses/data/repositories/expenses_repository_impl.dart';
import 'package:finance_app_mobile/features/expenses/domain/entities/external_expense.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Object? body = {
    'created': [{}, {}],
    'updated': 3,
    'skipped': 1,
  };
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
  late ExpensesRepositoryImpl repository;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'user_id': 'user-1'});
    adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
      ..httpClientAdapter = adapter;
    repository = ExpensesRepositoryImpl(
      ExpenseRemoteDataSource(dio, const FlutterSecureStorage()),
    );
  });

  ExternalExpense expense({String? cardId, int? installments}) =>
      ExternalExpense(
        externalId: 'tx-1',
        description: 'IFOOD',
        value: 42.9,
        category: 'FOOD',
        paymentMethod: cardId == null ? 'PIX' : 'CREDIT_CARD',
        date: DateTime(2026, 11, 9),
        cardId: cardId,
        installments: installments,
        externalCategoryId: '11020000',
        externalCategory: 'Delivery de comida',
      );

  test('envia as despesas para a importação do usuário logado', () async {
    final result = await repository.importExpenses([
      expense(cardId: 'card-1', installments: 1),
      expense(),
    ]);

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/users/user-1/expenses/import');
    final [card, pix] = (request.data as Map)['expenses'] as List;
    expect(card, {
      'externalId': 'tx-1',
      'description': 'IFOOD',
      'value': 42.9,
      'category': 'FOOD',
      'paymentMethod': 'CREDIT_CARD',
      'date': '2026-11-09',
      'cardId': 'card-1',
      'installments': 1,
      'externalCategoryId': '11020000',
      'externalCategory': 'Delivery de comida',
    });
    expect((pix as Map).containsKey('cardId'), isFalse);
    expect(pix.containsKey('installments'), isFalse);

    final imported = result.getOrElse((f) => fail(f.message));
    expect(imported.created, 2);
    expect(imported.updated, 3);
    expect(imported.skipped, 1);
    expect(imported.changed, 5);
  });

  test('a importação tem mais tempo que o resto da API', () async {
    await repository.importExpenses([expense()]);

    final request = adapter.requests.single;
    expect(request.receiveTimeout, ExpenseRemoteDataSource.importTimeout);
    expect(request.sendTimeout, ExpenseRemoteDataSource.importTimeout);
  });

  test('muitas despesas vão em lotes, e os totais somam', () async {
    adapter.body = {
      'created': [{}],
      'skipped': 0,
    };
    final many = [
      for (var i = 0; i < ExpenseRemoteDataSource.importBatchSize * 2 + 5; i++)
        ExternalExpense(
          externalId: 'tx-$i',
          description: 'Compra $i',
          value: 1,
          category: 'OTHERS',
          paymentMethod: 'PIX',
          date: DateTime(2026, 11, 9),
        ),
    ];

    final result = await repository.importExpenses(many);

    expect(adapter.requests, hasLength(3));
    final sizes = [
      for (final request in adapter.requests)
        ((request.data as Map)['expenses'] as List).length,
    ];
    expect(sizes, [50, 50, 5]);
    expect(result.getOrElse((f) => fail(f.message)).created, 3);
  });

  test('sem despesas, nem chama a API', () async {
    final result = await repository.importExpenses([]);

    expect(adapter.requests, isEmpty);
    expect(result.getOrElse((f) => fail(f.message)).created, 0);
  });

  test('erro da API vira a mensagem dela', () async {
    adapter
      ..statusCode = 400
      ..body = {'message': 'Card not found or does not belong to this user'};

    final result = await repository.importExpenses([expense()]);

    expect(
      result.getLeft().toNullable()?.message,
      'Card not found or does not belong to this user',
    );
  });
}
