import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/get_budget_overview_usecase.dart';
import 'package:finance_app_mobile/features/budget/presentation/controllers/budget_controller.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_plans_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_user_plan_usecase.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plan_access_controller.dart';
import 'package:finance_app_mobile/features/support/domain/entities/support_conversation.dart';
import 'package:finance_app_mobile/features/support/domain/entities/support_send_result.dart';
import 'package:finance_app_mobile/features/support/domain/repositories/support_repository.dart';
import 'package:finance_app_mobile/features/support/domain/usecases/support_usecases.dart';
import 'package:finance_app_mobile/features/support/presentation/controllers/support_controller.dart';
import 'package:finance_app_mobile/features/support/presentation/pages/support_page.dart';
import 'package:finance_app_mobile/routes/app_pages.dart';
import 'package:finance_app_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

import '../budget/budget_fixtures.dart';
import '../open_finance/fakes.dart';
import '../plans/catalog_snapshot.dart';

/// Usuário sem plano pago: o backend recusa e a tela mostra o estado bloqueado.
class _FreePlanSupportRepository implements SupportRepository {
  int getCalls = 0;
  int sendCalls = 0;

  @override
  Future<Either<ApiFailure, SupportConversation?>> getConversation() async {
    getCalls++;
    return const Left(
      ApiFailure(
        'O suporte ao cliente está disponível apenas nos planos pagos.',
        code: 'SUPPORT_REQUIRES_PAID_PLAN',
        statusCode: 403,
      ),
    );
  }

  @override
  Future<Either<ApiFailure, SupportSendResult>> sendMessage(String text) async {
    sendCalls++;
    return const Left(
      ApiFailure(
        'O suporte ao cliente está disponível apenas nos planos pagos.',
        code: 'SUPPORT_REQUIRES_PAID_PLAN',
        statusCode: 403,
      ),
    );
  }

  @override
  Future<Either<ApiFailure, void>> markRead() async => const Right(null);
}

void main() {
  late _FreePlanSupportRepository supportRepository;
  late SupportController supportController;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'user_id': 'user-1'});
    supportRepository = _FreePlanSupportRepository();
    supportController = SupportController(
      GetSupportConversationUseCase(supportRepository),
      SendSupportMessageUseCase(supportRepository),
      MarkSupportReadUseCase(supportRepository),
    );
    final plans = CatalogPlanRepository();
    GetIt.instance
      ..registerSingleton<PlanAccessController>(
        PlanAccessController(GetUserPlanUseCase(plans), GetPlansUseCase(plans)),
      )
      ..registerFactory<BudgetController>(
        () =>
            BudgetController(GetBudgetOverviewUseCase(FakeBudgetRepository())),
      )
      ..registerSingleton<SupportController>(supportController);
    registerOpenFinance(FakeOpenFinanceRepository());
  });

  tearDown(() {
    supportController.stopPolling();
    supportController.dispose();
    GetIt.instance.reset();
  });

  testWidgets('Configurações > Conta: "Suporte ao cliente" fica perto de '
      '"Plano de assinatura" e abre a tela de suporte', (tester) async {
    tester.view
      ..physicalSize = const Size(420, 1500)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        routes: AppPages.routes,
        initialRoute: AppRoutes.settings,
      ),
    );
    await tester.pumpAndSettle();

    expect(AppRoutes.support, '/support');
    final plan = tester.getTopLeft(find.text('Plano de assinatura'));
    final support = tester.getTopLeft(find.text('Suporte ao cliente'));
    final changePassword = tester.getTopLeft(find.text('Alterar senha'));
    expect(support.dy, greaterThan(plan.dy));
    expect(support.dy, lessThan(changePassword.dy));
    expect(find.text('Fale com nosso time'), findsOneWidget);

    await tester.tap(find.text('Suporte ao cliente'));
    await tester.pumpAndSettle();

    expect(find.byType(SupportPage), findsOneWidget);
    expect(supportRepository.getCalls, 1);
    expect(supportRepository.sendCalls, 0);
    expect(find.text('Suporte exclusivo para assinantes'), findsOneWidget);
    expect(find.text('Ver planos'), findsOneWidget);
  });
}
