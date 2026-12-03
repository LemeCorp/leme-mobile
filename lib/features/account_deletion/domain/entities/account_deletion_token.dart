/// Token que o site pede, junto com o código enviado por e-mail, para confirmar
/// a exclusão da conta. Só vale por pouco tempo e uma vez.
class AccountDeletionToken {
  /// 8 caracteres (letras maiúsculas e números), como o servidor devolve.
  final String value;

  /// Por quanto tempo o token vale a partir de agora, segundo o servidor.
  final Duration validity;

  const AccountDeletionToken({required this.value, required this.validity});
}
