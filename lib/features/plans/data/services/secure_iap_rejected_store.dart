import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/services/iap_rejected_store.dart';

/// Guarda os ids recusados no armazenamento seguro. A chave sai junto com a
/// sessão (`wipeSecureStorage`), então não passa de um usuário para outro.
class SecureIapRejectedStore implements IapRejectedStore {
  SecureIapRejectedStore(this._storage);

  static const key = 'iap_rejected_transactions';
  static const _maxItems = 50;

  final FlutterSecureStorage _storage;

  @override
  Future<Set<String>> load() async {
    final raw = await _storage.read(key: key);
    if (raw == null || raw.isEmpty) return {};
    return raw.split(',').where((id) => id.isNotEmpty).toSet();
  }

  @override
  Future<void> add(String transactionId) async {
    final ids = (await load()).toList()..remove(transactionId);
    ids.add(transactionId);
    final kept = ids.length > _maxItems
        ? ids.sublist(ids.length - _maxItems)
        : ids;
    await _storage.write(key: key, value: kept.join(','));
  }

  @override
  Future<void> clear() => _storage.delete(key: key);
}
