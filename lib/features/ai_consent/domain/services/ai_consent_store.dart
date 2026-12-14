import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/storage/secure_storage_wipe.dart';

/// Guarda, por conta, a permissão para enviar dados à IA. Sobrevive ao logout:
/// é uma escolha da pessoa, não parte da sessão.
class AiConsentStore {
  const AiConsentStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  static const _key = KeptStorageKeys.aiConsentUsers;

  Future<bool> isGranted() async =>
      (await _granted()).contains(await _userId());

  Future<void> grant() async => _save({...await _granted(), await _userId()});

  Future<void> revoke() async =>
      _save((await _granted())..remove(await _userId()));

  Future<String> _userId() async => await _storage.read(key: 'user_id') ?? '';

  Future<Set<String>> _granted() async =>
      (await _storage.read(key: _key))?.split(',').toSet() ?? {};

  Future<void> _save(Set<String> users) => users.isEmpty
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: users.join(','));
}
