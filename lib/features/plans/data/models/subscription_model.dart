import 'package:equatable/equatable.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../domain/entities/subscription.dart';
import 'payment_method_model.dart';
import 'plan_model.dart';
import 'subscription_payment_model.dart';

DateTime? _instant(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

PlanChangeType parsePlanChangeType(String value) => switch (value) {
  'UPGRADE' => PlanChangeType.upgrade,
  'DOWNGRADE' => PlanChangeType.downgrade,
  _ => PlanChangeType.cancel,
};

class ScheduledChangeModel extends Equatable {
  final String id;
  final String type;
  final PlanModel? toPlan;
  final String effectiveAt;

  const ScheduledChangeModel({
    required this.id,
    required this.type,
    required this.effectiveAt,
    this.toPlan,
  });

  factory ScheduledChangeModel.fromJson(Map<String, dynamic> json) {
    final toPlan = json['toPlan'] as Map<String, dynamic>?;
    return ScheduledChangeModel(
      id: json['id'] as String,
      type: json['type'] as String,
      effectiveAt: json['effectiveAt'] as String,
      toPlan: toPlan == null ? null : PlanModel.fromJson(toPlan),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'toPlan': toPlan?.toJson(),
    'effectiveAt': effectiveAt,
  };

  ScheduledChange toEntity() => ScheduledChange(
    id: id,
    type: parsePlanChangeType(type),
    toPlan: toPlan?.toEntity(),
    effectiveAt: _instant(effectiveAt) ?? DateTime.now(),
  );

  @override
  List<Object?> get props => [id, type, toPlan, effectiveAt];
}

class SubscriptionModel extends Equatable {
  final Map<String, dynamic> json;

  const SubscriptionModel(this.json);

  factory SubscriptionModel.fromJson(Map<String, dynamic> json) =>
      SubscriptionModel(json);

  Map<String, dynamic> toJson() => json;

  static SubscriptionSource parseSource(Object? value) =>
      value is String && value.toUpperCase() == 'APPLE'
      ? SubscriptionSource.apple
      : SubscriptionSource.asaas;

  static SubscriptionStatus parseStatus(String value) => switch (value) {
    'ACTIVE' => SubscriptionStatus.active,
    'PAST_DUE' => SubscriptionStatus.pastDue,
    'CANCELED' => SubscriptionStatus.canceled,
    'EXPIRED' => SubscriptionStatus.expired,
    _ => SubscriptionStatus.pending,
  };

  Subscription toEntity() {
    final paymentMethod = json['paymentMethod'] as Map<String, dynamic>?;
    final scheduled = json['scheduledChange'] as Map<String, dynamic>?;
    final openPayment = json['openPayment'] as Map<String, dynamic>?;
    final nextDueDate = json['nextDueDate'] as String?;

    return Subscription(
      id: json['id'] as String,
      status: parseStatus(json['status'] as String? ?? ''),
      hasAccess: json['hasAccess'] as bool? ?? false,
      plan: PlanModel.fromJson(json['plan'] as Map<String, dynamic>).toEntity(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currentPeriodStart: _instant(json['currentPeriodStart']),
      currentPeriodEnd: _instant(json['currentPeriodEnd']),
      nextDueDate: nextDueDate == null ? null : parseApiDate(nextDueDate),
      graceUntil: _instant(json['graceUntil']),
      cancelAtPeriodEnd: json['cancelAtPeriodEnd'] as bool? ?? false,
      canceledAt: _instant(json['canceledAt']),
      subscriberSince: _instant(json['subscriberSince']) ?? DateTime.now(),
      paymentMethod: paymentMethod == null
          ? null
          : PaymentMethodModel.fromJson(paymentMethod).toEntity(),
      scheduledChange: scheduled == null
          ? null
          : ScheduledChangeModel.fromJson(scheduled).toEntity(),
      openPayment: openPayment == null
          ? null
          : SubscriptionPaymentModel.fromJson(openPayment).toEntity(),
      source: parseSource(json['source']),
      manageUrl: _text(json['manageUrl']),
    );
  }

  @override
  List<Object?> get props => [json];
}
