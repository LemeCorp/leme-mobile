import 'package:equatable/equatable.dart';

enum PaymentStatus { pending, confirmed, received, overdue, refunded, failed }

enum PaymentKind { recurring, proration }

/// Cobrança da assinatura (mensalidade ou valor proporcional de upgrade).
class SubscriptionPayment extends Equatable {
  final String id;
  final PaymentKind kind;
  final double amount;
  final PaymentStatus status;
  final DateTime dueDate;
  final DateTime? paidAt;
  final String? failureReason;
  final String? invoiceUrl;
  final String? cardBrand;
  final String? cardLast4;

  const SubscriptionPayment({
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

  bool get isPaid =>
      status == PaymentStatus.confirmed || status == PaymentStatus.received;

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
