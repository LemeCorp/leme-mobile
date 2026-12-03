import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/security/biometric_service.dart';
import '../services/auth_session_store.dart';
import 'login_usecase.dart';

/// Liga "Entrar com biometria" nas preferências.
///
/// Confirma a senha (login de verdade na API) e a biometria do aparelho, e só
/// então guarda as credenciais para renovar o token vencido em silêncio.
class EnableBiometricLoginUseCase {
  EnableBiometricLoginUseCase(
    this._storage,
    this._biometrics,
    this._login,
  ) : _session = AuthSessionStore(_storage);

  final FlutterSecureStorage _storage;
  final AuthSessionStore _session;
  final BiometricService _biometrics;
  final LoginUseCase _login;

  Future<Either<String, Unit>> execute({required String password}) async {
    if (!await _biometrics.isAvailable()) {
      return const Left(
        'Este aparelho não tem biometria nem bloqueio de tela configurado.',
      );
    }

    final email = await _storage.read(key: 'user_email');
    if (email == null || email.isEmpty) {
      return const Left('Não foi possível identificar sua conta. Entre de novo.');
    }

    final login = await _login.execute(login: email, password: password);
    final loginResult = login.toNullable();
    if (loginResult == null) {
      return Left(login.getLeft().toNullable() ?? 'Senha incorreta');
    }

    final confirmed = await _biometrics.authenticate(
      reason: 'Confirme para entrar com biometria',
    );
    if (!confirmed) return const Left('Biometria não confirmada.');

    await _session.enableBiometric(login: email, password: password);
    await _session.saveSession(loginResult, login: email, password: password);
    return const Right(unit);
  }
}

class DisableBiometricLoginUseCase {
  DisableBiometricLoginUseCase(FlutterSecureStorage storage)
    : _session = AuthSessionStore(storage);

  final AuthSessionStore _session;

  Future<void> execute() => _session.disableBiometric();
}
