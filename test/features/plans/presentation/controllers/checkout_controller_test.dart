import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan_change.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription_payment.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/billing_usecases.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/checkout_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../fakes.dart';

void main() {
  late FakeSubscriptionRepository repository;
  late CheckoutController controller;

  setUp(() {
    repository = FakeSubscriptionRepository();
    controller = CheckoutController(
      GetBillingCustomerUseCase(repository),
      SaveBillingCustomerUseCase(repository),
      SubscribeUseCase(repository),
      ChangePlanUseCase(repository),
      GetSubscriptionUseCase(repository),
      wait: (_) async {},
      pollAttempts: 3,
    );
    controller.startSubscribe(plusPlan, currentPlan: freePlan);
    controller.selectPaymentMethod(visa);
  });

  group('assinar', () {
    test('aprovado na hora vai para sucesso, com o cartão escolhido', () async {
      repository.subscribeResult = Right(buildSubscription());

      await controller.confirm();

      expect(controller.status, CheckoutStatus.success);
      expect(repository.lastSubscribePlanId, plusPlan.id);
      expect(repository.lastSubscribePaymentMethodId, visa.id);
      expect(repository.getSubscriptionCalls, 0);
    });

    test('402 PAYMENT_REFUSED vai para a tela de recusa', () async {
      repository.subscribeResult = const Left(
        ApiFailure('Transação não autorizada', code: 'PAYMENT_REFUSED'),
      );

      await controller.confirm();

      expect(controller.status, CheckoutStatus.refused);
      expect(controller.failure?.message, 'Transação não autorizada');
    });

    test('PENDING consulta a assinatura até ficar ativa', () async {
      repository.subscribeResult = Right(
        buildSubscription(status: SubscriptionStatus.pending, hasAccess: false),
      );
      repository.subscriptionQueue.addAll([
        Right(
          buildSubscription(
            status: SubscriptionStatus.pending,
            hasAccess: false,
          ),
        ),
        Right(buildSubscription()),
      ]);

      await controller.confirm();

      expect(controller.status, CheckoutStatus.success);
      expect(repository.getSubscriptionCalls, 2);
    });

    test('PENDING com a 1ª cobrança recusada vai para recusa', () async {
      repository.subscribeResult = Right(
        buildSubscription(status: SubscriptionStatus.pending, hasAccess: false),
      );
      repository.subscriptionQueue.add(
        Right(
          buildSubscription(
            status: SubscriptionStatus.pending,
            hasAccess: false,
            openPayment: buildPayment(
              status: PaymentStatus.failed,
              failureReason: 'Saldo insuficiente',
            ),
          ),
        ),
      );

      await controller.confirm();

      expect(controller.status, CheckoutStatus.refused);
      expect(controller.failure?.message, 'Saldo insuficiente');
    });

    test('timeout consulta o servidor e termina em análise', () async {
      repository.subscribeResult = const Left(
        ApiFailure('demorou', code: ApiFailure.networkTimeout),
      );
      repository.subscriptionResult = Right(
        buildSubscription(status: SubscriptionStatus.pending, hasAccess: false),
      );

      await controller.confirm();

      expect(controller.status, CheckoutStatus.pending);
      expect(repository.getSubscriptionCalls, 3);
    });

    test('outros erros não consultam e ficam como erro', () async {
      repository.subscribeResult = const Left(
        ApiFailure('Você já tem uma assinatura', code: 'ALREADY_SUBSCRIBED'),
      );

      await controller.confirm();

      expect(controller.status, CheckoutStatus.error);
      expect(repository.getSubscriptionCalls, 0);
    });
  });

  group('upgrade', () {
    final preview = PlanChangePreview(
      type: PlanChangeType.upgrade,
      fromPlan: plusPlan,
      toPlan: proPlan,
      newPrice: 19.9,
      proration: 8.5,
      remainingDays: 26,
      effectiveAt: DateTime(2026, 10, 30),
    );

    setUp(() => controller.startUpgrade(preview, card: visa));

    test('cobra o proporcional', () {
      expect(controller.isUpgrade, isTrue);
      expect(controller.chargedToday, 8.5);
    });

    test('aplicado na hora vai para sucesso', () async {
      repository.changePlanResult = Right(
        PlanChangeResult(
          type: PlanChangeType.upgrade,
          applied: true,
          subscription: buildSubscription(plan: proPlan),
        ),
      );

      await controller.confirm();

      expect(controller.status, CheckoutStatus.success);
    });

    test('pagamento em análise espera o plano mudar', () async {
      repository.changePlanResult = Right(
        PlanChangeResult(
          type: PlanChangeType.upgrade,
          applied: false,
          subscription: buildSubscription(),
        ),
      );
      repository.subscriptionQueue.add(Right(buildSubscription(plan: proPlan)));

      await controller.confirm();

      expect(controller.status, CheckoutStatus.success);
    });
  });

  test('pedido de novo cartão é lido uma vez', () {
    controller.requestNewCard();
    expect(controller.consumeNewCardRequest(), isTrue);
    expect(controller.consumeNewCardRequest(), isFalse);
  });
}
