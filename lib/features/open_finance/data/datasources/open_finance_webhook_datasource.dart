import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/open_finance_webhook_model.dart';

/// Rotas das credenciais do webhook na API do Leme.
class OpenFinanceWebhookRemoteDataSource {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  OpenFinanceWebhookRemoteDataSource(this._dio, this._storage);

  Future<String> userId() async {
    final id = await _storage.read(key: 'user_id');
    if (id == null) throw Exception('Usuário não autenticado');
    return id;
  }

  Future<OpenFinanceWebhookInfoModel> getInfo() async {
    final id = await userId();
    final response = await _dio.get(
      '/users/$id/open-finance/webhook-credentials',
    );
    return OpenFinanceWebhookInfoModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<OpenFinanceWebhookCredentialsModel> generate() async {
    final id = await userId();
    final response = await _dio.post(
      '/users/$id/open-finance/webhook-credentials',
    );
    return OpenFinanceWebhookCredentialsModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  /// 204 se a senha confere; 403 e 429 chegam como [DioException].
  Future<void> verifyPassword(String password) async {
    final id = await userId();
    await _dio.post('/users/$id/verify-password', data: {'password': password});
  }
}

/// Token do webhook no armazenamento seguro do aparelho, uma chave por
/// usuário. Sai no logout junto com o resto (não está em `KeptStorageKeys`).
class OpenFinanceWebhookLocalDataSource {
  final FlutterSecureStorage _storage;

  OpenFinanceWebhookLocalDataSource(this._storage);

  static String tokenKey(String userId) => 'open_finance_webhook_token:$userId';
  static String fingerprintKey(String userId) =>
      'open_finance_webhook_fingerprint:$userId';

  /// 12 primeiros caracteres do SHA-256 do token: o mesmo valor que a API
  /// devolve como `fingerprint`.
  static String fingerprintOf(String token) =>
      sha256.convert(utf8.encode(token)).toString().substring(0, 12);

  Future<String?> _userId() => _storage.read(key: 'user_id');

  Future<String?> readToken() async {
    final id = await _userId();
    if (id == null) return null;
    final token = await _storage.read(key: tokenKey(id));
    return token == null || token.isEmpty ? null : token;
  }

  Future<String?> readFingerprint() async {
    final token = await readToken();
    return token == null ? null : fingerprintOf(token);
  }

  Future<void> save(String token) async {
    final id = await _userId();
    if (id == null) throw Exception('Usuário não autenticado');
    await _storage.write(key: tokenKey(id), value: token);
    await _storage.write(key: fingerprintKey(id), value: fingerprintOf(token));
  }

  Future<void> clear() async {
    final id = await _userId();
    if (id == null) return;
    await _storage.delete(key: tokenKey(id));
    await _storage.delete(key: fingerprintKey(id));
  }
}
