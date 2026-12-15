import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../expenses/data/models/expense_model.dart';
import '../../../expenses/domain/entities/expense.dart';
import '../../domain/entities/assistant_draft.dart';
import '../../domain/entities/assistant_history_entry.dart';
import '../../domain/entities/assistant_quota.dart';
import '../../domain/entities/assistant_reply.dart';
import '../models/assistant_models.dart';

/// Contrato do Timão Agente (`/users/:userId/assistant/...`).
class AssistantRemoteDataSource {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  AssistantRemoteDataSource(this._dio, this._storage);

  /// O modelo pode levar alguns segundos para responder.
  static final _slowCall = Options(
    sendTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 60),
  );

  Future<String> _getUserId() async {
    final id = await _storage.read(key: 'user_id');
    if (id == null) throw Exception('Usuário não autenticado');
    return id;
  }

  Future<AssistantReply> sendMessage({
    required String message,
    required List<AssistantHistoryEntry> history,
    String? conversationId,
  }) async {
    final userId = await _getUserId();
    final response = await _dio.post(
      '/users/$userId/assistant/messages',
      data: {
        'conversationId': ?conversationId,
        'message': message,
        'history': [for (final entry in history) entry.toJson()],
        // Fase 2 (imagem): por enquanto o servidor recusa anexos.
        'attachments': <Object>[],
      },
      options: _slowCall,
    );
    return AssistantModels.replyFromJson(response.data as Map<String, dynamic>);
  }

  /// Confirma [actionId]; [edited] leva os campos que o usuário corrigiu.
  /// Devolve a despesa criada (`null` se a resposta vier fora do formato).
  Future<Expense?> confirmAction(
    String actionId, {
    AssistantDraft? edited,
  }) async {
    final userId = await _getUserId();
    final fields = edited?.toJson() ?? const <String, dynamic>{};
    final response = await _dio.post(
      '/users/$userId/assistant/actions/$actionId/confirm',
      data: fields.isEmpty ? null : {'draft': fields},
      options: _slowCall,
    );
    final data = response.data;
    final expense = data is Map ? data['expense'] : null;
    if (expense is! Map) return null;
    try {
      return ExpenseModel.fromJson(expense.cast<String, dynamic>()).toEntity();
    } catch (_) {
      return null;
    }
  }

  Future<void> cancelAction(String actionId) async {
    final userId = await _getUserId();
    await _dio.post('/users/$userId/assistant/actions/$actionId/cancel');
  }

  Future<AssistantQuota> getQuota() async {
    final userId = await _getUserId();
    final response = await _dio.get('/users/$userId/assistant/quota');
    return AssistantModels.quotaFromJson(response.data as Map<String, dynamic>);
  }
}
