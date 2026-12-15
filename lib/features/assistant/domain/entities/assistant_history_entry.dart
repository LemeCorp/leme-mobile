import 'package:equatable/equatable.dart';

/// Uma fala da conversa enviada de volta ao servidor (`history`), que não
/// guarda a conversa: o app manda as últimas [maxEntries] a cada mensagem.
class AssistantHistoryEntry extends Equatable {
  static const maxEntries = 10;

  /// `user` ou `assistant`.
  final String role;
  final String content;

  const AssistantHistoryEntry({required this.role, required this.content});

  Map<String, dynamic> toJson() => {'role': role, 'content': content};

  @override
  List<Object?> get props => [role, content];
}
