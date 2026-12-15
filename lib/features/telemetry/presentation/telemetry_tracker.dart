import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpdart/fpdart.dart';

import '../domain/constants/telemetry_events.dart';
import '../domain/entities/telemetry_context.dart';
import '../domain/entities/telemetry_delivery.dart';
import '../domain/entities/telemetry_event.dart';
import '../domain/services/telemetry_ids.dart';
import '../domain/usecases/telemetry_usecases.dart';

/// Registra os passos do usuário e os envia ao backend em lotes.
///
/// Feito para nunca atrapalhar o app: `track` e os atalhos devolvem na hora, o
/// envio roda em segundo plano, falhas viram nova tentativa mais tarde e
/// nenhum erro sobe para quem chamou. A fila fica só na memória: o que ainda
/// não saiu quando o sistema encerra o app se perde, por isso o lote também
/// sai quando o app vai para o segundo plano.
class TelemetryTracker with WidgetsBindingObserver {
  TelemetryTracker(
    this._getContext,
    this._send, {
    DateTime Function()? clock,
    this.flushInterval = const Duration(seconds: 15),
  }) : _clock = clock ?? DateTime.now,
       _sessionId = newTelemetryId();

  /// Tempo em segundo plano depois do qual voltar ao app é uma sessão nova.
  static const sessionTimeout = Duration(minutes: 30);

  /// Até onde a fila cresce sem rede: passando disso, os mais antigos caem.
  static const maxQueued = 500;

  /// O backend aceita até 50 eventos por envio.
  static const batchSize = 50;

  /// Com esta quantidade na fila, o envio não espera o intervalo.
  static const flushThreshold = 20;

  /// O backend descarta eventos com mais de 7 dias.
  static const maxEventAge = Duration(days: 6);

  static final _screenPattern = RegExp(r'^/[a-z0-9\-/]{0,79}$');
  static final _tabPattern = RegExp(r'^[a-z0-9_]{1,30}$');
  static final _featurePattern = RegExp(r'^[A-Z][A-Z0-9_]{0,49}$');

  final GetTelemetryContextUseCase _getContext;
  final SendTelemetryEventsUseCase _send;
  final DateTime Function() _clock;
  final Duration flushInterval;

  final List<TelemetryEvent> _queue = [];
  String _sessionId;
  Future<TelemetryContext?>? _contextLoad;
  Future<void>? _inFlight;
  Timer? _timer;
  DateTime? _pausedAt;
  int _failures = 0;
  bool _disabled = false;
  bool _started = false;
  String? _lastScreenKey;
  DateTime? _lastScreenAt;

  /// Aba da home em uso: a home não é uma rota por aba, então ela avisa a troca
  /// e quem volta para ela (vindo de outra tela) herda a aba atual.
  String currentHomeTab = TelemetryHomeTabs.inicio;

  /// Eventos esperando envio (para os testes).
  int get pending => _queue.length;

  String get sessionId => _sessionId;

  /// Liga a telemetria: registra o ciclo de vida do app e conta a abertura.
  void start() {
    if (_started || _disabled) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    track(TelemetryEvents.appOpen);
  }

