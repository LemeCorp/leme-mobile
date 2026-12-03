import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// Autenticação local do aparelho (biometria, com PIN/padrão/senha do aparelho
/// como alternativa). Fica atrás de uma interface para a lógica de sessão e as
/// telas poderem ser testadas sem o plugin.
abstract class BiometricService {
  /// O aparelho tem alguma forma de bloqueio configurada (biometria cadastrada
  /// ou PIN/padrão/senha)? Sem isso não há como confirmar quem está usando.
  Future<bool> isAvailable();

  /// Mostra o prompt do sistema. `false` se o usuário cancelar ou falhar.
  Future<bool> authenticate({required String reason});
}

class LocalAuthBiometricService implements BiometricService {
  LocalAuthBiometricService([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } on Object catch (e) {
      debugPrint('Biometria indisponível: $e');
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        // Se o prompt for interrompido (app em segundo plano), retoma ao voltar.
        persistAcrossBackgrounding: true,
      );
    } on Object catch (e) {
      // Bloqueio por excesso de tentativas, usuário cancelou etc.
      debugPrint('Falha na autenticação local: $e');
      return false;
    }
  }
}
