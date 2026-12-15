import 'package:dio/dio.dart';

import '../../../../core/error/api_failure.dart';

/// Códigos de erro do contrato do Timão Agente.
abstract final class AssistantErrorCodes {
  static const featureNotInPlan = 'FEATURE_NOT_IN_PLAN';
  static const forbiddenUser = 'FORBIDDEN_USER';
  static const quotaExceeded = 'QUOTA_EXCEEDED';
  static const rateLimited = 'RATE_LIMITED';
  static const invalidMessage = 'INVALID_MESSAGE';
  static const unavailable = 'ASSISTANT_UNAVAILABLE';
  static const actionNotFound = 'ACTION_NOT_FOUND';
  static const actionExpired = 'ACTION_EXPIRED';
  static const invalidDraft = 'INVALID_DRAFT';
}

/// Falha do Timão: o [ApiFailure] com os campos extras que o contrato manda
/// em alguns erros.
class AssistantFailure extends ApiFailure {
  /// `QUOTA_EXCEEDED`: mensagens usadas e limite do mês.
  final int? used;
  final int? limit;

  /// `RATE_LIMITED`: segundos até poder mandar de novo.
  final int? retryAfterSeconds;

  /// `INVALID_DRAFT`: campos do rascunho que o servidor recusou.
  final List<String> fields;

  const AssistantFailure(
    super.message, {
    super.code,
    super.statusCode,
    this.used,
    this.limit,
    this.retryAfterSeconds,
    this.fields = const [],
  });

  factory AssistantFailure.from(
    Object error, {
    String fallback = 'O Timão não conseguiu responder agora. Tente de novo.',
  }) {
    if (error is AssistantFailure) return error;
    final base = ApiFailure.from(error, fallback: fallback);
    final body = error is DioException ? error.response?.data : null;
    final data = body is Map ? body : null;
    final fields = data?['fields'];
    return AssistantFailure(
      base.message,
      code: base.code,
      statusCode: base.statusCode,
      used: _int(data?['used']),
      limit: _int(data?['limit']),
      retryAfterSeconds: _int(data?['retryAfterSeconds']),
      fields: fields is List
          ? [
              for (final f in fields)
                if (f is String) f,
            ]
          : const [],
    );
  }

  /// O servidor não pôde responder (fora do ar ou sem a rota ainda): oferece o
  /// formulário. A cota não foi gasta.
  bool get isUnavailable =>
      code == AssistantErrorCodes.unavailable ||
      statusCode == 503 ||
      (statusCode == 404 && code == null);

  /// Sem rede ou tempo esgotado.
  bool get isOffline =>
      code == ApiFailure.networkError || code == ApiFailure.networkTimeout;

  /// Ação que o servidor não conhece mais (reinício) ou que venceu.
  bool get isActionGone =>
      code == AssistantErrorCodes.actionNotFound ||
      code == AssistantErrorCodes.actionExpired;

  static int? _int(Object? value) => value is num ? value.toInt() : null;

  @override
  List<Object> get props => [
    ...super.props,
    used ?? -1,
    limit ?? -1,
    retryAfterSeconds ?? -1,
    fields,
  ];
}
