import '../../domain/entities/open_finance_webhook_credentials.dart';

class OpenFinanceWebhookInfoModel {
  final bool hasCredentials;
  final String? fingerprint;
  final String? webhookUrl;
  final String headerName;
  final String event;

  const OpenFinanceWebhookInfoModel({
    required this.hasCredentials,
    this.fingerprint,
    this.webhookUrl,
    required this.headerName,
    required this.event,
  });

  factory OpenFinanceWebhookInfoModel.fromJson(Map<String, dynamic> json) {
    return OpenFinanceWebhookInfoModel(
      hasCredentials: json['hasCredentials'] == true,
      fingerprint: _text(json['fingerprint']),
      webhookUrl: _text(json['webhookUrl']),
      headerName:
          _text(json['headerName']) ?? OpenFinanceWebhookInfo.defaultHeaderName,
      event: _text(json['event']) ?? OpenFinanceWebhookInfo.defaultEvent,
    );
  }

  /// [fallbackUrl] vale quando a API não mandou o endereço.
  OpenFinanceWebhookInfo toEntity({String? fallbackUrl}) =>
      OpenFinanceWebhookInfo(
        hasCredentials: hasCredentials,
        fingerprint: fingerprint,
        webhookUrl: webhookUrl ?? fallbackUrl,
        headerName: headerName,
        event: event,
      );

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;
}

class OpenFinanceWebhookCredentialsModel {
  final String token;
  final OpenFinanceWebhookInfoModel info;

  const OpenFinanceWebhookCredentialsModel({
    required this.token,
    required this.info,
  });

  factory OpenFinanceWebhookCredentialsModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final token = json['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('Resposta sem token');
    }
    return OpenFinanceWebhookCredentialsModel(
      token: token,
      info: OpenFinanceWebhookInfoModel.fromJson({
        ...json,
        'hasCredentials': true,
      }),
    );
  }
}
