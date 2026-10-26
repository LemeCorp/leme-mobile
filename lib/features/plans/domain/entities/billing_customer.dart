import 'package:equatable/equatable.dart';

/// Dados do titular usados pelo gateway para emitir a cobrança.
class BillingCustomer extends Equatable {
  final String name;
  final String cpfCnpj;
  final String email;
  final String phone;
  final String postalCode;
  final String addressNumber;

  const BillingCustomer({
    required this.name,
    required this.cpfCnpj,
    required this.email,
    required this.phone,
    required this.postalCode,
    required this.addressNumber,
  });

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
