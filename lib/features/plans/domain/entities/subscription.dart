import 'package:equatable/equatable.dart';

import 'payment_method.dart';
import 'plan.dart';
import 'subscription_payment.dart';

enum SubscriptionStatus { pending, active, pastDue, canceled, expired }

enum PlanChangeType { upgrade, downgrade, cancel }

/// Quem cobra a assinatura: o gateway (cartão, Android e site) ou a Apple
/// (compra interna do iOS). Backend antigo não manda o campo: vale Asaas.
enum SubscriptionSource { asaas, apple }

/// Mudança agendada para o fim do período (downgrade ou cancelamento).
class ScheduledChange extends Equatable {
  final String id;
  final PlanChangeType type;
  final Plan? toPlan;
  final DateTime effectiveAt;

  const ScheduledChange({
    required this.id,
    required this.type,
    required this.effectiveAt,
    this.toPlan,
  });

  @override
  List<Object?> get props => [id, type, toPlan, effectiveAt];
}

/// Assinatura atual do usuário. Ausente = plano Free.
class Subscription extends Equatable {
  final String id;
  final SubscriptionStatus status;
  final bool hasAccess;
  final Plan plan;
  final double price;
  final DateTime? currentPeriodStart;
  final DateTime? currentPeriodEnd;
  final DateTime? nextDueDate;
  final DateTime? graceUntil;
  final bool cancelAtPeriodEnd;
  final DateTime? canceledAt;
  final DateTime subscriberSince;
  final PaymentMethod? paymentMethod;
  final ScheduledChange? scheduledChange;
  final SubscriptionPayment? openPayment;
  final SubscriptionSource source;

  /// Onde gerenciar a assinatura na Apple (só quando [source] é Apple).
  final String? manageUrl;

  const Subscription({
    required this.id,
    required this.status,
    required this.hasAccess,
    required this.plan,
    required this.price,
    required this.cancelAtPeriodEnd,
    required this.subscriberSince,
    this.currentPeriodStart,
    this.currentPeriodEnd,
    this.nextDueDate,
    this.graceUntil,
    this.canceledAt,
    this.paymentMethod,
    this.scheduledChange,
    this.openPayment,
    this.source = SubscriptionSource.asaas,
    this.manageUrl,
  });

  bool get isApple => source == SubscriptionSource.apple;
  bool get isAsaas => source == SubscriptionSource.asaas;

  /// Último dia com acesso ao período pago (o período termina à 0h do dia
  /// seguinte).
  DateTime? get lastPaidDay =>
      currentPeriodEnd?.subtract(const Duration(days: 1));

  bool get isPending => status == SubscriptionStatus.pending;
  bool get isActive => status == SubscriptionStatus.active;
  bool get isPastDue => status == SubscriptionStatus.pastDue;
  bool get isCanceled => status == SubscriptionStatus.canceled;

  /// A 1ª cobrança foi recusada e a assinatura ainda não começou.
  bool get firstPaymentRefused =>
      isPending && openPayment?.status == PaymentStatus.failed;

  bool get hasScheduledDowngrade =>
      scheduledChange?.type == PlanChangeType.downgrade;

  @override
  List<Object?> get props => [
    id,
    status,
    hasAccess,
    plan,
    price,
    currentPeriodStart,
    currentPeriodEnd,
    nextDueDate,
    graceUntil,
    cancelAtPeriodEnd,
    canceledAt,
    subscriberSince,
    paymentMethod,
    scheduledChange,
    openPayment,
    source,
    manageUrl,
  ];
}
