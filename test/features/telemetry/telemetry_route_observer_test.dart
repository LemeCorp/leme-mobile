import 'package:finance_app_mobile/di/injector.dart';
import 'package:finance_app_mobile/features/telemetry/domain/usecases/telemetry_usecases.dart';
import 'package:finance_app_mobile/features/telemetry/presentation/telemetry_route_observer.dart';
import 'package:finance_app_mobile/features/telemetry/presentation/telemetry_tracker.dart';
import 'package:finance_app_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'telemetry_fakes.dart';

void main() {
  late FakeTelemetryRepository repository;
  late TelemetryTracker tracker;
  late DateTime now;

  setUp(() {
    repository = FakeTelemetryRepository();
    now = DateTime.utc(2026, 12, 11, 12);
    tracker = TelemetryTracker(
      GetTelemetryContextUseCase(repository),
      SendTelemetryEventsUseCase(repository),
      clock: () => now,
    );
    injector.registerSingleton<TelemetryTracker>(tracker);
  });

  tearDown(() async {
    tracker.stop();
    await injector.unregister<TelemetryTracker>();
  });

  Widget app(String initialRoute) => MaterialApp(
    initialRoute: initialRoute,
    navigatorObservers: [TelemetryRouteObserver()],
    routes: {
      for (final route in [
        AppRoutes.splash,
        AppRoutes.login,
        AppRoutes.home,
        AppRoutes.plans,
        AppRoutes.checkoutCard,
      ])
        route: (_) => Scaffold(body: Text(route)),
    },
  );

  Future<List<Map<String, String>>> viewed() async {
    await tracker.flush();
    return [
      for (final batch in repository.sent)
        for (final event in batch.events) event.properties,
    ];
  }

  NavigatorState navigator(WidgetTester tester) =>
      tester.state<NavigatorState>(find.byType(Navigator));

  Future<void> step(WidgetTester tester) async {
    now = now.add(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  testWidgets('conta a tela inicial e cada tela aberta, pelo nome da rota', (
    tester,
  ) async {
    await tester.pumpWidget(app(AppRoutes.login));
    await step(tester);

    navigator(tester).pushNamed(AppRoutes.plans);
    await step(tester);
    navigator(tester).pushNamed(AppRoutes.checkoutCard);
    await step(tester);

    expect(await viewed(), [
      {'screen': '/login'},
      {'screen': '/plans'},
      {'screen': '/plans/checkout/card'},
    ]);
  });

  testWidgets('a splash não conta', (tester) async {
    await tester.pumpWidget(app(AppRoutes.splash));
    await step(tester);

    navigator(tester).pushReplacementNamed(AppRoutes.login);
    await step(tester);

    expect(await viewed(), [
      {'screen': '/login'},
    ]);
  });

  testWidgets('voltar mostra a tela anterior; fechar um diálogo, não', (
    tester,
  ) async {
    await tester.pumpWidget(app(AppRoutes.login));
    await step(tester);
    navigator(tester).pushNamed(AppRoutes.plans);
    await step(tester);

    final context = tester.element(find.text(AppRoutes.plans));
    showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(title: Text('Aviso')),
    );
    await step(tester);
    navigator(tester).pop(); // fecha o diálogo
    await step(tester);

    navigator(tester).pop(); // volta de /plans para /login
    await step(tester);

    expect(await viewed(), [
      {'screen': '/login'},
      {'screen': '/plans'},
      {'screen': '/login'},
    ]);
  });

  testWidgets('a home só conta ao voltar para ela, com a aba atual', (
    tester,
  ) async {
    await tester.pumpWidget(app(AppRoutes.login));
    await step(tester);

    // Quem abre a home é a própria página, que avisa a aba
    navigator(tester).pushReplacementNamed(AppRoutes.home);
    await step(tester);
    tracker.homeTabChanged('relatorios');
    now = now.add(const Duration(seconds: 5));

    navigator(tester).pushNamed(AppRoutes.plans);
    await step(tester);
    navigator(tester).pop();
    await step(tester);

    expect(await viewed(), [
      {'screen': '/login'},
      {'screen': '/home', 'tab': 'relatorios'},
      {'screen': '/plans'},
      {'screen': '/home', 'tab': 'relatorios'},
    ]);
  });
}
