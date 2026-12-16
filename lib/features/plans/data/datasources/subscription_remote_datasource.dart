import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/card_input.dart';
import '../models/billing_customer_model.dart';
import '../models/payment_method_model.dart';
import '../models/plan_change_model.dart';
import '../models/subscription_model.dart';
import '../models/subscription_payment_model.dart';

/// Operações que cobram no cartão passam pelo gateway e podem levar bem mais
/// que o timeout padrão do app.
final _paymentOptions = Options(
  sendTimeout: const Duration(seconds: 20),
  receiveTimeout: const Duration(seconds: 75),
);

class SubscriptionRemoteDataSource {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  SubscriptionRemoteDataSource(this._dio, this._storage);

  Future<String> _userPath() async {
    final id = await _storage.read(key: 'user_id');
    if (id == null) throw Exception('Usuário não autenticado');
    return '/users/$id';
  }

  Map<String, dynamic>? _object(Object? data) =>
      data is Map<String, dynamic> ? data : null;

  Future<BillingCustomerModel?> getBillingCustomer() async {
    final response = await _dio.get('${await _userPath()}/billing-customer');
    final data = _object(response.data);
    return data == null ? null : BillingCustomerModel.fromJson(data);
  }

  Future<BillingCustomerModel> saveBillingCustomer(
    BillingCustomerModel customer,
  ) async {
    final response = await _dio.put(
      '${await _userPath()}/billing-customer',
      data: customer.toJson(),
    );
    return BillingCustomerModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<PaymentMethodModel>> getPaymentMethods() async {
    final response = await _dio.get('${await _userPath()}/payment-methods');
    return (response.data as List)
        .map((e) => PaymentMethodModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PaymentMethodModel> addPaymentMethod(CardInput card) async {
    final response = await _dio.post(
      '${await _userPath()}/payment-methods',
      data: {
        'number': card.number,
        'holderName': card.holderName,
        'expiryMonth': card.expiryMonth.toString().padLeft(2, '0'),
        'expiryYear': card.expiryYear.toString(),
        'ccv': card.cvv,
        'isDefault': card.isDefault,
      },
      options: _paymentOptions,
    );
    return PaymentMethodModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<PaymentMethodModel>> setDefaultPaymentMethod(String id) async {
    final response = await _dio.patch(
      '${await _userPath()}/payment-methods/$id/default',
      options: _paymentOptions,
    );
    return (response.data as List)
        .map((e) => PaymentMethodModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> removePaymentMethod(String id) async {
    await _dio.delete('${await _userPath()}/payment-methods/$id');
  }

  Future<SubscriptionModel?> getSubscription() async {
    final response = await _dio.get('${await _userPath()}/subscription');
    final data = _object(response.data);
    return data == null ? null : SubscriptionModel.fromJson(data);
  }

  Future<SubscriptionModel> subscribe({
    required String planId,
    String? paymentMethodId,
  }) async {
    final response = await _dio.post(
      '${await _userPath()}/subscription',
      data: {'planId': planId, 'paymentMethodId': ?paymentMethodId},
      options: _paymentOptions,
    );
    return SubscriptionModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<PlanChangePreviewModel> previewChange(String planId) async {
    final response = await _dio.get(
      '${await _userPath()}/subscription/change-preview',
      queryParameters: {'planId': planId},
    );
    return PlanChangePreviewModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<PlanChangeResultModel> changePlan(String planId) async {
    final response = await _dio.post(
      '${await _userPath()}/subscription/change-plan',
      data: {'planId': planId},
      options: _paymentOptions,
    );
    return PlanChangeResultModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<SubscriptionModel?> cancel({String? reason}) async {
    final response = await _dio.post(
      '${await _userPath()}/subscription/cancel',
      data: {'reason': ?reason},
      options: _paymentOptions,
    );
    final data = _object(response.data);
    return data == null ? null : SubscriptionModel.fromJson(data);
  }

  Future<SubscriptionModel?> reactivate() async {
    final response = await _dio.post(
      '${await _userPath()}/subscription/reactivate',
      options: _paymentOptions,
    );
    final data = _object(response.data);
    return data == null ? null : SubscriptionModel.fromJson(data);
  }

  Future<SubscriptionModel> retryPayment({String? paymentMethodId}) async {
    final response = await _dio.post(
      '${await _userPath()}/subscription/retry-payment',
      data: {'paymentMethodId': ?paymentMethodId},
      options: _paymentOptions,
    );
    return SubscriptionModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<SubscriptionModel> registerAppleTransaction({
    required String productId,
    required String transactionId,
    required String signedTransaction,
  }) async {
    final response = await _dio.post(
      '${await _userPath()}/subscription/apple',
      data: {
        'productId': productId,
        'transactionId': transactionId,
        'signedTransaction': signedTransaction,
      },
      options: _paymentOptions,
    );
    return SubscriptionModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<SubscriptionPaymentModel>> getPayments() async {
    final response = await _dio.get('${await _userPath()}/payments');
    return (response.data as List)
        .map(
          (e) => SubscriptionPaymentModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }
}
