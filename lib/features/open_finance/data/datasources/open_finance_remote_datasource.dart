import 'package:dio/dio.dart';

import '../models/open_finance_account_model.dart';
import '../models/open_finance_bill_model.dart';
import '../models/open_finance_item_model.dart';
import '../models/open_finance_transaction_model.dart';

/// API do Pluggy (https://docs.pluggy.ai). Usa um [Dio] próprio: o cliente da
/// API do Leme mandaria o token do usuário e a X-API-Key do Leme para fora.
class OpenFinanceRemoteDataSource {
  static const baseUrl = 'https://api.pluggy.ai';

  final Dio _dio;

  OpenFinanceRemoteDataSource(this._dio);

  static Dio createDio() => Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      // Uma página de transações tem até 500 itens.
      receiveTimeout: const Duration(seconds: 40),
      headers: {'Accept': 'application/json'},
    ),
  );

  /// Troca Client ID e Client Secret por um token (`apiKey`) de 2 horas.
  Future<String> authenticate({
    required String clientId,
    required String clientSecret,
  }) async {
    final response = await _dio.post(
      '/auth',
      data: {'clientId': clientId, 'clientSecret': clientSecret},
    );
    return (response.data as Map<String, dynamic>)['apiKey'] as String;
  }

  Future<OpenFinanceItemModel> getItem(
    String itemId, {
    required String apiKey,
  }) async {
    final response = await _dio.get(
      '/items/${Uri.encodeComponent(itemId)}',
      options: _withApiKey(apiKey),
    );
    return OpenFinanceItemModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<OpenFinanceAccountModel>> getAccounts(
    String itemId, {
    required String apiKey,
  }) async {
    final response = await _dio.get(
      '/accounts',
      queryParameters: {'itemId': itemId},
      options: _withApiKey(apiKey),
    );
    final results =
        (response.data as Map<String, dynamic>)['results'] as List<dynamic>;
    return results
        .map(
          (json) =>
              OpenFinanceAccountModel.fromJson(json as Map<String, dynamic>),
        )
        .toList();
  }

  /// Proteção contra um cursor que nunca acaba: 20 páginas de 500.
  static const _maxPages = 20;

  /// Transações da conta entre [from] e [to], de 500 em 500 pelo cursor do
  /// `GET /v2/transactions` (o v1 sai do ar no fim de 2026).
  Future<List<OpenFinanceTransactionModel>> getTransactions(
    String accountId, {
    required DateTime from,
    required DateTime to,
    required String apiKey,
  }) async {
    final transactions = <OpenFinanceTransactionModel>[];
    String? after;
    var pages = 0;
    do {
      final response = await _dio.get(
        '/v2/transactions',
        queryParameters: {
          'accountId': accountId,
          'dateFrom': _day(from),
          'dateTo': _day(to),
          'after': ?after,
        },
        options: _withApiKey(apiKey),
      );
      final data = response.data as Map<String, dynamic>;
      transactions.addAll([
        for (final json in data['results'] as List<dynamic>? ?? const [])
          OpenFinanceTransactionModel.fromJson(json as Map<String, dynamic>),
      ]);
      after = nextCursor(data['next'] as String?);
    } while (after != null && ++pages < _maxPages);
    return transactions;
  }

  /// O `next` vem pronto para colar no caminho ("?accountId=…&after=…"); a
  /// API quer só o valor de `after`.
  static String? nextCursor(String? next) {
    if (next == null || next.isEmpty) return null;
    final after = Uri.parse(next).queryParameters['after'];
    return after == null || after.isEmpty ? null : after;
  }

  /// Faturas do cartão da conta, página por página (`GET /bills`).
  Future<List<OpenFinanceBillModel>> getBills(
    String accountId, {
    required String apiKey,
  }) async {
    final bills = <OpenFinanceBillModel>[];
    var page = 1;
    var totalPages = 1;
    do {
      final response = await _dio.get(
        '/bills',
        queryParameters: {'accountId': accountId, 'page': page},
        options: _withApiKey(apiKey),
      );
      final data = response.data as Map<String, dynamic>;
      bills.addAll([
        for (final json in data['results'] as List<dynamic>? ?? const [])
          OpenFinanceBillModel.fromJson(json as Map<String, dynamic>),
      ]);
      totalPages = (data['totalPages'] as num?)?.toInt() ?? 1;
    } while (++page <= totalPages && page <= _maxPages);
    return bills;
  }

  /// Todas as categorias do Pluggy, página por página.
  Future<List<OpenFinanceCategoryModel>> getCategories({
    required String apiKey,
  }) async {
    final categories = <OpenFinanceCategoryModel>[];
    var page = 1;
    var totalPages = 1;
    do {
      final response = await _dio.get(
        '/categories',
        queryParameters: {'page': page},
        options: _withApiKey(apiKey),
      );
      final data = response.data as Map<String, dynamic>;
      categories.addAll([
        for (final json in data['results'] as List<dynamic>? ?? const [])
          OpenFinanceCategoryModel.fromJson(json as Map<String, dynamic>),
      ]);
      totalPages = (data['totalPages'] as num?)?.toInt() ?? 1;
    } while (++page <= totalPages && page <= _maxPages);
    return categories;
  }

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Options _withApiKey(String apiKey) => Options(headers: {'X-API-KEY': apiKey});
}
