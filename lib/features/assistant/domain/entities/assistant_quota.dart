import 'package:equatable/equatable.dart';

/// Cota mensal de mensagens do Timão (calendário, fuso de São Paulo).
class AssistantQuota extends Equatable {
  /// `false` = o plano do usuário não inclui o Timão.
  final bool enabled;
  final int used;

  /// `null` = ilimitado.
  final int? limit;
  final int? remaining;

  const AssistantQuota({
    this.enabled = true,
    required this.used,
    this.limit,
    this.remaining,
  });

  bool get unlimited => limit == null;
  bool get exhausted => limit != null && used >= limit!;

  @override
  List<Object?> get props => [enabled, used, limit, remaining];
}
