import 'package:finance_app_mobile/features/plans/domain/entities/payment_provider.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription.dart';
import 'package:finance_app_mobile/features/plans/domain/services/subscription_capabilities.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  final asaasSub = buildSubscription();
  final appleSub = buildSubscription(
    source: SubscriptionSource.apple,
    manageUrl: 'https://apps.apple.com/account/subscriptions',
  );

  SubscriptionCapabilities caps(Subscription? s, PaymentProvider p) =>
      SubscriptionCapabilities(s, p);

  group('cartão no Android (como sempre)', () {
    final c = caps(asaasSub, PaymentProvider.asaas);

    test('tudo liberado', () {
      expect(c.canCancel, isTrue);
      expect(c.canReactivate, isTrue);
      expect(c.canRetryPayment, isTrue);
      expect(c.canKeepPlan, isTrue);
      expect(c.canManageCards, isTrue);
      expect(c.canChangePlan, isTrue);
      expect(c.canViewPaymentHistory, isTrue);
      expect(c.canManageOnApple, isFalse);
      expect(c.isAppleManaged, isFalse);
    });
  });

  group('assinatura do cartão vista no iOS', () {
    final c = caps(asaasSub, PaymentProvider.apple);

    test('só estado e cancelar', () {
      expect(c.canCancel, isTrue);
      expect(c.canReactivate, isFalse);
      expect(c.canRetryPayment, isFalse);
      expect(c.canKeepPlan, isFalse);
      expect(c.canManageCards, isFalse);
      expect(c.canChangePlan, isFalse);
      expect(c.canManageOnApple, isFalse);
    });
  });

  group('assinatura da Apple em qualquer aparelho', () {
    for (final provider in PaymentProvider.values) {
      test('gerencia só na Apple ($provider)', () {
        final c = caps(appleSub, provider);

        expect(c.isAppleManaged, isTrue);
        expect(c.canManageOnApple, isTrue);
        expect(c.canCancel, isFalse);
        expect(c.canReactivate, isFalse);
        expect(c.canRetryPayment, isFalse);
        expect(c.canKeepPlan, isFalse);
        expect(c.canManageCards, isFalse);
        expect(c.canViewPaymentHistory, isFalse);
        expect(c.manageUrl, 'https://apps.apple.com/account/subscriptions');
      });
    }

    test('trocar de plano só no iOS (nova compra na App Store)', () {
      expect(caps(appleSub, PaymentProvider.apple).canChangePlan, isTrue);
      expect(caps(appleSub, PaymentProvider.asaas).canChangePlan, isFalse);
    });

    test('sem manageUrl usa o link padrão da Apple', () {
      final c = caps(
        buildSubscription(source: SubscriptionSource.apple),
        PaymentProvider.apple,
      );
      expect(c.manageUrl, appleManageSubscriptionsUrl);
    });
  });

  group('link da fatura do gateway (Asaas)', () {
    test('abre no Android e no site, com qualquer assinatura', () {
      for (final sub in [null, asaasSub, appleSub]) {
        expect(caps(sub, PaymentProvider.asaas).canOpenInvoiceLinks, isTrue);
      }
    });

    test('nunca abre no iOS', () {
      for (final sub in [null, asaasSub, appleSub]) {
        expect(caps(sub, PaymentProvider.apple).canOpenInvoiceLinks, isFalse);
      }
    });
  });

  test('sem assinatura (Free) não há o que cancelar nem trocar', () {
    for (final provider in PaymentProvider.values) {
      final c = caps(null, provider);
      expect(c.canCancel, isFalse);
      expect(c.canChangePlan, isFalse);
      expect(c.canManageOnApple, isFalse);
    }
  });
}
