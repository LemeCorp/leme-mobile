import 'package:equatable/equatable.dart';

/// Token (`apiKey`) devolvido pelo `POST /auth` do Pluggy, guardado em cache
/// com o Client ID que o gerou.
class OpenFinanceApiKeyModel extends Equatable {
  /// O Pluggy aceita o token por 2 horas.
  static const lifetime = Duration(hours: 2);

  /// Renova um pouco antes, para não usar um token que vence no meio da
  /// requisição.
  static const renewalMargin = Duration(minutes: 5);

  final String apiKey;
  final String clientId;
  final DateTime expiresAt;

  const OpenFinanceApiKeyModel({
    required this.apiKey,
    required this.clientId,
    required this.expiresAt,
  });

  factory OpenFinanceApiKeyModel.issued({
    required String apiKey,
    required String clientId,
    required DateTime issuedAt,
  }) => OpenFinanceApiKeyModel(
    apiKey: apiKey,
    clientId: clientId,
    expiresAt: issuedAt.add(lifetime),
  );

  factory OpenFinanceApiKeyModel.fromJson(Map<String, dynamic> json) =>
      OpenFinanceApiKeyModel(
        apiKey: json['apiKey'] as String,
        clientId: json['clientId'] as String,
        expiresAt: DateTime.parse(json['expiresAt'] as String),
      );

  Map<String, dynamic> toJson() => {
    'apiKey': apiKey,
    'clientId': clientId,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  };

  bool isUsableAt(DateTime now) =>
      now.isBefore(expiresAt.subtract(renewalMargin));

  @override
  List<Object?> get props => [apiKey, clientId, expiresAt];
}
