import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/open_finance_api_key_model.dart';
import '../models/open_finance_credentials_model.dart';
import '../models/open_finance_sync_settings_model.dart';

/// Cache do Open Finance no armazenamento seguro (Keychain/Keystore): o
/// login, o token do Pluggy, os IDs dos bancos vinculados de cada Client ID
/// e a sincronização de gastos de cada conta. O logout do app apaga tudo.
class OpenFinanceLocalDataSource {
  static const credentialsKey = 'open_finance_credentials';
  static const apiKeyKey = 'open_finance_api_key';
  static const itemIdsKeyPrefix = 'open_finance_item_ids_';
  static const syncSettingsKey = 'open_finance_sync_settings';

  final FlutterSecureStorage _storage;

  OpenFinanceLocalDataSource(this._storage);

  /// Lê um JSON guardado; cache corrompido ou de outra versão vale como
  /// vazio e é apagado.
  Future<T?> _readJson<T>(String key, T Function(Object? json) parse) async {
    final raw = await _storage.read(key: key);
    if (raw == null) return null;
    try {
      return parse(jsonDecode(raw));
    } on Object {
      await _storage.delete(key: key);
      return null;
    }
  }

  Future<OpenFinanceCredentialsModel?> getCredentials() => _readJson(
    credentialsKey,
    (json) =>
        OpenFinanceCredentialsModel.fromJson(json! as Map<String, dynamic>),
  );

  Future<void> saveCredentials(OpenFinanceCredentialsModel credentials) =>
      _storage.write(
        key: credentialsKey,
        value: jsonEncode(credentials.toJson()),
      );

  /// Apaga o login e o token. Os bancos vinculados ficam para quando o
  /// usuário entrar de novo com o mesmo Client ID.
  Future<void> clearSession() async {
    await _storage.delete(key: credentialsKey);
    await clearApiKey();
  }

  Future<OpenFinanceApiKeyModel?> getApiKey() => _readJson(
    apiKeyKey,
    (json) => OpenFinanceApiKeyModel.fromJson(json! as Map<String, dynamic>),
  );

  Future<void> saveApiKey(OpenFinanceApiKeyModel apiKey) =>
      _storage.write(key: apiKeyKey, value: jsonEncode(apiKey.toJson()));

  Future<void> clearApiKey() => _storage.delete(key: apiKeyKey);

  Future<List<String>> getItemIds(String clientId) async =>
      await _readJson(
        '$itemIdsKeyPrefix$clientId',
        (json) => (json! as List<dynamic>).cast<String>().toList(),
      ) ??
      [];

  Future<void> saveItemIds(String clientId, List<String> itemIds) => _storage
      .write(key: '$itemIdsKeyPrefix$clientId', value: jsonEncode(itemIds));

  /// Sincronização de gastos de cada conta, pelo id da conta no Pluggy.
  Future<Map<String, OpenFinanceSyncSettingsModel>> getSyncSettings() async =>
      await _readJson(
        syncSettingsKey,
        (json) => {
          for (final MapEntry(:key, :value)
              in (json! as Map<String, dynamic>).entries)
            key: OpenFinanceSyncSettingsModel.fromJson(
              value as Map<String, dynamic>,
            ),
        },
      ) ??
      {};

  Future<void> saveSyncSettings(
    String accountId,
    OpenFinanceSyncSettingsModel settings,
  ) async {
    final all = await getSyncSettings();
    all[accountId] = settings;
    await _storage.write(
      key: syncSettingsKey,
      value: jsonEncode({
        for (final MapEntry(:key, :value) in all.entries) key: value.toJson(),
      }),
    );
  }
}
