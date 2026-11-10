enum OpenFinanceAccountType { checking, savings, payment }

/// Conta importada pelo Open Finance a partir do ID informado.
class OpenFinanceAccount {
  final String id;
  final String institutionName;
  final OpenFinanceAccountType type;
  final String branch;
  final String number;
  final double balance;
  final DateTime updatedAt;

  const OpenFinanceAccount({
    required this.id,
    required this.institutionName,
    required this.type,
    required this.branch,
    required this.number,
    required this.balance,
    required this.updatedAt,
  });
}
