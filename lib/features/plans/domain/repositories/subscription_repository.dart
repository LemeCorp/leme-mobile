import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/billing_customer.dart';
import '../entities/card_input.dart';
import '../entities/payment_method.dart';
import '../entities/plan_change.dart';
import '../entities/subscription.dart';
import '../entities/subscription_payment.dart';

/// Cobrança e assinatura. Os erros trazem o `code` da API para o fluxo
/// decidir o próximo passo (ex.: PAYMENT_REFUSED leva à tela de recusa).
abstract class SubscriptionRepository {
  Future<Either<ApiFailure, BillingCustomer?>> getBillingCustomer();
  Future<Either<ApiFailure, BillingCustomer>> saveBillingCustomer(
    BillingCustomer customer,
  );

  Future<Either<ApiFailure, List<PaymentMethod>>> getPaymentMethods();
  Future<Either<ApiFailure, PaymentMethod>> addPaymentMethod(CardInput card);
  Future<Either<ApiFailure, List<PaymentMethod>>> setDefaultPaymentMethod(
    String id,
  );
  Future<Either<ApiFailure, Unit>> removePaymentMethod(String id);

  Future<Either<ApiFailure, Subscription?>> getSubscription();
  Future<Either<ApiFailure, Subscription>> subscribe({
    required String planId,
    String? paymentMethodId,
  });
  Future<Either<ApiFailure, PlanChangePreview>> previewChange(String planId);
  Future<Either<ApiFailure, PlanChangeResult>> changePlan(String planId);
  Future<Either<ApiFailure, Subscription?>> cancel({String? reason});
  Future<Either<ApiFailure, Subscription?>> reactivate();
  Future<Either<ApiFailure, Subscription>> retryPayment({
    String? paymentMethodId,
  });
  Future<Either<ApiFailure, List<SubscriptionPayment>>> getPayments();

  /// iOS: entrega ao backend a compra feita na App Store (JWS do StoreKit 2).
  /// O backend valida com a Apple e devolve a assinatura já com o acesso.
  Future<Either<ApiFailure, Subscription>> registerAppleTransaction({
    required String productId,
    required String transactionId,
    required String signedTransaction,
  });
}
