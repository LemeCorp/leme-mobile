import 'dart:math' as math;

import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/core/formatters/display_formatters.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_allocation.dart';
import 'package:finance_app_mobile/features/budget/domain/entities/budget_plan.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/get_budget_overview_usecase.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/save_budget_usecase.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/suggest_budget_usecase.dart';
import 'package:finance_app_mobile/features/budget/presentation/controllers/budget_controller.dart';
import 'package:finance_app_mobile/features/budget/presentation/controllers/budget_editor_controller.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_plans_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_user_plan_usecase.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plan_access_controller.dart';
import 'package:finance_app_mobile/routes/app_pages.dart';
import 'package:finance_app_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

import '../../../plans/catalog_snapshot.dart';
import '../../budget_fixtures.dart';

void main() {
  late FakeBudgetRepository repository;
  late CatalogPlanRepository plans;
  late PlanAccessController access;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({
      'user_id': 'u1',
      'ai_consent_users': 'u1',
    });
    repository = FakeBudgetRepository();
    plans = CatalogPlanRepository()..userPlan = catalogPro;
    access = PlanAccessController(
      GetUserPlanUseCase(plans),
      GetPlansUseCase(plans),
    );
    await access.load();

    GetIt.instance
      ..registerSingleton<PlanAccessController>(access)
      ..registerFactory<BudgetController>(
        () => BudgetController(GetBudgetOverviewUseCase(repository)),
      )
      ..registerFactory<BudgetEditorController>(
        () => BudgetEditorController(
          SaveBudgetUseCase(repository),
          SuggestBudgetUseCase(repository),
        ),
      );
  });

  tearDown(() => GetIt.instance.reset());

  /// Sobe a tela pelas rotas reais do app, em altura suficiente para a lista
  /// inteira, com uma tela anterior para o voltar.
  Future<void> openBudget(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(420, 1500)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        routes: AppPages.routes,
        initialRoute: AppRoutes.budget,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openEditor(WidgetTester tester) async {
    await openBudget(tester);
    await tester.tap(find.text('Distribuir valor livre').hitTestable());
    await tester.pumpAndSettle();
  }

  Future<void> typeAmount(WidgetTester tester, int index, String digits) async {
    await tester.enterText(find.byType(TextField).at(index), digits);
    await tester.pump();
  }

  bool canSave(WidgetTester tester) => tester
      .widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Salvar planejamento'),
          matching: find.byType(ElevatedButton),
        ),
      )
      .enabled;

  group('BudgetPage', () {
    testWidgets('sem planejamento mostra o valor livre e a conta', (
      tester,
    ) async {
      await openBudget(tester);

      expect(find.text('Valor livre para distribuir'), findsOneWidget);
      expect(find.text('Distribuir valor livre'), findsOneWidget);
      expect(find.text('Salário'), findsOneWidget);
      expect(find.text('Meta de economia'), findsOneWidget);
      expect(find.text('Contas fixas'), findsOneWidget);
      expect(find.text('Parcelas'), findsOneWidget);
      expect(find.text('Gastos já lançados'), findsOneWidget);
      // Sem empréstimos no ciclo, a linha não aparece.
      expect(find.text('Empréstimos'), findsNothing);
    });

    testWidgets('sem salário leva para Renda e metas', (tester) async {
      repository.overviewResult = const Left(
        ApiFailure('Informe seu salário', code: 'INCOME_REQUIRED'),
      );

      await openBudget(tester);

      expect(find.text('Informe seu salário'), findsOneWidget);
      expect(find.text('Ir para Renda e metas'), findsOneWidget);
    });

    testWidgets('sem valor livre não oferece distribuir', (tester) async {
      repository.overviewResult = Right(
        overviewOf(overviewJson(distributable: 0, availableWithoutGoal: 250)),
      );

      await openBudget(tester);

      expect(find.text('Distribuir valor livre'), findsNothing);
      expect(find.text('Ajustar renda e metas'), findsOneWidget);
      expect(find.textContaining('Sem a meta, sobrariam'), findsOneWidget);
    });

    testWidgets('erro permite tentar de novo', (tester) async {
      repository.overviewResult = const Left(ApiFailure('Sem conexão'));

      await openBudget(tester);
      expect(find.text('Sem conexão'), findsOneWidget);

      repository.overviewResult = null;
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();

      expect(find.text('Valor livre para distribuir'), findsOneWidget);
    });

    testWidgets('com planejamento mostra cada situação das categorias', (
      tester,
    ) async {
      repository.overviewResult = Right(savedOverview);

      await openBudget(tester);

      expect(find.text('Ainda pode gastar'), findsOneWidget);
      expect(find.text('Sugerido pela IA'), findsOneWidget);
      expect(find.text('Acima do plano'), findsOneWidget);
      expect(find.text('Perto do limite'), findsOneWidget);
      expect(find.text('Dentro do plano'), findsNWidgets(2));
      expect(find.text('Fora do plano'), findsOneWidget);
      expect(find.text('Só compromissos do ciclo'), findsOneWidget);
      expect(find.textContaining('Passou'), findsOneWidget);
      expect(find.textContaining('por dia'), findsNWidgets(2));
      expect(find.text('Editar'), findsOneWidget);
    });

    testWidgets('mostra a divisão do plano em pizza, com legenda', (
      tester,
    ) async {
      repository.overviewResult = Right(savedOverview);

      await openBudget(tester);

      expect(find.text('Divisão do planejamento'), findsOneWidget);
      expect(find.byType(LemePieChart), findsOneWidget);
      // 1.000 de 2.700 planejados. Vestuário, sem planejado, fica de fora.
      expect(find.text('37%'), findsOneWidget);
      expect(find.text('30%'), findsOneWidget);
    });

    testWidgets('tocar numa fatia mostra o valor dela no centro', (
      tester,
    ) async {
      repository.overviewResult = Right(savedOverview);
      await openBudget(tester);

      expect(find.text('Total'), findsOneWidget);
      expect(find.text(formatMoney(2700)), findsWidgets);

      // Alimentação é a primeira fatia: vai do topo até pouco depois das 3h.
      final slice =
          tester.getCenter(find.byType(LemePieChart)) +
          Offset.fromDirection(-math.pi / 3, 52);
      await tester.tapAt(slice);
      await tester.pumpAndSettle();

      expect(find.text('Total'), findsNothing);
      expect(find.text(formatMoney(800)), findsOneWidget);

      await tester.tapAt(slice);
      await tester.pumpAndSettle();

      expect(find.text('Total'), findsOneWidget);
    });

    testWidgets('sem plano salvo não há pizza', (tester) async {
      await openBudget(tester);

      expect(find.byType(LemePieChart), findsNothing);
    });

    testWidgets('com uma categoria só não há divisão para mostrar', (
      tester,
    ) async {
      repository.overviewResult = Right(
        overviewOf(
          overviewJson(
            budget: planJson(items: [categoryJson('FOOD', planned: 100)]),
          ),
        ),
      );

      await openBudget(tester);

      expect(find.byType(LemePieChart), findsNothing);
      expect(find.text('Por categoria'), findsOneWidget);
    });

    testWidgets('categoria fora do plano não aparece como estouro', (
      tester,
    ) async {
      repository.overviewResult = Right(
        overviewOf(
          overviewJson(
            budget: planJson(
              items: [
                categoryJson(
                  'CLOTHING',
                  planned: 0,
                  spent: 80,
                  status: 'YELLOW',
                ),
              ],
            ),
          ),
        ),
      );

      await openBudget(tester);

      expect(find.text('Fora do plano'), findsOneWidget);
      expect(find.textContaining('sem planejamento'), findsOneWidget);
      expect(find.textContaining('Passou'), findsNothing);
      expect(find.text('Acima do plano'), findsNothing);
    });

    testWidgets('sem valor livre o planejamento não pode ser editado', (
      tester,
    ) async {
      repository.overviewResult = Right(
        overviewOf(
          overviewJson(
            distributable: 0,
            budget: planJson(
              items: [categoryJson('FOOD', planned: 100, spent: 100)],
            ),
          ),
        ),
      );

      await openBudget(tester);

      expect(find.text('Editar'), findsNothing);
      expect(find.textContaining('para redistribuir'), findsOneWidget);
    });
  });

  group('BudgetEditorPage', () {
    testWidgets('mostra o que falta distribuir enquanto preenche', (
      tester,
    ) async {
      await openEditor(tester);

      expect(find.text('Falta distribuir'), findsOneWidget);
      expect(canSave(tester), isFalse);
      expect(find.textContaining('já comprometidos'), findsNWidgets(2));

      await typeAmount(tester, 0, '320000');

      expect(find.text('Tudo distribuído'), findsOneWidget);
      expect(canSave(tester), isTrue);

      await typeAmount(tester, 1, '100');

      expect(find.text('Acima do valor livre'), findsOneWidget);
      expect(canSave(tester), isFalse);
    });

    testWidgets('a pizza acompanha os valores enquanto preenche', (
      tester,
    ) async {
      await openEditor(tester);

      // 1.300 comprometidos e 3.200 livres: já há o que mostrar ao abrir.
      expect(find.text('Como o plano vai ficar'), findsOneWidget);
      expect(find.text('A distribuir'), findsOneWidget);
      expect(find.text('71%'), findsOneWidget);

      await typeAmount(tester, 0, '320000');
      await tester.pumpAndSettle();

      expect(find.text('A distribuir'), findsNothing);
      expect(find.text('78%'), findsOneWidget);
      expect(find.text('22%'), findsOneWidget);
    });

    testWidgets('a fatia destacada que some não trava o centro', (
      tester,
    ) async {
      await openEditor(tester);

      // "A distribuir" é a maior fatia e termina no topo, à esquerda.
      await tester.tapAt(
        tester.getCenter(find.byType(LemePieChart)) +
            Offset.fromDirection(math.pi, 52),
      );
      await tester.pumpAndSettle();
      expect(find.text('Total'), findsNothing);

      await typeAmount(tester, 0, '320000');
      await tester.pumpAndSettle();

      expect(find.text('Total'), findsOneWidget);
    });

    testWidgets('salva, volta para o resumo e confirma', (tester) async {
      await openEditor(tester);

      await typeAmount(tester, 0, '150000');
      await tester.tap(find.text('Salvar planejamento'));
      await tester.pumpAndSettle();

      expect(repository.savedItems, const [
        BudgetAllocation(category: 'FOOD', amount: 1500),
      ]);
      expect(repository.savedSource, BudgetSource.manual);
      expect(find.text('Planejamento salvo'), findsOneWidget);
      expect(find.text('Ainda pode gastar'), findsOneWidget);
      // A resposta do PUT já traz tudo: sem nova busca.
      expect(repository.overviewCalls, 1);
    });

    testWidgets('erro ao salvar mantém o usuário no formulário', (
      tester,
    ) async {
      repository.saveResult = const Left(
        ApiFailure('O total distribuído passa do valor livre deste ciclo'),
      );
      await openEditor(tester);

      await typeAmount(tester, 0, '150000');
      await tester.tap(find.text('Salvar planejamento'));
      await tester.pumpAndSettle();

      expect(
        find.text('O total distribuído passa do valor livre deste ciclo'),
        findsOneWidget,
      );
      expect(find.text('Salvar planejamento'), findsOneWidget);
    });

    testWidgets('edição abre com o que resta em cada categoria', (
      tester,
    ) async {
      repository.overviewResult = Right(savedOverview);
      await openBudget(tester);

      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();

      expect(find.text('Distribuir valor livre'), findsOneWidget);
      expect(find.text('300,00'), findsOneWidget);
      expect(find.text('80,00'), findsOneWidget);
    });

    testWidgets('plano sem IA convida a assinar e não abre a sugestão', (
      tester,
    ) async {
      plans.userPlan = catalogPlus;
      await access.load();
      await openEditor(tester);

      expect(find.text('Pro'), findsOneWidget);

      await tester.tap(find.text('Sugerir com IA'));
      await tester.pumpAndSettle();

      expect(find.text('Disponível no plano Pro'), findsOneWidget);
      expect(find.text('Gerar sugestão'), findsNothing);
      expect(repository.suggestedCategories, isNull);
    });

    testWidgets('sugestão preenche os campos e salva como IA', (tester) async {
      await openEditor(tester);

      await tester.tap(find.text('Sugerir com IA'));
      await tester.pumpAndSettle();

      expect(find.text('Gerar sugestão'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ex.: quero focar em saúde'),
        '  Saúde  ',
      );
      await tester.tap(find.text('Gerar sugestão'));
      await tester.pumpAndSettle();

      expect(repository.suggestedPriority, 'Saúde');
      expect(repository.suggestedCategories, hasLength(11));
      expect(find.text('Gerar sugestão'), findsNothing);
      expect(find.text('Priorizei alimentação e saúde.'), findsOneWidget);
      expect(find.text('Maior gasto dos últimos ciclos'), findsOneWidget);
      expect(find.text('Restam 9 sugestões neste ciclo.'), findsOneWidget);
      expect(find.text('2.200,00'), findsOneWidget);
      expect(find.text('1.000,00'), findsOneWidget);
      expect(find.text('Tudo distribuído'), findsOneWidget);

      await tester.tap(find.text('Salvar planejamento'));
      await tester.pumpAndSettle();

      expect(repository.savedSource, BudgetSource.ai);
    });

    testWidgets('sugestão parte das categorias preenchidas', (tester) async {
      await openEditor(tester);
      await typeAmount(tester, 0, '10000');

      await tester.tap(find.text('Sugerir com IA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gerar sugestão'));
      await tester.pumpAndSettle();

      expect(repository.suggestedCategories, ['FOOD']);
    });

    testWidgets('sem categorias não dá para pedir sugestão', (tester) async {
      await openEditor(tester);
      await typeAmount(tester, 0, '10000');

      await tester.tap(find.text('Sugerir com IA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alimentação').last);
      await tester.pump();
      await tester.tap(find.text('Gerar sugestão'));
      await tester.pump();

      expect(repository.suggestedCategories, isNull);
    });

    testWidgets('limite do ciclo aparece na sheet e desliga a entrada', (
      tester,
    ) async {
      repository.suggestionResult = const Left(
        ApiFailure(
          'Você já usou as 10 sugestões da IA deste ciclo.',
          code: 'AI_LIMIT_REACHED',
        ),
      );
      await openEditor(tester);

      await tester.tap(find.text('Sugerir com IA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gerar sugestão'));
      await tester.pumpAndSettle();

      expect(
        find.text('Você já usou as 10 sugestões da IA deste ciclo.'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();

      expect(
        find.text('Você usou todas as sugestões deste ciclo'),
        findsOneWidget,
      );

      await tester.tap(find.text('Sugerir com IA'));
      await tester.pumpAndSettle();

      expect(find.text('Gerar sugestão'), findsNothing);
    });

    testWidgets('sem permissão para a IA, pergunta antes de abrir a sugestão', (
      tester,
    ) async {
      FlutterSecureStorage.setMockInitialValues({'user_id': 'u1'});
      await openEditor(tester);

      await tester.tap(find.text('Sugerir com IA'));
      await tester.pumpAndSettle();

      expect(find.text('Permitir e continuar'), findsOneWidget);
      expect(find.text('Gerar sugestão'), findsNothing);

      await tester.tap(find.text('Agora não'));
      await tester.pumpAndSettle();

      expect(find.text('Gerar sugestão'), findsNothing);
    });

    testWidgets('fechar a sheet descarta a sugestão', (tester) async {
      await openEditor(tester);
      await typeAmount(tester, 0, '10000');

      await tester.tap(find.text('Sugerir com IA'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();

      expect(find.text('100,00'), findsOneWidget);
    });
  });
}
