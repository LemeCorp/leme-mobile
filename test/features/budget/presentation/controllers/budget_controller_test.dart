import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/get_budget_overview_usecase.dart';
import 'package:finance_app_mobile/features/budget/presentation/controllers/budget_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../budget_fixtures.dart';

void main() {
  late FakeBudgetRepository repository;
  late BudgetController controller;

  setUp(() {
    repository = FakeBudgetRepository();
    controller = BudgetController(GetBudgetOverviewUseCase(repository));
  });

  test('carrega o resumo', () async {
    await controller.load();

    expect(controller.status, BudgetPageStatus.success);
    expect(controller.overview?.distributable, 3200);
  });

  test('salário não informado tem estado próprio', () async {
    repository.overviewResult = const Left(
      ApiFailure('Informe seu salário', code: 'INCOME_REQUIRED'),
    );

    await controller.load();

    expect(controller.status, BudgetPageStatus.incomeRequired);
    expect(controller.overview, isNull);
  });

  test('erro ao atualizar mantém o que já estava na tela', () async {
    await controller.load();
    repository.overviewResult = const Left(ApiFailure('Sem conexão'));

    await controller.load();

    expect(controller.status, BudgetPageStatus.error);
    expect(controller.errorMessage, 'Sem conexão');
    expect(controller.overview, isNotNull);
  });

  test('aplica o resumo salvo sem buscar de novo', () async {
    await controller.load();

    controller.applySaved(savedOverview);

    expect(controller.overview, savedOverview);
    expect(repository.overviewCalls, 1);
  });

  test('resposta depois de sair da tela é ignorada', () async {
    final pending = controller.load();
    controller.dispose();

    await expectLater(pending, completes);
  });
}
