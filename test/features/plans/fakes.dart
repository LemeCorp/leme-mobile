import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/billing_customer.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/card_input.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/payment_method.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan_change.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan_feature.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription_payment.dart';
import 'package:finance_app_mobile/features/plans/domain/repositories/subscription_repository.dart';
import 'package:fpdart/fpdart.dart';

PlanFeature feature(
  String code,
  String name, {
  bool included = true,
  int? limit,
}) => PlanFeature(
  id: '$code-$name',
  code: code,
  name: name,
  included: included,
  limit: limit,
  order: 0,
);

final freePlan = Plan(
  id: 'plan-free',
  type: 'FREE',
  name: 'Free',
  price: 0,
  billingPeriod: 'MONTHLY',
  active: true,
  features: [
    feature('MAX_CARDS', 'Até 2 cartões de crédito', limit: 2),
    feature('MANUAL_EXPENSES', 'Controle manual'),
    feature('BANK_SYNC', 'Sincronização bancária', included: false),
  ],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final plusPlan = Plan(
  id: 'plan-plus',
  type: 'PLUS',
  name: 'Plus',
  price: 9.9,
  billingPeriod: 'MONTHLY',
  active: true,
  features: [
    feature('MAX_CARDS', 'Cartões de crédito ilimitados'),
    feature('MANUAL_EXPENSES', 'Controle manual'),
    feature('BANK_SYNC', 'Sincronização bancária'),
    feature('AI_INSIGHTS', 'Insights com IA', included: false),
  ],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final proPlan = Plan(
  id: 'plan-pro',
  type: 'PRO',
  name: 'Pro',
  price: 19.9,
  billingPeriod: 'MONTHLY',
  active: true,
  features: [
    feature('MAX_CARDS', 'Cartões de crédito ilimitados'),
    feature('MANUAL_EXPENSES', 'Controle manual'),
    feature('BANK_SYNC', 'Sincronização bancária'),
    feature('AI_INSIGHTS', 'Insights com IA'),
  ],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

const visa = PaymentMethod(
  id: 'pm-1',
  brand: 'VISA',
  last4: '4242',
  expMonth: 8,
  expYear: 2029,
  holderName: 'MARIA',
  isDefault: true,
  expired: false,
);

Subscription buildSubscription({
  SubscriptionStatus status = SubscriptionStatus.active,
  bool? hasAccess,
  Plan? plan,
  SubscriptionPayment? openPayment,
  DateTime? graceUntil,
  ScheduledChange? scheduledChange,
  SubscriptionSource source = SubscriptionSource.asaas,
  String? manageUrl,
}) => Subscription(
  id: 'sub-1',
  status: status,
  hasAccess:
      hasAccess ??
      (status == SubscriptionStatus.active ||
          status == SubscriptionStatus.pastDue),
  plan: plan ?? plusPlan,
  price: (plan ?? plusPlan).price,
  currentPeriodStart: DateTime(2026, 10, 26),
  currentPeriodEnd: DateTime(2026, 11, 26),
  nextDueDate: DateTime(2026, 11, 26),
  graceUntil: graceUntil,
  cancelAtPeriodEnd: status == SubscriptionStatus.canceled,
  subscriberSince: DateTime(2026, 10, 26),
  paymentMethod: source == SubscriptionSource.apple ? null : visa,
  scheduledChange: scheduledChange,
  openPayment: openPayment,
  source: source,
  manageUrl: manageUrl,
);

SubscriptionPayment buildPayment({
  PaymentStatus status = PaymentStatus.confirmed,
  PaymentKind kind = PaymentKind.recurring,
  String? failureReason,
  String? invoiceUrl,
}) => SubscriptionPayment(
  id: 'pay-1',
  invoiceUrl: invoiceUrl,
  kind: kind,
  amount: 9.9,
  status: status,
  dueDate: DateTime(2026, 11, 26),
  failureReason: failureReason,
  cardBrand: 'VISA',
  cardLast4: '4242',
);

/// Repositório em memória: cada resposta é configurável e
/// [subscriptionQueue] simula consultas sucessivas (polling).
class FakeSubscriptionRepository implements SubscriptionRepository {
  Either<ApiFailure, Subscription?> subscriptionResult = const Right(null);
  final List<Either<ApiFailure, Subscription?>> subscriptionQueue = [];
  Either<ApiFailure, Subscription>? subscribeResult;
  Either<ApiFailure, PlanChangeResult>? changePlanResult;
  Either<ApiFailure, Subscription>? retryResult;
  Either<ApiFailure, Subscription?> cancelResult = const Right(null);
  Either<ApiFailure, Subscription?> reactivateResult = const Right(null);
  Either<ApiFailure, PlanChangePreview>? previewResult;
  Either<ApiFailure, BillingCustomer?> customerResult = const Right(null);
  List<PaymentMethod> methods = [visa];
  List<SubscriptionPayment> payments = [];
  int getSubscriptionCalls = 0;
  String? lastSubscribePlanId;
  String? lastSubscribePaymentMethodId;
  String? lastCancelReason;

  @override
  Future<Either<ApiFailure, Subscription?>> getSubscription() async {
    getSubscriptionCalls++;
    if (subscriptionQueue.isNotEmpty) return subscriptionQueue.removeAt(0);
    return subscriptionResult;
  }

  @override
  Future<Either<ApiFailure, Subscription>> subscribe({
    required String planId,
    String? paymentMethodId,
  }) async {
    lastSubscribePlanId = planId;
    lastSubscribePaymentMethodId = paymentMethodId;
    return subscribeResult!;
  }

  @override
  Future<Either<ApiFailure, PlanChangeResult>> changePlan(
    String planId,
  ) async => changePlanResult!;

  @override
  Future<Either<ApiFailure, PlanChangePreview>> previewChange(
    String planId,
  ) async => previewResult!;

  @override
  Future<Either<ApiFailure, Subscription?>> cancel({String? reason}) async {
    lastCancelReason = reason;
    return cancelResult;
  }

  @override
  Future<Either<ApiFailure, Subscription?>> reactivate() async =>
      reactivateResult;

  @override
  Future<Either<ApiFailure, Subscription>> retryPayment({
    String? paymentMethodId,
  }) async => retryResult!;

  Either<ApiFailure, Subscription>? appleResult;
  final List<({String productId, String transactionId, String jws})>
  appleCalls = [];

  @override
  Future<Either<ApiFailure, Subscription>> registerAppleTransaction({
    required String productId,
    required String transactionId,
    required String signedTransaction,
  }) async {
    appleCalls.add((
      productId: productId,
      transactionId: transactionId,
      jws: signedTransaction,
    ));
    return appleResult!;
  }

  @override
  Future<Either<ApiFailure, List<SubscriptionPayment>>> getPayments() async =>
      Right(payments);

  @override
  Future<Either<ApiFailure, BillingCustomer?>> getBillingCustomer() async =>
      customerResult;

  @override
  Future<Either<ApiFailure, BillingCustomer>> saveBillingCustomer(
    BillingCustomer customer,
  ) async => Right(customer);

  @override
  Future<Either<ApiFailure, List<PaymentMethod>>> getPaymentMethods() async =>
      Right(methods);

  @override
  Future<Either<ApiFailure, PaymentMethod>> addPaymentMethod(
    CardInput card,
  ) async => const Right(visa);

  @override
  Future<Either<ApiFailure, List<PaymentMethod>>> setDefaultPaymentMethod(
    String id,
  ) async => Right(methods);

  @override
  Future<Either<ApiFailure, Unit>> removePaymentMethod(String id) async =>
      const Right(unit);
}
