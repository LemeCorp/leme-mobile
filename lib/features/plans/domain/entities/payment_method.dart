import 'package:equatable/equatable.dart';

/// Cartão salvo para cobrança. Só guarda dados de exibição; o número fica
/// tokenizado no gateway.
class PaymentMethod extends Equatable {
  final String id;
  final String brand;
  final String last4;
  final int expMonth;
  final int expYear;
  final String holderName;
  final bool isDefault;
  final bool expired;

  const PaymentMethod({
    required this.id,
    required this.brand,
    required this.last4,
    required this.expMonth,
    required this.expYear,
    required this.holderName,
    required this.isDefault,
    required this.expired,
  });

  /// "08/29".
  String get expiry =>
      '${expMonth.toString().padLeft(2, '0')}/'
      '${(expYear % 100).toString().padLeft(2, '0')}';

  /// "•••• 4242".
  String get maskedNumber => '•••• $last4';

  @override
  List<Object?> get props => [
    id,
    brand,
    last4,
    expMonth,
    expYear,
    holderName,
    isDefault,
    expired,
  ];
}
