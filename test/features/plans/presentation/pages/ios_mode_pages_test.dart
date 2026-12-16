import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription.dart';
import 'package:finance_app_mobile/features/plans/domain/repositories/plan_repository.dart';
import 'package:finance_app_mobile/features/plans/domain/services/payment_provider_resolver.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_plans_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_user_plan_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/apple_purchase_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plans_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/subscription_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/checkout_card_page.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/my_subscription_page.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/plans_page.dart';
import 'package:finance_app_mobile/routes/app_pages.dart';
import 'package:finance_app_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

import '../../fakes.dart';
import '../../iap_fakes.dart';

class _PlanRepository implements PlanRepository {
  Plan? userPlan;

  @override
  Future<Either<String, List<Plan>>> getPlans() async =>
      Right([freePlan, plusPlanApple, proPlanApple]);

  @override
  Future<Either<String, Plan?>> getUserPlan() async => Right(userPlan);
}

Widget _app(Widget page) => MaterialApp(theme: AppTheme.dark, home: page);

/// Telas do plano no iOS (Apple) e no Android (cartão): a decisão vem de
/// uma só pergunta, a plataforma. Sem tocar em plugin nenhum.
void main() {
  late FakeSubscriptionRepository repository;
  late _PlanRepository planRepository;
  late FakeIapService iap;

  void register(TargetPlatform platform) {
    final resolver = PaymentProviderResolver(platform: () => platform);
    GetIt.instance.registerSingleton<PaymentProviderResolver>(resolver);
    GetIt.instance.registerSingleton<ApplePurchaseController>(
      ApplePurchaseController(
        iap: iap,
        resolver: resolver,
        register: RegisterAppleTransactionUseCase(repository),
        getSubscription: GetSubscriptionUseCase(repository),
        userId: () async => 'u1',
      ),
    );
    GetIt.instance.registerSingleton<SubscriptionController>(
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
    GetIt.instance.registerSingleton<PlansController>(
      PlansController(
        GetPlansUseCase(planRepository),
        GetUserPlanUseCase(planRepository),
        GetSubscriptionUseCase(repository),
      ),
    );
  }

  setUp(() {
    repository = FakeSubscriptionRepository();
    planRepository = _PlanRepository();
    iap = FakeIapService();
  });

  tearDown(() => GetIt.instance.reset());

  Subscription appleSub() => buildSubscription(
    plan: plusPlanApple,
    source: SubscriptionSource.apple,
    manageUrl: 'https://apps.apple.com/account/subscriptions',
  );

  group('Minha assinatura', () {
    testWidgets('assinatura da Apple: só gerenciar na Apple', (tester) async {
      register(TargetPlatform.iOS);
      repository.subscriptionResult = Right(appleSub());

      await tester.pumpWidget(_app(const MySubscriptionPage()));
      await tester.pumpAndSettle();

      expect(find.text('Plano Plus'), findsOneWidget);
      expect(find.text('Gerenciar assinatura'), findsWidgets);
      expect(find.text('Cancelar assinatura'), findsNothing);
      expect(find.text('Reativar assinatura'), findsNothing);
      expect(find.text('Tentar cobrar de novo'), findsNothing);
      expect(find.text('Formas de pagamento'), findsNothing);
      expect(find.text('Atualizar cartão'), findsNothing);
    });

    testWidgets('assinatura da Apple vista no Android também só gerencia', (
      tester,
    ) async {
      register(TargetPlatform.android);
      repository.subscriptionResult = Right(appleSub());

      await tester.pumpWidget(_app(const MySubscriptionPage()));
      await tester.pumpAndSettle();

      expect(find.text('Gerenciar assinatura'), findsWidgets);
      expect(find.text('Cancelar assinatura'), findsNothing);
      expect(find.text('Formas de pagamento'), findsNothing);
    });

    testWidgets('assinatura do cartão no iOS: estado e cancelar, nada de cartão', (
      tester,
    ) async {
      register(TargetPlatform.iOS);
      repository.subscriptionResult = Right(buildSubscription());

      await tester.pumpWidget(_app(const MySubscriptionPage()));
      await tester.pumpAndSettle();

      expect(find.text('Plano Plus'), findsOneWidget);
      expect(find.text('Cancelar assinatura'), findsOneWidget);
      expect(find.text('Formas de pagamento'), findsNothing);
      expect(find.text('Mudar de plano'), findsNothing);
      expect(find.text('Atualizar cartão'), findsNothing);
      expect(find.text('Visa •••• 4242'), findsNothing);
    });

    testWidgets('Android continua igual: cartão, trocar e cancelar', (
      tester,
    ) async {
      register(TargetPlatform.android);
      repository.subscriptionResult = Right(buildSubscription());

      await tester.pumpWidget(_app(const MySubscriptionPage()));
      await tester.pumpAndSettle();

      expect(find.text('Visa •••• 4242'), findsOneWidget);
      expect(find.text('Mudar de plano'), findsOneWidget);
      expect(find.text('Formas de pagamento'), findsOneWidget);
      expect(find.text('Cancelar assinatura'), findsOneWidget);
      expect(find.text('Gerenciar assinatura'), findsNothing);
    });
  });

  group('Planos', () {
    Future<void> openPlans(WidgetTester tester) async {
      await tester.pumpWidget(_app(const PlansPage()));
      await tester.pumpAndSettle();
    }

    testWidgets('iOS mostra o preço da App Store e restaurar compras', (
      tester,
    ) async {
      register(TargetPlatform.iOS);

      await openPlans(tester);

      expect(
        find.textContaining('R\$ 12,90', findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('9,90', findRichText: true), findsNothing);
      expect(find.text('Restaurar compras'), findsOneWidget);
      expect(find.textContaining('cartão'), findsNothing);
      expect(iap.queryCalls, 1);
    });

    testWidgets('iOS com plano pago do cartão ativo não oferece comprar', (
      tester,
    ) async {
      register(TargetPlatform.iOS);
      planRepository.userPlan = plusPlanApple;
      repository.subscriptionResult = Right(
        buildSubscription(plan: plusPlanApple),
      );

      await openPlans(tester);

      expect(find.text('Restaurar compras'), findsOneWidget);
      expect(find.textContaining('Assinar'), findsNothing);
    });

    testWidgets('Android continua com cartão: sem loja e sem restaurar', (
      tester,
    ) async {
      register(TargetPlatform.android);

      await openPlans(tester);

      expect(find.text('Restaurar compras'), findsNothing);
      expect(find.textContaining('cartão'), findsOneWidget);
      expect(iap.queryCalls, 0);
      expect(iap.startCalls, 0);
    });
  });

  group('Rotas só de cartão', () {
    const cardOnly = [
      AppRoutes.checkoutHolder,
      AppRoutes.checkoutCard,
      AppRoutes.checkoutReview,
      AppRoutes.checkoutProcessing,
      AppRoutes.checkoutSuccess,
      AppRoutes.checkoutRefused,
      AppRoutes.changePlan,
      AppRoutes.paymentMethods,
      AppRoutes.addPaymentMethod,
      AppRoutes.billingHolder,
    ];

    Future<BuildContext> context(WidgetTester tester) async {
      await tester.pumpWidget(_app(const SizedBox()));
      return tester.element(find.byType(SizedBox));
    }

    testWidgets('no iOS todas caem na tela de planos', (tester) async {
      register(TargetPlatform.iOS);
      final ctx = await context(tester);

      for (final name in cardOnly) {
        expect(
          AppPages.routes[name]!(ctx),
          isA<PlansPage>(),
          reason: name,
        );
      }
    });

    testWidgets('no Android continuam as telas de cartão', (tester) async {
      register(TargetPlatform.android);
      final ctx = await context(tester);

      for (final name in cardOnly) {
        expect(
          AppPages.routes[name]!(ctx),
          isNot(isA<PlansPage>()),
          reason: name,
        );
      }
      expect(
        AppPages.routes[AppRoutes.checkoutCard]!(ctx),
        isA<CheckoutCardPage>(),
      );
    });

    testWidgets('planos e minha assinatura existem nas duas plataformas', (
      tester,
    ) async {
      register(TargetPlatform.iOS);
      final ctx = await context(tester);

      expect(AppPages.routes[AppRoutes.plans]!(ctx), isA<PlansPage>());
      expect(
        AppPages.routes[AppRoutes.mySubscription]!(ctx),
        isA<MySubscriptionPage>(),
      );
    });
  });
}
