import 'package:finance_app_mobile/features/plans/data/models/plan_change_model.dart';
import 'package:finance_app_mobile/features/plans/data/models/subscription_model.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription_payment.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _plan(String type, int cents) => {
  'id': 'plan-$type',
  'type': type,
  'name': type == 'PRO' ? 'Pro' : 'Plus',
  'description': null,
  'priceCents': cents,
  'price': cents / 100,
  'billingPeriod': 'MONTHLY',
  'active': true,
  'order': 1,
  'features': [
    {
      'id': 'f1',
      'code': 'MAX_CARDS',
      'name': 'Cartões ilimitados',
      'description': null,
      'included': true,
      'limit': null,
      'order': 1,
    },
  ],
  'createdAt': '2026-09-21T00:00:00.000Z',
  'updatedAt': '2026-09-21T00:00:00.000Z',
};

void main() {
  test('SubscriptionModel lê a resposta de GET /subscription', () {
    final json = {
      'id': 'sub-1',
      'status': 'PAST_DUE',
      'hasAccess': true,
      'plan': _plan('PLUS', 990),
      'priceCents': 990,
      'price': 9.9,
      'currentPeriodStart': '2026-10-26T03:00:00.000Z',
      'currentPeriodEnd': '2026-11-26T03:00:00.000Z',
      'nextDueDate': '2026-11-26',
      'graceUntil': '2026-12-03T14:00:00.000Z',
      'cancelAtPeriodEnd': false,
      'canceledAt': null,
      'subscriberSince': '2026-10-26T13:59:00.000Z',
      'paymentMethod': {
        'id': 'pm-1',
        'brand': 'VISA',
        'last4': '4242',
        'expMonth': 8,
        'expYear': 2029,
        'holderName': 'MARIA',
        'isDefault': true,
        'expired': false,
        'createdAt': '2026-10-26T13:59:00.000Z',
      },
      'scheduledChange': {
        'id': 'chg-1',
        'type': 'DOWNGRADE',
        'toPlan': _plan('PLUS', 990),
        'prorationCents': 0,
        'effectiveAt': '2026-11-26T03:00:00.000Z',
      },
      'openPayment': {
        'id': 'pay-1',
        'kind': 'RECURRING',
        'amountCents': 990,
        'amount': 9.9,
        'status': 'FAILED',
        'dueDate': '2026-11-26',
        'paidAt': null,
        'failureReason': 'Saldo insuficiente',
        'invoiceUrl': null,
        'card': {'brand': 'VISA', 'last4': '4242'},
        'createdAt': '2026-11-26T03:00:00.000Z',
      },
    };

    final subscription = SubscriptionModel.fromJson(json).toEntity();

    expect(subscription.status, SubscriptionStatus.pastDue);
    expect(subscription.isPastDue, isTrue);
    expect(subscription.plan.isPlus, isTrue);
    expect(subscription.price, 9.9);
    expect(subscription.nextDueDate, DateTime(2026, 11, 26));
    expect(subscription.paymentMethod?.expiry, '08/29');
    expect(subscription.paymentMethod?.maskedNumber, '•••• 4242');
    expect(subscription.hasScheduledDowngrade, isTrue);
    expect(subscription.openPayment?.status, PaymentStatus.failed);
    expect(subscription.openPayment?.failureReason, 'Saldo insuficiente');
    expect(subscription.openPayment?.cardLast4, '4242');
    expect(
      subscription.lastPaidDay,
      DateTime.parse('2026-11-25T03:00:00.000Z').toLocal(),
    );
  });

  group('assinatura da Apple (origem e link de gestão)', () {
    Map<String, dynamic> base() => {
      'id': 'sub-2',
      'status': 'ACTIVE',
      'hasAccess': true,
      'plan': _plan('PLUS', 990),
      'priceCents': 990,
      'price': 9.9,
      'cancelAtPeriodEnd': false,
    };

    test('lê source APPLE e manageUrl, sem cartão nem cobrança aberta', () {
      final subscription = SubscriptionModel.fromJson({
        ...base(),
        'source': 'APPLE',
        'manageUrl': 'https://apps.apple.com/account/subscriptions',
        'paymentMethod': null,
        'openPayment': null,
        'scheduledChange': null,
      }).toEntity();

      expect(subscription.source, SubscriptionSource.apple);
      expect(subscription.isApple, isTrue);
      expect(subscription.isAsaas, isFalse);
      expect(
        subscription.manageUrl,
        'https://apps.apple.com/account/subscriptions',
      );
      expect(subscription.paymentMethod, isNull);
      expect(subscription.openPayment, isNull);
    });

    test('lê source ASAAS', () {
      final subscription = SubscriptionModel.fromJson({
        ...base(),
        'source': 'ASAAS',
      }).toEntity();

      expect(subscription.source, SubscriptionSource.asaas);
      expect(subscription.manageUrl, isNull);
    });

    test('resposta antiga sem source nem manageUrl vale como Asaas', () {
      final subscription = SubscriptionModel.fromJson(base()).toEntity();

      expect(subscription.source, SubscriptionSource.asaas);
      expect(subscription.isAsaas, isTrue);
      expect(subscription.manageUrl, isNull);
    });

    test('manageUrl vazio vira nulo', () {
      final subscription = SubscriptionModel.fromJson({
        ...base(),
        'source': 'APPLE',
        'manageUrl': '',
      }).toEntity();

      expect(subscription.manageUrl, isNull);
    });
  });

  test('PlanChangePreviewModel converte centavos para reais', () {
    final preview = PlanChangePreviewModel.fromJson({
      'type': 'UPGRADE',
      'fromPlan': _plan('PLUS', 990),
      'toPlan': _plan('PRO', 1990),
      'newPriceCents': 1990,
      'prorationCents': 967,
      'remainingDays': 29,
      'effectiveAt': '2026-10-28T12:00:00.000Z',
      'nextDueDate': '2026-11-26',
    }).toEntity();

    expect(preview.isUpgrade, isTrue);
    expect(preview.proration, 9.67);
    expect(preview.newPrice, 19.9);
    expect(preview.toPlan.isPro, isTrue);
    expect(preview.nextDueDate, DateTime(2026, 11, 26));
  });
}
