import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/auth_storage_keys.dart';
import '../repositories/auth_repository.dart';

/// Avatar do usuário logado, com cópia no aparelho.
///
/// O login da API não devolve o avatar e a sessão é apagada a cada saída,
/// então na primeira vez de cada sessão ele vem de `GET /users/:id`. Depois
/// disso (inclusive quando não há avatar, guardado como vazio) usa a cópia.
/// Se a busca falhar, devolve nulo (inicial do nome) e tenta na próxima.
class SyncUserAvatarUseCase {
  final AuthRepository _repository;
  final FlutterSecureStorage _storage;

  SyncUserAvatarUseCase(this._repository, this._storage);

  Future<String?> execute() async {
    final cached = await _storage.read(key: AuthStorageKeys.userAvatar);
    if (cached != null) return cached.isEmpty ? null : cached;

    final userId = await _storage.read(key: 'user_id');
    if (userId == null) return null;

    final result = await _repository.getUser(userId);
    final user = result.fold((_) => null, (user) => user);
    if (user == null) return null;

    // O Perfil pode ter salvo um avatar novo enquanto a busca andava: a
    // resposta, mais antiga, não passa por cima dele.
    final savedMeanwhile = await _storage.read(key: AuthStorageKeys.userAvatar);
    if (savedMeanwhile != null) {
      return savedMeanwhile.isEmpty ? null : savedMeanwhile;
    }

    await _storage.write(
      key: AuthStorageKeys.userAvatar,
      value: user.avatar ?? '',
    );
    return user.avatar;
  }
}
