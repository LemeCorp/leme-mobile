import 'package:equatable/equatable.dart';

import '../../domain/entities/open_finance_session.dart';

/// Login do Open Finance guardado na API: só o Client ID volta.
class OpenFinanceSessionModel extends Equatable {
  final String clientId;

  const OpenFinanceSessionModel({required this.clientId});

  factory OpenFinanceSessionModel.fromJson(Map<String, dynamic> json) =>
      OpenFinanceSessionModel(clientId: json['clientId'] as String);

  Map<String, dynamic> toJson() => {'clientId': clientId};

  OpenFinanceSession toEntity() => OpenFinanceSession(clientId: clientId);

  @override
  List<Object?> get props => [clientId];
}
