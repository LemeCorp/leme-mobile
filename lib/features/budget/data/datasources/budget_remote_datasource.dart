import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/budget_allocation_model.dart';
import '../models/budget_overview_model.dart';
import '../models/budget_suggestion_model.dart';

/// A API espera a IA por até 30 s, com uma nova tentativa: acima do tempo
/// padrão do cliente HTTP.
final _suggestionOptions = Options(
  connectTimeout: const Duration(seconds: 15),
  receiveTimeout: const Duration(seconds: 75),
);

class BudgetRemoteDataSource {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  BudgetRemoteDataSource(this._dio, this._storage);

  Future<String> _getUserId() async {
    final id = await _storage.read(key: 'user_id');
    if (id == null) throw Exception('Usuário não autenticado');
    return id;
  }

  Future<BudgetOverviewModel> getOverview() async {
    final userId = await _getUserId();
    final response = await _dio.get('/users/$userId/budget');
    return BudgetOverviewModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<BudgetOverviewModel> saveBudget({
    required List<BudgetAllocationModel> items,
    required String source,
  }) async {
    final userId = await _getUserId();
    final response = await _dio.put(
      '/users/$userId/budget',
      data: {
        'source': source,
        'items': items.map((item) => item.toJson()).toList(),
      },
    );
    return BudgetOverviewModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<BudgetSuggestionModel> suggestBudget({
    required List<String> categories,
    String? priority,
  }) async {
    final userId = await _getUserId();
    final response = await _dio.post(
      '/users/$userId/budget/suggestion',
      data: {'categories': categories, 'priority': ?priority},
      options: _suggestionOptions,
    );
    return BudgetSuggestionModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
