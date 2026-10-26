import 'package:dio/dio.dart';

import 'failures.dart';

/// Falha vinda da API com o `code` que o backend envia (ex.: PAYMENT_REFUSED),
/// para a tela decidir o próximo passo sem depender do texto da mensagem.
class ApiFailure extends Failure {
  final String? code;
  final int? statusCode;

  const ApiFailure(super.message, {this.code, this.statusCode});

  /// Converte qualquer erro em [ApiFailure], usando `message` e `code` do corpo
  /// da resposta quando existirem.
  factory ApiFailure.from(
    Object error, {
    String fallback = 'Algo deu errado. Tente novamente.',
  }) {
    if (error is ApiFailure) return error;
    if (error is! DioException) return ApiFailure(fallback);

    final data = error.response?.data;
    if (data is Map) {
      final message = data['message'];
      return ApiFailure(
        message is String && message.isNotEmpty ? message : fallback,
        code: data['code'] as String?,
        statusCode: error.response?.statusCode,
      );
    }

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => const ApiFailure(
        'O servidor demorou para responder.',
        code: networkTimeout,
      ),
      DioExceptionType.connectionError => const ApiFailure(
        'Sem conexão. Verifique sua internet e tente de novo.',
        code: networkError,
      ),
      _ => ApiFailure(fallback, statusCode: error.response?.statusCode),
    };
  }

  static const networkTimeout = 'NETWORK_TIMEOUT';
  static const networkError = 'NETWORK_ERROR';

  @override
  List<Object> get props => [message, code ?? '', statusCode ?? 0];
}
