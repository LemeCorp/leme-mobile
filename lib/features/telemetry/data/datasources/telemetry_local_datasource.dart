import 'dart:io' show Platform;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/storage/secure_storage_wipe.dart';
import '../../domain/services/telemetry_ids.dart';

class TelemetryLocalDataSource {
  final FlutterSecureStorage _storage;

  TelemetryLocalDataSource(this._storage);

  /// O id da instalação: sorteado na primeira vez e guardado. Se o
  /// armazenamento falhar, vale um id só desta abertura em vez de parar a
  /// telemetria.
  Future<String> anonymousId() async {
    const key = KeptStorageKeys.telemetryAnonymousId;
    try {
      final saved = await _storage.read(key: key);
      if (saved != null && saved.length >= 8) return saved;
    } catch (_) {}

    final created = newTelemetryId();
    try {
      await _storage.write(key: key, value: created);
    } catch (_) {}
    return created;
  }

  /// `ANDROID` ou `IOS`; `null` em qualquer outra plataforma.
  String? platform() {
    if (Platform.isAndroid) return 'ANDROID';
    if (Platform.isIOS) return 'IOS';
    return null;
  }

  /// Versão e build, como `1.0.0+4`.
  Future<String> appVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.buildNumber.isEmpty
        ? info.version
        : '${info.version}+${info.buildNumber}';
  }
}
