import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/open_finance_credentials.dart';
import '../models/open_finance_bank_model.dart';
import '../models/open_finance_session_model.dart';
import '../models/open_finance_statement_model.dart';
import '../models/open_finance_sync_report_model.dart';
import '../models/open_finance_sync_settings_model.dart';

/// Open Finance pela API do Leme (`/users/{id}/open-finance`): a API fala
/// com o Pluggy, aplica as regras e devolve o resultado pronto.
class OpenFinanceRemoteDataSource {
  /// Login e bancos: a API consulta o Pluggy uma ou duas vezes por banco.
  static const timeout = Duration(seconds: 60);

  /// Fatura e sincronização: a API pode buscar 24 meses de transações no
  /// Pluggy, página por página, e importar as despesas em lotes.
  static const longTimeout = Duration(minutes: 3);

  final Dio _dio;
  final FlutterSecureStorage _storage;

  OpenFinanceRemoteDataSource(this._dio, this._storage);

  Future<String> _path(String path) async {
    final id = await _storage.read(key: 'user_id');
    if (id == null) throw Exception('Usuário não autenticado');
    return '/users/$id/open-finance$path';
  }

  static Options _waiting(Duration duration, {bool withBody = false}) =>
      Options(
        receiveTimeout: duration,
        sendTimeout: withBody ? duration : null,
      );

  static String _segment(String value) => Uri.encodeComponent(value);

  Future<OpenFinanceSessionModel> login(
    OpenFinanceCredentials credentials,
  ) async {
    final response = await _dio.post(
      await _path('/session'),
      data: {
        'clientId': credentials.clientId,
        'clientSecret': credentials.clientSecret,
      },
      options: _waiting(timeout, withBody: true),
    );
    return OpenFinanceSessionModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<OpenFinanceSessionModel> getSession() async {
    final response = await _dio.get(await _path('/session'));
    return OpenFinanceSessionModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<List<OpenFinanceBankModel>> getBanks() async {
    final response = await _dio.get(
      await _path('/banks'),
      options: _waiting(timeout),
    );
    return [
      for (final json in response.data as List<dynamic>)
        OpenFinanceBankModel.fromJson(json as Map<String, dynamic>),
    ];
  }

  Future<OpenFinanceBankModel> linkBank(String itemId) async {
    final response = await _dio.post(
      await _path('/banks'),
      data: {'itemId': itemId},
      options: _waiting(timeout, withBody: true),
    );
    return OpenFinanceBankModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> unlinkBank(String itemId) async {
    await _dio.delete(await _path('/banks/${_segment(itemId)}'));
  }

  Future<OpenFinanceSyncSettingsModel> getSyncSettings(String accountId) async {
    final response = await _dio.get(
      await _path('/accounts/${_segment(accountId)}/sync-settings'),
    );
    return OpenFinanceSyncSettingsModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<OpenFinanceSyncSettingsModel> setSyncEnabled(
    String accountId,
    bool enabled,
  ) async {
    final response = await _dio.put(
      await _path('/accounts/${_segment(accountId)}/sync-settings'),
      data: {'enabled': enabled},
    );
    return OpenFinanceSyncSettingsModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<OpenFinanceStatementModel> getStatement(String accountId) async {
    final response = await _dio.get(
      await _path('/accounts/${_segment(accountId)}/statement'),
      options: _waiting(longTimeout),
    );
    return OpenFinanceStatementModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<OpenFinanceSyncReportModel> sync({String? accountId}) async {
    final response = await _dio.post(
      await _path('/sync'),
      data: {'accountId': ?accountId},
      options: _waiting(longTimeout, withBody: true),
    );
    return OpenFinanceSyncReportModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
