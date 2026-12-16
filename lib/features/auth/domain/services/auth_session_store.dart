import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/session/session_events.dart';
import '../../../../core/storage/secure_storage_wipe.dart';
import '../constants/auth_storage_keys.dart';
import '../entities/login_result.dart';

class StoredCredentials {
  const StoredCredentials({required this.login, required this.password});

  final String login;
  final String password;
}

/// Grava e apaga a sessão no armazenamento seguro do aparelho.
class AuthSessionStore {
  AuthSessionStore(this._storage);

  final FlutterSecureStorage _storage;

  /// Guarda o token e os dados do usuário de um login. Com a biometria ligada,
  /// também atualiza as credenciais guardadas (o usuário pode ter entrado com
  /// uma senha nova depois de recusar a biometria).
  Future<void> saveSession(
    LoginResult result, {
    required String login,
    required String password,
  }) async {
    final user = result.user;
    await _storage.write(key: AuthStorageKeys.accessToken, value: result.token);
    await _storage.write(key: 'user_id', value: user.id);
    await _storage.write(key: 'user_name', value: user.name);
    await _storage.write(key: 'user_email', value: user.email);
    await _storage.write(key: 'user_lastName', value: user.lastName);
    if (user.phone != null) {
      await _storage.write(key: 'user_phone', value: user.phone!);
    }
    // O login da API ainda não traz o avatar: sem ele, a Home busca uma vez.
    if (user.avatar != null) {
      await _storage.write(key: AuthStorageKeys.userAvatar, value: user.avatar);
    } else {
      await _storage.delete(key: AuthStorageKeys.userAvatar);
    }
    if (await isBiometricEnabled()) {
      await _writeCredentials(login: login, password: password);
    }
    SessionEvents.notifyStarted(user.id);
  }

  /// O app abriu já logado (token ainda válido): avisa quem espera a sessão.
  Future<void> announceRestored() async {
    SessionEvents.notifyStarted(await _storage.read(key: 'user_id'));
  }

  Future<bool> isBiometricEnabled() async =>
      await _storage.read(key: AuthStorageKeys.biometricEnabled) == 'true';

  Future<void> enableBiometric({
    required String login,
    required String password,
  }) async {
    await _writeCredentials(login: login, password: password);
    await _storage.write(key: AuthStorageKeys.biometricEnabled, value: 'true');
  }

  Future<void> disableBiometric() async {
    await _storage.delete(key: AuthStorageKeys.biometricEnabled);
    await _storage.delete(key: AuthStorageKeys.biometricLogin);
    await _storage.delete(key: AuthStorageKeys.biometricPassword);
  }

  Future<StoredCredentials?> readCredentials() async {
    final login = await _storage.read(key: AuthStorageKeys.biometricLogin);
    final password = await _storage.read(key: AuthStorageKeys.biometricPassword);
    if (login == null || password == null) return null;
    return StoredCredentials(login: login, password: password);
  }

  /// Depois de trocar a senha: mantém a renovação automática funcionando.
  /// Não faz nada se a biometria estiver desligada.
  Future<void> updateStoredPassword(String password) async {
    if (!await isBiometricEnabled()) return;
    await _storage.write(key: AuthStorageKeys.biometricPassword, value: password);
  }

  /// Apaga a sessão e o que veio com ela. Não leva junto o id da instalação
  /// (telemetria), que não é da conta.
  Future<void> clear() => wipeSecureStorage(_storage);

  Future<void> _writeCredentials({
    required String login,
    required String password,
  }) async {
    await _storage.write(key: AuthStorageKeys.biometricLogin, value: login);
    await _storage.write(key: AuthStorageKeys.biometricPassword, value: password);
  }
}
