import 'package:equatable/equatable.dart';

import '../../domain/entities/open_finance_credentials.dart';

/// Login do Pluggy guardado no armazenamento seguro, para entrar sozinho e
/// renovar o token quando ele vence.
class OpenFinanceCredentialsModel extends Equatable {
  final String clientId;
  final String clientSecret;

  const OpenFinanceCredentialsModel({
    required this.clientId,
    required this.clientSecret,
  });

  factory OpenFinanceCredentialsModel.fromEntity(
    OpenFinanceCredentials credentials,
  ) => OpenFinanceCredentialsModel(
    clientId: credentials.clientId,
    clientSecret: credentials.clientSecret,
  );

  factory OpenFinanceCredentialsModel.fromJson(Map<String, dynamic> json) =>
      OpenFinanceCredentialsModel(
        clientId: json['clientId'] as String,
        clientSecret: json['clientSecret'] as String,
      );

  Map<String, dynamic> toJson() => {
    'clientId': clientId,
    'clientSecret': clientSecret,
  };

  OpenFinanceCredentials toEntity() =>
      OpenFinanceCredentials(clientId: clientId, clientSecret: clientSecret);

  @override
  List<Object?> get props => [clientId, clientSecret];
}
