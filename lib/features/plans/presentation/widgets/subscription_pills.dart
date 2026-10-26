import 'package:flutter/material.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/entities/subscription_payment.dart';

/// Selo de status da assinatura (Ativa, Pendente…).
class SubscriptionStatusPill extends StatelessWidget {
  final SubscriptionStatus status;

  const SubscriptionStatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (status) {
      SubscriptionStatus.active => ('Ativa', LemeTone.success),
      SubscriptionStatus.pastDue => ('Pendente', LemeTone.error),
      SubscriptionStatus.pending => ('Processando', LemeTone.warning),
      SubscriptionStatus.canceled => ('Cancelada', LemeTone.neutral),
      SubscriptionStatus.expired => ('Encerrada', LemeTone.neutral),
    };
    return LemePill(label: label, tone: tone, showDot: true);
  }
}

/// Selo de status de uma cobrança (Pago, Recusado, Reembolsado…).
class PaymentStatusPill extends StatelessWidget {
  final PaymentStatus status;

  const PaymentStatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (status) {
      PaymentStatus.confirmed ||
      PaymentStatus.received => ('Pago', LemeTone.success),
      PaymentStatus.failed => ('Recusado', LemeTone.error),
      PaymentStatus.overdue => ('Vencido', LemeTone.error),
      PaymentStatus.refunded => ('Reembolsado', LemeTone.neutral),
      PaymentStatus.pending => ('Pendente', LemeTone.warning),
    };
    return LemePill(label: label, tone: tone);
  }
}
