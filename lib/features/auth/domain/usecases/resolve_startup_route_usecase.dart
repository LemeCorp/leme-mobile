import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/security/biometric_service.dart';
import '../services/auth_session_store.dart';
import 'check_auth_usecase.dart';
import 'login_usecase.dart';

enum StartupDestination { home, login }

/// Decide para onde o app vai ao abrir:
///
/// * Sem biometria ligada (ou aparelho sem bloqueio configurado): apaga a sessão e
///   vai para o Login.
/// * Com biometria ligada: pede a biometria. Se for cancelada/falhar, vai para o
///   Login mantendo a sessão (abrir o app de novo pede a biometria).
/// * Biometria confirmada e token válido → Home.
/// * Biometria confirmada e token vencido → refaz o login em silêncio com as
///   credenciais guardadas e vai para a Home. Se isso falhar (senha trocada,
///   conta removida...), apaga tudo e vai para o Login.
///
/// A API não tem refresh token, por isso as credenciais ficam no armazenamento
/// seguro do aparelho e só são lidas depois da biometria.
class ResolveStartupRouteUseCase {
  ResolveStartupRouteUseCase(
    FlutterSecureStorage storage,
    this._checkAuth,
    this._biometrics,
    this._login,
  ) : _session = AuthSessionStore(storage);

  final AuthSessionStore _session;
  final CheckAuthUseCase _checkAuth;
  final BiometricService _biometrics;
  final LoginUseCase _login;

  Future<StartupDestination> execute() async {
    if (!await _session.isBiometricEnabled() || !await _biometrics.isAvailable()) {
      await _session.clear();
      return StartupDestination.login;
    }

    final confirmed = await _biometrics.authenticate(
      reason: 'Confirme que é você para abrir o Leme',
    );
    if (!confirmed) return StartupDestination.login;

    if (await _checkAuth.execute()) {
      await _session.announceRestored();
      return StartupDestination.home;
    }

    return await _renewSession() ? StartupDestination.home : StartupDestination.login;
  }

  Future<bool> _renewSession() async {
    final credentials = await _session.readCredentials();
    if (credentials != null) {
      final result = await _login.execute(
        login: credentials.login,
        password: credentials.password,
      );
      final renewed = await result.fold((_) async => false, (login) async {
        await _session.saveSession(
          login,
          login: credentials.login,
          password: credentials.password,
        );
        return true;
      });
      if (renewed) return true;
    }
    await _session.clear();
    return false;
  }
}