  void stop() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timer = null;
    _started = false;
  }

  void track(String name, {Map<String, String> properties = const {}}) {
    if (_disabled) return;
    _queue.add(
      TelemetryEvent(
        id: newTelemetryId(),
        name: name,
        sessionId: _sessionId,
        occurredAt: _clock(),
        properties: properties,
      ),
    );
    if (_queue.length > maxQueued) {
      _queue.removeRange(0, _queue.length - maxQueued);
    }
    if (_queue.length >= flushThreshold && _failures == 0) {
      unawaited(flush());
    } else {
      _schedule(flushInterval);
    }
  }

  /// Tela aberta. A home leva a aba (a atual, se não vier uma).
  void screenView(String route, {String? tab}) {
    if (!_screenPattern.hasMatch(route)) return;
    var screenTab = tab;
    if (route == '/home') screenTab ??= currentHomeTab;
    if (screenTab != null && !_tabPattern.hasMatch(screenTab)) {
      screenTab = null;
    }

    // Duas chamadas para a mesma tela em seguida (o observador de rotas e a
    // própria página) contam uma vez só.
    final now = _clock();
    final key = '$route|${screenTab ?? ''}';
    if (key == _lastScreenKey &&
        _lastScreenAt != null &&
        now.difference(_lastScreenAt!) < const Duration(seconds: 1)) {
      return;
    }
    _lastScreenKey = key;
    _lastScreenAt = now;

    track(
      TelemetryEvents.screenView,
      properties: {'screen': route, 'tab': ?screenTab},
    );
  }

  void homeTabChanged(String tab) {
    currentHomeTab = tab;
    screenView('/home', tab: tab);
  }

  void signupCompleted() => track(TelemetryEvents.signupCompleted);

  void loginCompleted() => track(TelemetryEvents.loginCompleted);

  /// [feature] é o código do recurso que a trava protege, como `MAX_CARDS`.
  void paywallShown(String feature) {
    if (!_featurePattern.hasMatch(feature)) return;
    track(TelemetryEvents.paywallShown, properties: {'feature': feature});
  }

  /// A conversa com o Timão Agente foi aberta (sem nada do que se digita).
  void assistantOpened() => track(TelemetryEvents.assistantOpened);

  /// Envia o que está na fila. Quem chama pode esperar (antes de sair da
  /// conta, para os eventos irem com o token certo) ou ignorar o resultado.
  Future<void> flush() {
    if (_disabled) return Future.value();
    return _inFlight ??= _drain().whenComplete(() => _inFlight = null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        _pausedAt = _clock();
        unawaited(flush());
      case AppLifecycleState.resumed:
        final pausedAt = _pausedAt;
        _pausedAt = null;
        if (pausedAt != null &&
            _clock().difference(pausedAt) >= sessionTimeout) {
          _sessionId = newTelemetryId();
          track(TelemetryEvents.appOpen);
        }
      default:
        break;
    }
  }

  Future<TelemetryContext?> _loadContext() {
    return _contextLoad ??= _getContext.execute().then(
      (result) => result.fold((_) {
        // Aparelho sem suporte: desliga de vez e esquece a fila.
        _disabled = true;
        _queue.clear();
        return null;
      }, (context) => context),
    );
  }

  Future<void> _drain() async {
    _timer?.cancel();
    _timer = null;

    final context = await _loadContext();
    if (context == null) return;

    while (_queue.isNotEmpty) {
      final oldest = _clock().subtract(maxEventAge);
      _queue.removeWhere((event) => event.occurredAt.isBefore(oldest));
      if (_queue.isEmpty) return;

      final sessionId = _queue.first.sessionId;
      final batch = <TelemetryEvent>[];
      for (final event in _queue) {
        if (event.sessionId != sessionId || batch.length == batchSize) break;
        batch.add(event);
      }

      Either<String, TelemetryDelivery> result;
      try {
        result = await _send.execute(
          context: context,
          sessionId: sessionId,
          events: batch,
        );
      } catch (e) {
        result = Left('Erro: $e');
      }

      if (result.isLeft()) {
        _failures = math.min(_failures + 1, 5);
        _timer?.cancel();
        _timer = Timer(_backoff(), _onTimer);
        return;
      }

      _failures = 0;
      final sent = {for (final event in batch) event.id};
      _queue.removeWhere((event) => sent.contains(event.id));
    }
  }

  /// 30 s, 1 min, 2 min, 4 min e, daí em diante, 5 min.
  Duration _backoff() =>
      Duration(seconds: math.min(300, 30 * (1 << (_failures - 1))));

  void _schedule(Duration delay) {
    _timer ??= Timer(delay, _onTimer);
  }

  void _onTimer() {
    _timer = null;
    unawaited(flush());
  }
}
