import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/external_expense.dart';
import '../models/expense_model.dart';

class ExpenseRemoteDataSource {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  ExpenseRemoteDataSource(this._dio, this._storage);

  Future<String> _getUserId() async {
    final id = await _storage.read(key: 'user_id');
    if (id == null) throw Exception('Usuário não autenticado');
    return id;
  }

  Future<ExpenseModel> createExpense({
    required String description,
    required double value,
    required String category,
    required String paymentMethod,
    required DateTime date,
    String? cardId,
    int? installments,
  }) async {
    final userId = await _getUserId();

    final data = <String, dynamic>{
      'description': description,
      'value': value,
      'category': category,
      'paymentMethod': paymentMethod,
      'date': date.toIso8601String().split('T')[0],
    };

    if (cardId != null) data['cardId'] = cardId;
    if (installments != null) data['installments'] = installments;

    final response = await _dio.post('/users/$userId/expenses', data: data);

    return ExpenseModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Despesas por chamada à API. Um ciclo de cartão passa de 100 compras
  /// com facilidade; em lotes, cada chamada fica curta e, se uma falhar, as
  /// anteriores já estão gravadas (a API não importa nada duas vezes).
  static const importBatchSize = 50;

  /// A importação grava tudo numa transação só, mas o banco pode estar longe
  /// da API: bem mais folga que os 10 s do cliente.
  static const importTimeout = Duration(seconds: 60);

  /// Envia as despesas do Open Finance; a API cria só as que ainda não
  /// foram importadas.
  Future<ExpenseImportResult> importExpenses(
    List<ExternalExpense> expenses,
  ) async {
    final userId = await _getUserId();
    var created = 0;
    var updated = 0;
    var skipped = 0;
    for (var start = 0; start < expenses.length; start += importBatchSize) {
      final batch = expenses.sublist(
        start,
        (start + importBatchSize).clamp(0, expenses.length),
      );
      final result = await _importBatch(userId, batch);
      created += result.created;
      updated += result.updated;
      skipped += result.skipped;
    }
    return ExpenseImportResult(
      created: created,
      updated: updated,
      skipped: skipped,
    );
  }

  Future<ExpenseImportResult> _importBatch(
    String userId,
    List<ExternalExpense> expenses,
  ) async {
    final response = await _dio.post(
      '/users/$userId/expenses/import',
      options: Options(
        sendTimeout: importTimeout,
        receiveTimeout: importTimeout,
      ),
      data: {
        'expenses': [
          for (final expense in expenses)
            {
              'externalId': expense.externalId,
              'description': expense.description,
              'value': expense.value,
              'category': expense.category,
              'paymentMethod': expense.paymentMethod,
              'date': _day(expense.date),
              'cardId': ?expense.cardId,
              'installments': ?expense.installments,
              'externalCategoryId': ?expense.externalCategoryId,
              'externalCategory': ?expense.externalCategory,
            },
        ],
      },
    );
    final data = response.data as Map<String, dynamic>;
    return ExpenseImportResult(
      created: (data['created'] as List<dynamic>? ?? const []).length,
      updated: (data['updated'] as num?)?.toInt() ?? 0,
      skipped: (data['skipped'] as num?)?.toInt() ?? 0,
    );
  }

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
