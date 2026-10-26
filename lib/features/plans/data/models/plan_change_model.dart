import 'package:equatable/equatable.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../domain/entities/plan_change.dart';
import 'plan_model.dart';
import 'subscription_model.dart';
import 'subscription_payment_model.dart';

class PlanChangePreviewModel extends Equatable {
  final Map<String, dynamic> json;

  const PlanChangePreviewModel(this.json);

  factory PlanChangePreviewModel.fromJson(Map<String, dynamic> json) =>
      PlanChangePreviewModel(json);

  Map<String, dynamic> toJson() => json;

  PlanChangePreview toEntity() {
    final nextDueDate = json['nextDueDate'] as String?;
    return PlanChangePreview(
      type: parsePlanChangeType(json['type'] as String),
      fromPlan: PlanModel.fromJson(
        json['fromPlan'] as Map<String, dynamic>,
      ).toEntity(),
      toPlan: PlanModel.fromJson(
        json['toPlan'] as Map<String, dynamic>,
      ).toEntity(),
      newPrice: ((json['newPriceCents'] as num?) ?? 0) / 100,
      proration: ((json['prorationCents'] as num?) ?? 0) / 100,
      remainingDays: (json['remainingDays'] as num?)?.toInt() ?? 0,
      effectiveAt:
          DateTime.tryParse(json['effectiveAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      nextDueDate: nextDueDate == null ? null : parseApiDate(nextDueDate),
    );
  }

  @override
  List<Object?> get props => [json];
}

class PlanChangeResultModel extends Equatable {
  final Map<String, dynamic> json;

  const PlanChangeResultModel(this.json);

  factory PlanChangeResultModel.fromJson(Map<String, dynamic> json) =>
      PlanChangeResultModel(json);

  Map<String, dynamic> toJson() => json;

  PlanChangeResult toEntity() {
    final payment = json['payment'] as Map<String, dynamic>?;
    return PlanChangeResult(
      type: parsePlanChangeType(json['type'] as String),
      applied: json['applied'] as bool? ?? false,
      payment: payment == null
          ? null
          : SubscriptionPaymentModel.fromJson(payment).toEntity(),
      subscription: SubscriptionModel.fromJson(
        json['subscription'] as Map<String, dynamic>,
      ).toEntity(),
    );
  }

  @override
  List<Object?> get props => [json];
}
