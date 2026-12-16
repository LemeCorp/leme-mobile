import 'package:equatable/equatable.dart';

/// O que a API sabe sobre as credenciais do webhook do usuário. O token nunca
/// vem aqui: a API só guarda o hash dele.
class OpenFinanceWebhookInfo extends Equatable {
  final bool hasCredentials;

  /// 12 primeiros caracteres do hash; `null` se não há credenciais.
  final String? fingerprint;

  /// Endereço público que o Pluggy chama. `null` quando não dá para saber.
  final String? webhookUrl;
  final String headerName;
  final String event;

  const OpenFinanceWebhookInfo({
    required this.hasCredentials,
    this.fingerprint,
    this.webhookUrl,
    this.headerName = defaultHeaderName,
    this.event = defaultEvent,
  });

  static const defaultHeaderName = 'X-Leme-Webhook-Token';
  static const defaultEvent = 'transactions/created';

  @override
  List<Object?> get props => [
    hasCredentials,
    fingerprint,
    webhookUrl,
    headerName,
    event,
  ];
}

/// Resposta de gerar credenciais: o [token] só existe nesta resposta.
class OpenFinanceWebhookCredentials extends Equatable {
  final String token;
  final OpenFinanceWebhookInfo info;

  const OpenFinanceWebhookCredentials({
    required this.token,
    required this.info,
  });

  @override
  List<Object?> get props => [token, info];
}
