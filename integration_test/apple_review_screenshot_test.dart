// Tela de planos do iPhone para a "Captura de tela para revisão" das
// assinaturas na App Store Connect.
//
// Não é um teste de regra: ele abre a tela real de planos (modo Apple) no
// simulador, com o catálogo de produção e os preços da App Store, e avisa o
// script `scripts/apple_review_screenshot.sh` quando cada plano está à vista
// para o simulador tirar o print. Não faz login nem chama o servidor.
//
// Rodar sempre pelo script (ele sobe o simulador, tira os prints e envia):
//   scripts/apple_review_screenshot.sh
//
// O aviso de `material.dart` obsoleto vale para o app inteiro.
// ignore_for_file: deprecated_member_use, avoid_print
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan.dart';
import 'package:finance_app_mobile/features/plans/domain/repositories/plan_repository.dart';
import 'package:finance_app_mobile/features/plans/domain/services/iap_service.dart';
import 'package:finance_app_mobile/features/plans/domain/services/payment_provider_resolver.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_plans_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_user_plan_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/apple_purchase_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plans_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/subscription_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/plans_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';

import '../test/features/plans/catalog_snapshot.dart';
import '../test/features/plans/fakes.dart';
import '../test/features/plans/iap_fakes.dart';

/// Product IDs reais das assinaturas na App Store Connect (grupo "Leme").
const _plusId = String.fromEnvironment(
  'PLUS_PRODUCT_ID',
  defaultValue: 'onKminYao7zCt1',
);
const _proId = String.fromEnvironment(
  'PRO_PRODUCT_ID',
  defaultValue: '9wUzJikfCUw2N6',
);

/// Preços cadastrados na App Store (Brasil). A loja de verdade devolveria
/// estes mesmos textos; aqui ficam fixos para o print sair sem login.
const _plusPrice = String.fromEnvironment('PLUS_PRICE', defaultValue: '5,90');
const _proPrice = String.fromEnvironment('PRO_PRICE', defaultValue: '9,90');

/// Segundos que cada plano fica parado na tela para o print.
const _holdSeconds = int.fromEnvironment('HOLD_SECONDS', defaultValue: 12);

double _raw(String price) => double.parse(price.replaceAll(',', '.'));

class _CatalogRepository implements PlanRepository {
  @override
  Future<Either<String, List<Plan>>> getPlans() async => Right([
    catalogFree,
    planWithApple(catalogPlus, _plusId),
    planWithApple(catalogPro, _proId),
  ]);

  @override
  Future<Either<String, Plan?>> getUserPlan() async => const Right(null);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('tela de planos para a revisão da Apple', (tester) async {
    final repository = FakeSubscriptionRepository();
    final iap = FakeIapService()
      ..products = [
        IapProduct(
          id: _plusId,
          title: 'Leme Plus',
          description: 'Controle automático com sincronização bancária',
          price: 'R\$ $_plusPrice',
          rawPrice: _raw(_plusPrice),
          currencyCode: 'BRL',
        ),
        IapProduct(
          id: _proId,
          title: 'Leme Pro',
          description: 'Inteligência financeira com IA e análises avançadas',
          price: 'R\$ $_proPrice',
          rawPrice: _raw(_proPrice),
          currencyCode: 'BRL',
        ),
      ];

    final getIt = GetIt.instance;
    await getIt.reset();
    final resolver = PaymentProviderResolver(platform: () => TargetPlatform.iOS);
    getIt.registerSingleton<PaymentProviderResolver>(resolver);
    final apple = ApplePurchaseController(
      iap: iap,
      resolver: resolver,
      register: RegisterAppleTransactionUseCase(repository),
      getSubscription: GetSubscriptionUseCase(repository),
      userId: () async => 'revisao-apple',
      launch: (_) async => true,
    );
    getIt.registerSingleton<ApplePurchaseController>(apple);
    getIt.registerSingleton<SubscriptionController>(
      SubscriptionController(
        GetSubscriptionUseCase(repository),
        GetPaymentHistoryUseCase(repository),
        PreviewPlanChangeUseCase(repository),
        ChangePlanUseCase(repository),
        CancelSubscriptionUseCase(repository),
        ReactivateSubscriptionUseCase(repository),
        RetryPaymentUseCase(repository),
      ),
    );
    final planRepository = _CatalogRepository();
    getIt.registerSingleton<PlansController>(
      PlansController(
        GetPlansUseCase(planRepository),
        GetUserPlanUseCase(planRepository),
        GetSubscriptionUseCase(repository),
      ),
    );

    await apple.start();
    await tester.pumpWidget(
      MaterialApp(
        title: 'Leme',
        debugShowCheckedModeBanner: false,
        theme: LiquidGlass.enabled ? AppTheme.glass : AppTheme.dark,
        home: PlansPage(openLink: (_) async => true),
      ),
    );
    await _settle(tester);

    expect(find.textContaining('R\$ $_plusPrice', findRichText: true), findsWidgets);

    await _show(tester, 'plus', 'Assinar Plus');
    await _show(tester, 'pro', 'Assinar Pro');
  });
}

/// Deixa a tela carregar e as animações terminarem (3 s em tempo real).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Rola até o botão do plano ficar perto do pé da tela (o card inteiro, com
/// nome e preço, aparece acima dele), avisa o script e segura a tela.
Future<void> _show(
  WidgetTester tester,
  String name,
  String button, {
  double alignment = 0.95,
}) async {
  final target = find.text(button);
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 30,
  );
  await Scrollable.ensureVisible(
    tester.element(target),
    alignment: alignment,
  );
  await _settle(tester);
  print('LEME_SHOT_READY:$name');
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(seconds: _holdSeconds)),
  );
  print('LEME_SHOT_DONE:$name');
}
