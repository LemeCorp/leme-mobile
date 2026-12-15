import '../../domain/entities/assistant_draft.dart';
import '../../domain/entities/assistant_pending_action.dart';
import '../../domain/entities/assistant_quota.dart';
import '../../domain/entities/assistant_reply.dart';

double? _double(Object? value) => value is num ? value.toDouble() : null;

int? _int(Object? value) => value is num ? value.toInt() : null;

String? _string(Object? value) => value is String ? value : null;

/// Conversões da resposta do Timão Agente (`/users/:id/assistant/...`).
abstract final class AssistantModels {
  static AssistantDraft draftFromJson(Map<String, dynamic> json) {
    return AssistantDraft(
      description: _string(json['description']),
      value: _double(json['value']),
      category: _string(json['category']),
      paymentMethod: _string(json['paymentMethod']),
      cardId: _string(json['cardId']),
      installments: _int(json['installments']),
      date: _string(json['date']),
    );
  }

  static AssistantPendingAction pendingActionFromJson(
    Map<String, dynamic> json,
  ) {
    final warning = json['duplicateWarning'];
    final missing = json['missingFields'];
    return AssistantPendingAction(
      actionId: json['actionId'] as String,
      type: _string(json['type']) ?? 'create_expense',
      expiresAt: DateTime.tryParse(_string(json['expiresAt']) ?? ''),
      draft: draftFromJson(
        (json['draft'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      duplicateWarning: warning is Map
          ? _warningFromJson(warning.cast<String, dynamic>())
          : null,
      missingFields: missing is List
          ? [
              for (final f in missing)
                if (f is String) f,
            ]
          : const [],
    );
  }

  static AssistantDuplicateWarning _warningFromJson(Map<String, dynamic> json) {
    final matches = json['matches'];
    return AssistantDuplicateWarning(
      message: _string(json['message']) ?? 'Parece que você já lançou isto.',
      matches: matches is List
          ? [
              for (final m in matches.whereType<Map>())
                AssistantDuplicateMatch(
                  id: _string(m['id']) ?? '',
                  description: _string(m['description']) ?? '',
                  value: _double(m['value']) ?? 0,
                  date: _string(m['date']) ?? '',
                  source: _string(m['source']) ?? 'MANUAL',
                ),
            ]
          : const [],
    );
  }

  static AssistantQuota quotaFromJson(Map<String, dynamic> json) {
    return AssistantQuota(
      enabled: json['enabled'] as bool? ?? true,
      used: _int(json['used']) ?? 0,
      limit: _int(json['limit']),
      remaining: _int(json['remaining']),
    );
  }

  static AssistantReply replyFromJson(Map<String, dynamic> json) {
    final pending = json['pendingAction'];
    final quota = json['quota'];
    return AssistantReply(
      conversationId: _string(json['conversationId']) ?? '',
      reply: _string(json['reply']) ?? '',
      pendingAction: pending is Map
          ? pendingActionFromJson(pending.cast<String, dynamic>())
          : null,
      quota: quota is Map ? quotaFromJson(quota.cast<String, dynamic>()) : null,
    );
  }
}
