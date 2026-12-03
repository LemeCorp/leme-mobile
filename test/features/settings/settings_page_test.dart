import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/biometric_login_usecases.dart';
import 'package:finance_app_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:finance_app_mobile/features/budget/domain/usecases/get_budget_overview_usecase.dart';
import 'package:finance_app_mobile/features/budget/presentation/controllers/budget_controller.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_plans_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_user_plan_usecase.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plan_access_controller.dart';
import 'package:finance_app_mobile/routes/app_pages.dart';
import 'package:finance_app_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../auth/auth_session_fakes.dart';
import '../budget/budget_fixtures.dart';
import '../open_finance/fakes.dart';
import '../plans/catalog_snapshot.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    final plans = CatalogPlanRepository();
    GetIt.instance
      ..registerSingleton<PlanAccessController>(
        PlanAccessController(GetUserPlanUseCase(plans), GetPlansUseCase(plans)),
      )
      ..registerFactory<BudgetController>(
        () =>
            BudgetController(GetBudgetOverviewUseCase(FakeBudgetRepository())),
      );
    registerOpenFinance(FakeOpenFinanceRepository());
  });

  tearDown(() => GetIt.instance.reset());

  testWidgets('Planejamento financeiro fica abaixo de Empréstimos e abre a '
      'tela do planejamento', (tester) async {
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

    final loans = tester.getTopLeft(find.text('Empréstimos'));
    final budget = tester.getTopLeft(find.text('Planejamento financeiro'));
    final account = tester.getTopLeft(find.text('Conta'));
    expect(budget.dy, greaterThan(loans.dy));
    expect(budget.dy, lessThan(account.dy));

    await tester.tap(find.text('Planejamento financeiro'));
    await tester.pumpAndSettle();

    expect(find.text('Valor livre para distribuir'), findsOneWidget);
  });

  testWidgets('Open Finance fica num grupo próprio entre Finanças e Conta e '
      'abre a tela de conexão', (tester) async {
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

    final budget = tester.getTopLeft(find.text('Planejamento financeiro'));
    final group = tester.getTopLeft(find.text('Conexões'));
    final openFinance = tester.getTopLeft(find.text('Open Finance'));
    final account = tester.getTopLeft(find.text('Conta'));
    expect(group.dy, greaterThan(budget.dy));
    expect(openFinance.dy, greaterThan(group.dy));
    expect(openFinance.dy, lessThan(account.dy));

    await tester.tap(find.text('Open Finance'));
    await tester.pumpAndSettle();

    expect(find.text('Client ID'), findsOneWidget);
    expect(find.text('Client Secret'), findsOneWidget);
  });

  group('Entrar com biometria', () {
    late MemoryStorage storage;
    late FakeBiometrics biometrics;

    Future<void> pumpSettings(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(420, 1500)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      storage = MemoryStorage({'user_email': 'a@b.com'});
      biometrics = FakeBiometrics();
      GetIt.instance
        ..registerSingleton<EnableBiometricLoginUseCase>(
          EnableBiometricLoginUseCase(
            storage,
            biometrics,
            LoginUseCase(FakeLoginRepository()),
          ),
        )
        ..registerSingleton<DisableBiometricLoginUseCase>(
          DisableBiometricLoginUseCase(storage),
        );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          routes: AppPages.routes,
          initialRoute: AppRoutes.settings,
        ),
      );
      await tester.pumpAndSettle();
    }

    Switch biometricSwitch(WidgetTester tester) => tester.widget<Switch>(
      find.descendant(
        of: find.widgetWithText(LemeSwitchRow, 'Entrar com biometria'),
        matching: find.byType(Switch),
      ),
    );

    testWidgets('liga pedindo a senha e a biometria, e desliga de novo', (
      tester,
    ) async {
      await pumpSettings(tester);
      expect(biometricSwitch(tester).value, isFalse);

      await tester.tap(find.byType(Switch).at(1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '123456');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(biometrics.prompts, 1);
      expect(storage.data['biometric_enabled'], 'true');
      expect(biometricSwitch(tester).value, isTrue);

      await tester.tap(find.byType(Switch).at(1));
      await tester.pumpAndSettle();

      expect(storage.data.containsKey('biometric_enabled'), isFalse);
      expect(biometricSwitch(tester).value, isFalse);
    });

    testWidgets('senha incorreta mostra o erro e mantém desligado', (
      tester,
    ) async {
      await pumpSettings(tester);

      await tester.tap(find.byType(Switch).at(1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'errada');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('Credenciais inválidas'), findsOneWidget);
      expect(biometricSwitch(tester).value, isFalse);
    });
  });
}
