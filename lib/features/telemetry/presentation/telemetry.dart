import 'package:flutter/foundation.dart';

import '../../../di/injector.dart';
import 'telemetry_tracker.dart';

/// Ponto de entrada da telemetria para as telas.
///
/// Nunca lança e não faz nada se a telemetria não foi montada (como nos testes
/// de widget): registrar um passo não pode derrubar o app.
abstract final class Telemetry {
  static TelemetryTracker? get _tracker =>
      injector.isRegistered<TelemetryTracker>()
      ? injector<TelemetryTracker>()
      : null;

  static void _run(void Function(TelemetryTracker tracker) action) {
    try {
      final tracker = _tracker;
      if (tracker != null) action(tracker);
    } catch (e) {
      debugPrint('Telemetria: $e');
    }
  }

  /// Chamado uma vez, depois da injeção de dependências.
  static void start() => _run((t) => t.start());

  /// [route] é a rota de `AppRoutes` ("/plans/checkout/card").
  static void screen(String route, {String? tab}) =>
      _run((t) => t.screenView(route, tab: tab));

  /// A aba da home mudou (`TelemetryHomeTabs`).
  static void homeTab(String tab) => _run((t) => t.homeTabChanged(tab));

  static void signupCompleted() => _run((t) => t.signupCompleted());

  static void loginCompleted() => _run((t) => t.loginCompleted());

  /// A trava de plano foi mostrada; [feature] é o código, como `MAX_CARDS`.
  static void paywallShown(String feature) =>
      _run((t) => t.paywallShown(feature));

  /// A conversa com o Timão Agente foi aberta.
  static void assistantOpened() => _run((t) => t.assistantOpened());

  /// Envia o que está na fila, esperando no máximo [timeout]. Use antes de
  /// apagar a sessão, para os eventos irem com o token de quem os gerou.
  static Future<void> flush({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    try {
      final tracker = _tracker;
      if (tracker == null) return;
      await tracker.flush().timeout(timeout);
    } catch (_) {}
  }
}
