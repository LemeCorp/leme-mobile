import 'dart:async';

import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan_feature.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan_gate.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_plans_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_user_plan_usecase.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plan_access_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/plan_access.dart';
import 'package:finance_app_mobile/features/plans/presentation/widgets/plan_lock_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../catalog_snapshot.dart';

/// Botão que confere a trava e registra se a ação seguiu.
class _Probe extends StatelessWidget {
  final Future<bool> Function(BuildContext context) check;
  final void Function(bool allowed) onResult;

  const _Probe({required this.check, required this.onResult});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () async => onResult(await check(context)),
          child: const Text('abrir'),
        ),
      ),
    );
  }
}

void main() {
  late CatalogPlanRepository repository;

  setUp(() {
    repository = CatalogPlanRepository();
    GetIt.instance.registerSingleton<PlanAccessController>(
      PlanAccessController(
        GetUserPlanUseCase(repository),
        GetPlansUseCase(repository),
      ),
    );
  });

  tearDown(() => GetIt.instance.reset());

  Future<bool?> tapProbe(
    WidgetTester tester,
    Future<bool> Function(BuildContext context) check,
  ) async {
    bool? allowed;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: _Probe(check: check, onResult: (value) => allowed = value),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return allowed;
  }

  testWidgets('recurso do plano segue sem convite', (tester) async {
    repository.userPlan = catalogPro;

    final allowed = await tapProbe(
      tester,
      (context) => ensurePlanAccess(context, PlanGate.patrimony),
    );

    expect(allowed, isTrue);
    expect(find.text('Ver planos'), findsNothing);
  });

  testWidgets('recurso fora do plano convida para o plano que libera', (
    tester,
  ) async {
    repository.userPlan = catalogFree;

    await tapProbe(
      tester,
      (context) => ensurePlanAccess(context, PlanGate.patrimony),
    );

    expect(find.text('Disponível no plano Pro'), findsOneWidget);
    expect(
      find.textContaining(
        'Acompanhamento patrimonial não faz parte do plano Grátis',
      ),
      findsOneWidget,
    );
    expect(find.text('Ver planos'), findsOneWidget);
  });

  testWidgets('convite abre sem esperar a recarga do plano', (tester) async {
    repository.userPlan = catalogFree;
    await GetIt.instance<PlanAccessController>().load();
    final network = Completer<void>();
    repository.userPlanDelay = network.future;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: _Probe(
          check: (context) => ensurePlanAccess(context, PlanGate.patrimony),
          onResult: (_) {},
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Disponível no plano Pro'), findsOneWidget);

    network.complete();
    await tester.pumpAndSettle();
    expect(find.text('Disponível no plano Pro'), findsOneWidget);
  });

  testWidgets('recarga que libera o recurso fecha o convite e segue', (
    tester,
  ) async {
    repository.userPlan = catalogFree;
    await GetIt.instance<PlanAccessController>().load();
    final network = Completer<void>();
    repository.userPlanDelay = network.future;
    repository.userPlan = catalogPro;

    bool? allowed;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: _Probe(
          check: (context) => ensurePlanAccess(context, PlanGate.patrimony),
          onResult: (value) => allowed = value,
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Ver planos'), findsOneWidget);

    network.complete();
    await tester.pumpAndSettle();

    expect(find.text('Ver planos'), findsNothing);
    expect(allowed, isTrue);
  });

  testWidgets('no limite de cartões convida a assinar', (tester) async {
    repository.userPlan = catalogFree;

    await tapProbe(
      tester,
      (context) => ensurePlanLimit(
        context,
        PlanFeatureCode.maxCards,
        used: 1,
        message: (plan, limit) => 'Até $limit no ${plan.name}',
      ),
    );

    expect(find.text('Você chegou ao limite do Grátis'), findsOneWidget);
    expect(find.text('Até 1 no Grátis'), findsOneWidget);
  });

  testWidgets('Timão Agente fora de todos os planos mostra o convite genérico', (
    tester,
  ) async {
    repository.userPlan = catalogFree;

    await tapProbe(
      tester,
      (context) => ensurePlanAccess(context, PlanGate.aiAssistant),
    );

    expect(find.text('Recurso fora do seu plano'), findsOneWidget);
    expect(
      find.text('Timão Agente não faz parte do plano Grátis.'),
      findsOneWidget,
    );
  });

  testWidgets('abaixo do limite segue sem convite', (tester) async {
    repository.userPlan = catalogPlus;

    final allowed = await tapProbe(
      tester,
      (context) => ensurePlanLimit(
        context,
        PlanFeatureCode.maxCards,
        used: 2,
        message: (plan, limit) => '',
      ),
    );

    expect(allowed, isTrue);
  });

  testWidgets('selo mostra o plano que libera e some quando liberado', (
    tester,
  ) async {
    repository.userPlan = catalogPlus;
    await GetIt.instance<PlanAccessController>().load();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: Column(
            children: [
              PlanLockPill(gate: PlanGate.aiInsights),
              PlanLockPill(gate: PlanGate.advancedReports),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Pro'), findsOneWidget);
    expect(find.text('Plus'), findsNothing);
  });
}
