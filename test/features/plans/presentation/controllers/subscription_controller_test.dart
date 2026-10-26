import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan_change.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription_payment.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/subscription_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../fakes.dart';

void main() {
  late FakeSubscriptionRepository repository;
  late SubscriptionController controller;

  setUp(() {
    repository = FakeSubscriptionRepository();
    controller = SubscriptionController(
      GetSubscriptionUseCase(repository),
      GetPaymentHistoryUseCase(repository),
      PreviewPlanChangeUseCase(repository),
      ChangePlanUseCase(repository),
      CancelSubscriptionUseCase(repository),
      ReactivateSubscriptionUseCase(repository),
      RetryPaymentUseCase(repository),
    );
  });

  test('load sem assinatura = plano Free', () async {
    await controller.load();

    expect(controller.status, SubscriptionLoadStatus.success);
    expect(controller.subscription, isNull);
  });

  test('cancel envia o motivo e atualiza a assinatura', () async {
    repository.cancelResult = Right(
      buildSubscription(status: SubscriptionStatus.canceled),
    );

    final success = await controller.cancel(reason: 'Não estou usando');

    expect(success, isTrue);
    expect(repository.lastCancelReason, 'Não estou usando');
    expect(controller.subscription?.isCanceled, isTrue);
  });

  test(
    'scheduleDowngrade guarda a assinatura com a mudança agendada',
    () async {
      final scheduled = ScheduledChange(
        id: 'chg-1',
        type: PlanChangeType.downgrade,
        toPlan: plusPlan,
        effectiveAt: DateTime(2026, 11, 26),
      );
      repository.changePlanResult = Right(
        PlanChangeResult(
          type: PlanChangeType.downgrade,
          applied: false,
          subscription: buildSubscription(
            plan: proPlan,
            scheduledChange: scheduled,
          ),
        ),
      );

      final success = await controller.scheduleDowngrade(plusPlan.id);

      expect(success, isTrue);
      expect(controller.subscription?.hasScheduledDowngrade, isTrue);
    },
  );

  test('retryPayment que continua pendente é tratado como recusa', () async {
    repository.retryResult = Right(
      buildSubscription(
        status: SubscriptionStatus.pastDue,
        openPayment: buildPayment(
          status: PaymentStatus.failed,
          failureReason: 'Cartão bloqueado',
        ),
      ),
    );

    final success = await controller.retryPayment();

    expect(success, isFalse);
    expect(controller.errorMessage, 'Cartão bloqueado');
  });

  test('erro da API fica disponível com o código', () async {
    repository.cancelResult = const Left(
      ApiFailure(
        'Sua assinatura já está cancelada',
        code: 'SUBSCRIPTION_CANCELED',
      ),
    );

    final success = await controller.cancel();

    expect(success, isFalse);
    expect(controller.failure?.code, 'SUBSCRIPTION_CANCELED');
    expect(controller.isBusy, isFalse);
  });
}
