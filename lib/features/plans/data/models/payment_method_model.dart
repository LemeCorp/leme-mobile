import 'package:equatable/equatable.dart';

import '../../domain/entities/payment_method.dart';

class PaymentMethodModel extends Equatable {
  final String id;
  final String brand;
  final String last4;
  final int expMonth;
  final int expYear;
  final String holderName;
  final bool isDefault;
  final bool expired;

  const PaymentMethodModel({
    required this.id,
    required this.brand,
    required this.last4,
    required this.expMonth,
    required this.expYear,
    required this.holderName,
    required this.isDefault,
    required this.expired,
  });

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) {
    return PaymentMethodModel(
      id: json['id'] as String,
      brand: json['brand'] as String? ?? '',
      last4: json['last4'] as String? ?? '',
      expMonth: (json['expMonth'] as num?)?.toInt() ?? 0,
      expYear: (json['expYear'] as num?)?.toInt() ?? 0,
      holderName: json['holderName'] as String? ?? '',
      isDefault: json['isDefault'] as bool? ?? false,
      expired: json['expired'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'brand': brand,
    'last4': last4,
    'expMonth': expMonth,
    'expYear': expYear,
    'holderName': holderName,
    'isDefault': isDefault,
    'expired': expired,
  };

  PaymentMethod toEntity() => PaymentMethod(
    id: id,
    brand: brand,
    last4: last4,
    expMonth: expMonth,
    expYear: expYear,
    holderName: holderName,
    isDefault: isDefault,
    expired: expired,
  );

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
