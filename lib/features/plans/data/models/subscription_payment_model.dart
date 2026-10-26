import 'package:equatable/equatable.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../domain/entities/subscription_payment.dart';

class SubscriptionPaymentModel extends Equatable {
  final String id;
  final String kind;
  final double amount;
  final String status;
  final String dueDate;
  final String? paidAt;
  final String? failureReason;
  final String? invoiceUrl;
  final String? cardBrand;
  final String? cardLast4;

  const SubscriptionPaymentModel({
    required this.id,
    required this.kind,
    required this.amount,
    required this.status,
    required this.dueDate,
    this.paidAt,
    this.failureReason,
    this.invoiceUrl,
    this.cardBrand,
    this.cardLast4,
  });

  factory SubscriptionPaymentModel.fromJson(Map<String, dynamic> json) {
    final card = json['card'] as Map<String, dynamic>?;
    return SubscriptionPaymentModel(
      id: json['id'] as String,
      kind: json['kind'] as String? ?? 'RECURRING',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'PENDING',
      dueDate: json['dueDate'] as String,
      paidAt: json['paidAt'] as String?,
      failureReason: json['failureReason'] as String?,
      invoiceUrl: json['invoiceUrl'] as String?,
      cardBrand: card?['brand'] as String?,
      cardLast4: card?['last4'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'amount': amount,
    'status': status,
    'dueDate': dueDate,
    'paidAt': paidAt,
    'failureReason': failureReason,
    'invoiceUrl': invoiceUrl,
    'card': cardLast4 == null ? null : {'brand': cardBrand, 'last4': cardLast4},
  };

  static PaymentStatus parseStatus(String value) => switch (value) {
    'CONFIRMED' => PaymentStatus.confirmed,
    'RECEIVED' => PaymentStatus.received,
    'OVERDUE' => PaymentStatus.overdue,
    'REFUNDED' => PaymentStatus.refunded,
    'FAILED' => PaymentStatus.failed,
    _ => PaymentStatus.pending,
  };

  SubscriptionPayment toEntity() => SubscriptionPayment(
    id: id,
    kind: kind == 'PRORATION' ? PaymentKind.proration : PaymentKind.recurring,
    amount: amount,
    status: parseStatus(status),
    dueDate: parseApiDate(dueDate) ?? DateTime.now(),
    paidAt: paidAt == null ? null : DateTime.tryParse(paidAt!)?.toLocal(),
    failureReason: failureReason,
    invoiceUrl: invoiceUrl,
    cardBrand: cardBrand,
    cardLast4: cardLast4,
  );

  @override
  List<Object?> get props => [
    id,
    kind,
    amount,
    status,
    dueDate,
    paidAt,
    failureReason,
    invoiceUrl,
    cardBrand,
    cardLast4,
  ];
}
