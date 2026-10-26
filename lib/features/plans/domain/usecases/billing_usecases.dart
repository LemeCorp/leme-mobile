import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/billing_customer.dart';
import '../entities/card_input.dart';
import '../entities/payment_method.dart';
import '../repositories/subscription_repository.dart';

class GetBillingCustomerUseCase {
  final SubscriptionRepository _repository;

  GetBillingCustomerUseCase(this._repository);

  Future<Either<ApiFailure, BillingCustomer?>> call() =>
      _repository.getBillingCustomer();
}

class SaveBillingCustomerUseCase {
  final SubscriptionRepository _repository;

  SaveBillingCustomerUseCase(this._repository);

  Future<Either<ApiFailure, BillingCustomer>> call(BillingCustomer customer) =>
      _repository.saveBillingCustomer(customer);
}

class GetPaymentMethodsUseCase {
  final SubscriptionRepository _repository;

  GetPaymentMethodsUseCase(this._repository);

  Future<Either<ApiFailure, List<PaymentMethod>>> call() =>
      _repository.getPaymentMethods();
}

class AddPaymentMethodUseCase {
  final SubscriptionRepository _repository;

  AddPaymentMethodUseCase(this._repository);

  Future<Either<ApiFailure, PaymentMethod>> call(CardInput card) =>
      _repository.addPaymentMethod(card);
}

class SetDefaultPaymentMethodUseCase {
  final SubscriptionRepository _repository;

  SetDefaultPaymentMethodUseCase(this._repository);

  Future<Either<ApiFailure, List<PaymentMethod>>> call(String id) =>
      _repository.setDefaultPaymentMethod(id);
}

class RemovePaymentMethodUseCase {
  final SubscriptionRepository _repository;

  RemovePaymentMethodUseCase(this._repository);

  Future<Either<ApiFailure, Unit>> call(String id) =>
      _repository.removePaymentMethod(id);
}
