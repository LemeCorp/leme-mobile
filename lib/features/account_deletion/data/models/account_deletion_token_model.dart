import 'package:equatable/equatable.dart';

import '../../domain/entities/account_deletion_token.dart';

class AccountDeletionTokenModel extends Equatable {
  final String token;
  final int expiresInSeconds;

  const AccountDeletionTokenModel({
    required this.token,
    required this.expiresInSeconds,
  });

  factory AccountDeletionTokenModel.fromJson(Map<String, dynamic> json) {
    return AccountDeletionTokenModel(
      token: json['token'] as String,
      expiresInSeconds: (json['expiresInSeconds'] as num).toInt(),
    );
  }

  AccountDeletionToken toEntity() {
    return AccountDeletionToken(
      value: token,
      validity: Duration(seconds: expiresInSeconds),
    );
  }

  @override
  List<Object?> get props => [token, expiresInSeconds];
}
