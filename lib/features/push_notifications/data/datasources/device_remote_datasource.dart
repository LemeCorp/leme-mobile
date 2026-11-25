import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Registro do aparelho na API do Leme (`/users/{id}/devices`), para ela
/// mandar push.
class DeviceRemoteDataSource {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  DeviceRemoteDataSource(this._dio, this._storage);

  Future<String> _getUserId() async {
    final id = await _storage.read(key: 'user_id');
    if (id == null) throw Exception('Usuário não autenticado');
    return id;
  }

  Future<void> register(String token, String platform) async {
    final userId = await _getUserId();
    await _dio.post(
      '/users/$userId/devices',
      data: {'token': token, 'platform': platform},
    );
  }

  Future<void> unregister(String token) async {
    final userId = await _getUserId();
    await _dio.delete('/users/$userId/devices/${Uri.encodeComponent(token)}');
  }
}
