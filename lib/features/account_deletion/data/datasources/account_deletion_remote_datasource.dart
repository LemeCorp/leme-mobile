import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/account_deletion_token_model.dart';

/// Exclusão de conta na API do Leme. O app só gera o token; o código por
/// e-mail e a confirmação final acontecem no site.
class AccountDeletionRemoteDataSource {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  AccountDeletionRemoteDataSource(this._dio, this._storage);

  Future<String> _getUserId() async {
    final id = await _storage.read(key: 'user_id');
    if (id == null) throw Exception('Usuário não autenticado');
    return id;
  }

  Future<AccountDeletionTokenModel> generateToken() async {
    final userId = await _getUserId();
    final response = await _dio.post('/users/$userId/account-deletion/token');
    return AccountDeletionTokenModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
