import 'package:equatable/equatable.dart';

import 'plan.dart';
import 'subscription.dart';
import 'subscription_payment.dart';

/// Prévia de upgrade (cobra o proporcional hoje) ou downgrade (agendado).
class PlanChangePreview extends Equatable {
  final PlanChangeType type;
  final Plan fromPlan;
  final Plan toPlan;
  final double newPrice;
  final double proration;
  final int remainingDays;
  final DateTime effectiveAt;
  final DateTime? nextDueDate;

  const PlanChangePreview({
    required this.type,
    required this.fromPlan,
    required this.toPlan,
    required this.newPrice,
    required this.proration,
    required this.remainingDays,
    required this.effectiveAt,
    this.nextDueDate,
  });

  bool get isUpgrade => type == PlanChangeType.upgrade;

  @override
  List<Object?> get props => [
    type,
    fromPlan,
    toPlan,
    newPrice,
    proration,
    remainingDays,
    effectiveAt,
    nextDueDate,
  ];
}

/// Resultado de uma mudança de plano.
class PlanChangeResult extends Equatable {
  final PlanChangeType type;
  final bool applied;
  final SubscriptionPayment? payment;
  final Subscription subscription;

  const PlanChangeResult({
    required this.type,
    required this.applied,
    required this.subscription,
    this.payment,
  });

  @override
  List<Object?> get props => [type, applied, payment, subscription];
}
