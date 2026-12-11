import 'package:flutter/widgets.dart';

import '../../../routes/app_routes.dart';
import 'telemetry.dart';

/// Conta cada tela aberta pelo nome da rota. Só páginas com nome: diálogos e
/// sheets não são telas.
class TelemetryRouteObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _view(route, returning: false);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _view(newRoute, returning: false);

  /// Voltar também mostra uma tela, mas só se quem saiu era uma página: fechar
  /// um sheet não muda de tela.
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute && route.settings.name != null) {
      _view(previousRoute, returning: true);
    }
  }

  void _view(Route<dynamic>? route, {required bool returning}) {
    final name = route is PageRoute ? route.settings.name : null;
    if (name == null || name == AppRoutes.splash) return;
    // A home avisa sozinha, com a aba. Ao voltar para ela, vale a aba atual.
    if (name == AppRoutes.home && !returning) return;
    Telemetry.screen(name);
  }
}
