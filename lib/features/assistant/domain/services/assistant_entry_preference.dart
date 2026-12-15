import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../presentation/widgets/assistant_view_models.dart';

/// Última escolha do "+" (Manual ou Timão), guardada no aparelho no mesmo
/// armazenamento das outras preferências do app. Sai junto com a sessão.
class AssistantEntryPreference {
  static const storageKey = 'assistant_entry_mode';

  final FlutterSecureStorage _storage;

  AssistantEntryPreference(this._storage);

  /// `null` na primeira vez (ou se a leitura falhar): o "+" abre no formulário
  /// manual, e a chave Manual | Timão do topo do sheet troca de lado.
  Future<AssistantEntryMode?> read() async {
    try {
      final value = await _storage.read(key: storageKey);
      for (final mode in AssistantEntryMode.values) {
        if (mode.name == value) return mode;
      }
    } catch (_) {}
    return null;
  }

  Future<void> save(AssistantEntryMode mode) async {
    try {
      await _storage.write(key: storageKey, value: mode.name);
    } catch (_) {}
  }
}
