/// Chaves do armazenamento seguro ligadas à sessão.
abstract final class AuthStorageKeys {
  static const accessToken = 'access_token';

  /// `'true'` quando o usuário ligou "Entrar com biometria" nas preferências:
  /// o app reabre pedindo a biometria em vez de e-mail e senha.
  static const biometricEnabled = 'biometric_enabled';

  /// Credenciais guardadas só com a biometria ligada, para renovar o token
  /// vencido sem o usuário digitar nada. Só são lidas depois da biometria.
  static const biometricLogin = 'biometric_login';
  static const biometricPassword = 'biometric_password';
}
