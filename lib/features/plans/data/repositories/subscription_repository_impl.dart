import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/billing_customer.dart';
import '../../domain/entities/card_input.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/plan_change.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/entities/subscription_payment.dart';
import '../../domain/repositories/subscription_repository.dart';
import '../datasources/subscription_remote_datasource.dart';
import '../models/billing_customer_model.dart';

class SubscriptionRepositoryImpl implements SubscriptionRepository {
  final SubscriptionRemoteDataSource _remoteDataSource;

  SubscriptionRepositoryImpl(this._remoteDataSource);

  Future<Either<ApiFailure, T>> _run<T>(
    Future<T> Function() action,
    String fallback,
  ) async {
    try {
      return Right(await action());
    } catch (e) {
      return Left(ApiFailure.from(e, fallback: fallback));
    }
  }

  @override
  Future<Either<ApiFailure, BillingCustomer?>> getBillingCustomer() => _run(
    () async => (await _remoteDataSource.getBillingCustomer())?.toEntity(),
    'Erro ao carregar os dados do titular',
  );

  @override
  Future<Either<ApiFailure, BillingCustomer>> saveBillingCustomer(
    BillingCustomer customer,
  ) => _run(
    () async => (await _remoteDataSource.saveBillingCustomer(
      BillingCustomerModel.fromEntity(customer),
    )).toEntity(),
    'Erro ao salvar os dados do titular',
  );

  @override
  Future<Either<ApiFailure, List<PaymentMethod>>> getPaymentMethods() => _run(
    () async => (await _remoteDataSource.getPaymentMethods())
        .map((m) => m.toEntity())
        .toList(),
    'Erro ao carregar os cartões',
  );

  @override
  Future<Either<ApiFailure, PaymentMethod>> addPaymentMethod(CardInput card) =>
      _run(
        () async => (await _remoteDataSource.addPaymentMethod(card)).toEntity(),
        'Erro ao adicionar o cartão',
      );

  @override
  Future<Either<ApiFailure, List<PaymentMethod>>> setDefaultPaymentMethod(
    String id,
  ) => _run(
    () async => (await _remoteDataSource.setDefaultPaymentMethod(
      id,
    )).map((m) => m.toEntity()).toList(),
    'Erro ao trocar o cartão padrão',
  );

  @override
  Future<Either<ApiFailure, Unit>> removePaymentMethod(String id) =>
      _run(() async {
        await _remoteDataSource.removePaymentMethod(id);
        return unit;
      }, 'Erro ao remover o cartão');

  @override
  Future<Either<ApiFailure, Subscription?>> getSubscription() => _run(
    () async => (await _remoteDataSource.getSubscription())?.toEntity(),
    'Erro ao carregar a assinatura',
  );

  @override
  Future<Either<ApiFailure, Subscription>> subscribe({
    required String planId,
    String? paymentMethodId,
  }) => _run(
    () async => (await _remoteDataSource.subscribe(
      planId: planId,
      paymentMethodId: paymentMethodId,
    )).toEntity(),
    'Erro ao assinar o plano',
  );

  @override
  Future<Either<ApiFailure, PlanChangePreview>> previewChange(String planId) =>
      _run(
        () async => (await _remoteDataSource.previewChange(planId)).toEntity(),
        'Erro ao calcular a mudança de plano',
      );

  @override
  Future<Either<ApiFailure, PlanChangeResult>> changePlan(String planId) =>
      _run(
        () async => (await _remoteDataSource.changePlan(planId)).toEntity(),
        'Erro ao mudar de plano',
      );

  @override
  Future<Either<ApiFailure, Subscription?>> cancel({String? reason}) => _run(
    () async => (await _remoteDataSource.cancel(reason: reason))?.toEntity(),
    'Erro ao cancelar a assinatura',
  );

  @override
  Future<Either<ApiFailure, Subscription?>> reactivate() => _run(
    () async => (await _remoteDataSource.reactivate())?.toEntity(),
    'Erro ao reativar a assinatura',
  );

  @override
  Future<Either<ApiFailure, Subscription>> retryPayment({
    String? paymentMethodId,
  }) => _run(
    () async => (await _remoteDataSource.retryPayment(
      paymentMethodId: paymentMethodId,
    )).toEntity(),
    'Erro ao tentar cobrar de novo',
  );

  @override
  Future<Either<ApiFailure, Subscription>> registerAppleTransaction({
    required String productId,
    required String transactionId,
    required String signedTransaction,
  }) => _run(
    () async => (await _remoteDataSource.registerAppleTransaction(
      productId: productId,
      transactionId: transactionId,
      signedTransaction: signedTransaction,
    )).toEntity(),
    'Erro ao confirmar a compra com a Apple',
  );

  @override
  Future<Either<ApiFailure, List<SubscriptionPayment>>> getPayments() => _run(
    () async => (await _remoteDataSource.getPayments())
        .map((m) => m.toEntity())
        .toList(),
    'Erro ao carregar o histórico de cobranças',
  );
}
