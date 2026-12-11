import 'package:equatable/equatable.dart';

/// Um passo do usuário no app, guardado até o envio.
class TelemetryEvent extends Equatable {
  const TelemetryEvent({
    required this.id,
    required this.name,
    required this.sessionId,
    required this.occurredAt,
    this.properties = const {},
  });

  /// Gerado no aparelho: reenviar o mesmo lote não duplica o evento.
  final String id;

  /// Um dos nomes de `TelemetryEvents`.
  final String name;

  /// Uma abertura do app. O backend recebe um por lote, então um lote nunca
  /// mistura sessões.
  final String sessionId;

  final DateTime occurredAt;

  /// Só rota e código de recurso. Nunca valores, descrições nem dados pessoais.
  final Map<String, String> properties;

  @override
  List<Object?> get props => [id, name, sessionId, occurredAt, properties];
}
