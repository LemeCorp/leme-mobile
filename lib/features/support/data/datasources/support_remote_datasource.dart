import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/support_conversation_model.dart';
import '../models/support_send_result_model.dart';

/// Rotas do chat de suporte do usuário (`/users/:userId/support...`).
class SupportRemoteDataSource {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  SupportRemoteDataSource(this._dio, this._storage);

  Future<String> _userId() async {
    final userId = await _storage.read(key: 'user_id');
    if (userId == null || userId.isEmpty) {
      throw StateError('Usuário não autenticado');
    }
    return userId;
  }

  /// GET /users/:userId/support — `null` quando ainda não há conversa.
  Future<SupportConversationModel?> getConversation() async {
    final userId = await _userId();
    final response =
        await _dio.get<Map<String, dynamic>>('/users/$userId/support');
    final conversation = response.data?['conversation'];
    if (conversation == null) return null;
    return SupportConversationModel.fromJson(
      conversation as Map<String, dynamic>,
    );
  }

  /// POST /users/:userId/support/messages — cria ou reabre a conversa.
  Future<SupportSendResultModel> sendMessage(String text) async {
    final userId = await _userId();
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/$userId/support/messages',
      data: {'text': text},
    );
    return SupportSendResultModel.fromJson(
      response.data ?? const <String, dynamic>{},
    );
  }

  /// POST /users/:userId/support/read — marca as respostas do time como lidas.
  Future<void> markRead() async {
    final userId = await _userId();
    await _dio.post<void>('/users/$userId/support/read');
  }
}
