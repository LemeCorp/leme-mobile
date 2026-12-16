import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/plan_change.dart';
import '../entities/subscription.dart';
import '../entities/subscription_payment.dart';
import '../repositories/subscription_repository.dart';

class GetSubscriptionUseCase {
  final SubscriptionRepository _repository;

  GetSubscriptionUseCase(this._repository);

  Future<Either<ApiFailure, Subscription?>> call() =>
      _repository.getSubscription();
}

class SubscribeUseCase {
  final SubscriptionRepository _repository;

  SubscribeUseCase(this._repository);

  Future<Either<ApiFailure, Subscription>> call({
    required String planId,
    String? paymentMethodId,
  }) => _repository.subscribe(planId: planId, paymentMethodId: paymentMethodId);
}

class PreviewPlanChangeUseCase {
  final SubscriptionRepository _repository;

  PreviewPlanChangeUseCase(this._repository);

  Future<Either<ApiFailure, PlanChangePreview>> call(String planId) =>
      _repository.previewChange(planId);
}

class ChangePlanUseCase {
  final SubscriptionRepository _repository;

  ChangePlanUseCase(this._repository);

  Future<Either<ApiFailure, PlanChangeResult>> call(String planId) =>
      _repository.changePlan(planId);
}

class CancelSubscriptionUseCase {
  final SubscriptionRepository _repository;

  CancelSubscriptionUseCase(this._repository);

  Future<Either<ApiFailure, Subscription?>> call({String? reason}) =>
      _repository.cancel(reason: reason);
}

class ReactivateSubscriptionUseCase {
  final SubscriptionRepository _repository;

  ReactivateSubscriptionUseCase(this._repository);

  Future<Either<ApiFailure, Subscription?>> call() => _repository.reactivate();
}

class RetryPaymentUseCase {
  final SubscriptionRepository _repository;

  RetryPaymentUseCase(this._repository);

  Future<Either<ApiFailure, Subscription>> call({String? paymentMethodId}) =>
      _repository.retryPayment(paymentMethodId: paymentMethodId);
}

class RegisterAppleTransactionUseCase {
  final SubscriptionRepository _repository;

  RegisterAppleTransactionUseCase(this._repository);

  Future<Either<ApiFailure, Subscription>> call({
    required String productId,
    required String transactionId,
    required String signedTransaction,
  }) => _repository.registerAppleTransaction(
    productId: productId,
    transactionId: transactionId,
    signedTransaction: signedTransaction,
  );
}

class GetPaymentHistoryUseCase {
  final SubscriptionRepository _repository;

  GetPaymentHistoryUseCase(this._repository);

  Future<Either<ApiFailure, List<SubscriptionPayment>>> call() =>
      _repository.getPayments();
}
