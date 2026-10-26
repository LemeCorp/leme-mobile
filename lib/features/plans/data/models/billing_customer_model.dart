import 'package:equatable/equatable.dart';

import '../../domain/entities/billing_customer.dart';

class BillingCustomerModel extends Equatable {
  final String name;
  final String cpfCnpj;
  final String email;
  final String phone;
  final String postalCode;
  final String addressNumber;

  const BillingCustomerModel({
    required this.name,
    required this.cpfCnpj,
    required this.email,
    required this.phone,
    required this.postalCode,
    required this.addressNumber,
  });

  factory BillingCustomerModel.fromJson(Map<String, dynamic> json) {
    return BillingCustomerModel(
      name: json['name'] as String? ?? '',
      cpfCnpj: json['cpfCnpj'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      postalCode: json['postalCode'] as String? ?? '',
      addressNumber: json['addressNumber'] as String? ?? '',
    );
  }

  factory BillingCustomerModel.fromEntity(BillingCustomer customer) {
    return BillingCustomerModel(
      name: customer.name,
      cpfCnpj: customer.cpfCnpj,
      email: customer.email,
      phone: customer.phone,
      postalCode: customer.postalCode,
      addressNumber: customer.addressNumber,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'cpfCnpj': cpfCnpj,
    'email': email,
    'phone': phone,
    'postalCode': postalCode,
    'addressNumber': addressNumber,
  };

  BillingCustomer toEntity() => BillingCustomer(
    name: name,
    cpfCnpj: cpfCnpj,
    email: email,
    phone: phone,
    postalCode: postalCode,
    addressNumber: addressNumber,
  );

  @override
  List<Object?> get props => [
    name,
    cpfCnpj,
    email,
    phone,
    postalCode,
    addressNumber,
  ];
}
