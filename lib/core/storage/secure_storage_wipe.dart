import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../session/session_events.dart';

/// Chaves que sobrevivem ao apagar a sessão: identificam a instalação, não a
/// conta. Sem isso, o app que pede o login a cada abertura (sem biometria)
/// viraria um aparelho novo na telemetria toda vez.
abstract final class KeptStorageKeys {
  /// Sorteado na primeira abertura (ver `features/telemetry`).
  static const telemetryAnonymousId = 'telemetry_anonymous_id';

  /// Contas que permitiram o envio de dados à IA (ver `features/ai_consent`).
  static const aiConsentUsers = 'ai_consent_users';

  static const all = [telemetryAnonymousId, aiConsentUsers];
}

/// Apaga tudo do armazenamento seguro (sessão, credenciais, avatar...) menos
/// as [KeptStorageKeys]. Use no lugar de `deleteAll()`.
Future<void> wipeSecureStorage(FlutterSecureStorage storage) async {
  final kept = <String, String>{};
  for (final key in KeptStorageKeys.all) {
    final value = await storage.read(key: key);
    if (value != null) kept[key] = value;
  }
  await storage.deleteAll();
  for (final entry in kept.entries) {
    await storage.write(key: entry.key, value: entry.value);
  }
  // Sair da conta ou perder a sessão: quem guarda estado por usuário limpa.
  SessionEvents.notifyEnded();
}
