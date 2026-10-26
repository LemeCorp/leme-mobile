/// Dados digitados do cartão. Vivem só em memória até serem enviados para
/// tokenização; nunca são gravados no aparelho.
class CardInput {
  final String number;
  final String holderName;
  final int expiryMonth;
  final int expiryYear;
  final String cvv;
  final bool isDefault;

  const CardInput({
    required this.number,
    required this.holderName,
    required this.expiryMonth,
    required this.expiryYear,
    required this.cvv,
    this.isDefault = true,
  });
}
