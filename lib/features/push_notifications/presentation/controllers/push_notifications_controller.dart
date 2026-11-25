import 'dart:async';

import '../../data/datasources/push_messaging_datasource.dart';
import '../../domain/entities/push_notice.dart';
import '../../domain/usecases/device_usecases.dart';

/// Push depois do login: registra o aparelho na API (que avisa dos gastos
/// novos do Open Finance) e repassa o que chega com o app aberto, para a
/// Home recarregar. Sem push configurado, fica desligado em silêncio.
class PushNotificationsController {
  final PushMessagingDataSource _messaging;
  final RegisterDeviceUseCase _register;
  final UnregisterDeviceUseCase _unregister;

  final _notices = StreamController<PushNotice>.broadcast();
  StreamSubscription<String>? _registrations;
  StreamSubscription<PushNotice>? _messages;
  Future<void>? _starting;
  bool _listening = false;
  bool _registered = false;

  /// O FID do aparelho, quando o FCM já mandou.
  String? _deviceId;

  PushNotificationsController(
    this._messaging,
    this._register,
    this._unregister,
  );

  /// Push que chegou com o app aberto.
  Stream<PushNotice> get notices => _notices.stream;

  /// A Home chama ao abrir: liga uma vez e, se o registro na API falhou
  /// antes, tenta de novo.
  Future<void> start() =>
      _starting ??= _start().whenComplete(() => _starting = null);

  Future<void> _start() async {
    try {
      if (!_listening) {
        if (!await _messaging.initialize()) return;
        _registrations = _messaging.onRegistered.listen(_registerDevice);
        _messages = _messaging.onMessage.listen(_notices.add);
        _listening = true;
      }
      if (_registered) return;
      // O FCM já mandou o FID e a API não guardou: manda de novo.
      final known = _deviceId;
      if (known != null) return await _registerDevice(known);
      await _messaging.register();
    } on Object {
      // Push é um extra: sem ele, a sincronização da Home continua.
    }
  }

  Future<void> _registerDevice(String deviceId) async {
    _deviceId = deviceId;
    final result = await _register.execute(deviceId, _messaging.platform);
    _registered = result.isRight();
  }

  /// Ao sair do app: a API para de mandar push para este aparelho.
  Future<void> stop() async {
    await _registrations?.cancel();
    await _messages?.cancel();
    _registrations = null;
    _messages = null;
    _listening = false;
    _registered = false;
    final deviceId = _deviceId;
    _deviceId = null;
    if (deviceId == null) return;
    await _unregister.execute(deviceId);
    try {
      await _messaging.unregister();
    } on Object {
      // O aparelho sai da API de qualquer jeito.
    }
  }
}
