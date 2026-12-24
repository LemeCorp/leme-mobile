import 'dart:async';
import 'dart:convert';

import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/core/session/session_events.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription.dart';
import 'package:finance_app_mobile/features/plans/domain/services/iap_rejected_store.dart';
import 'package:finance_app_mobile/features/plans/domain/services/iap_service.dart';
import 'package:finance_app_mobile/features/plans/domain/services/payment_provider_resolver.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/apple_purchase_controller.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../fakes.dart';
import '../../iap_fakes.dart';

const _userA = '0b7f7f0e-41c8-4a38-9a2c-6a5a2f1f4c11';
const _userB = '9c1d2e3f-5a6b-4c7d-8e9f-0a1b2c3d4e5f';

/// JWS de mentira: só o corpo importa (o app lê o appAccountToken; quem valida
/// a assinatura é o backend).
String _jws(String? appAccountToken) {
  String part(Map<String, Object?> map) =>
      base64Url.encode(utf8.encode(jsonEncode(map))).replaceAll('=', '');
  return '${part({'alg': 'ES256'})}.'
      '${part({if (appAccountToken != null) 'appAccountToken': appAccountToken})}'
      '.assinatura';
}

IapPurchase _pending(String id, {String? owner}) => IapPurchase(
  status: IapPurchaseStatus.purchased,
  productId: plusProductId,
  transactionId: id,
  signedTransaction: _jws(owner),
);

ApiFailure _failure(int status, String code) =>
    ApiFailure('msg do servidor', code: code, statusCode: status);

/// Backend que só responde quando o teste manda (para provar a corrida).
class _SlowRepository extends FakeSubscriptionRepository {
  Completer<Either<ApiFailure, Subscription>>? waiting;

  @override
  Future<Either<ApiFailure, Subscription>> registerAppleTransaction({
    required String productId,
    required String transactionId,
    required String signedTransaction,
  }) {
    waiting = Completer();
    return waiting!.future;
  }
}

void main() {
  late FakeIapService iap;
  late FakeSubscriptionRepository repository;
  late IapRejectedStore rejectedStore;
  late ApplePurchaseController controller;
  String? userId;

  ApplePurchaseController build() => ApplePurchaseController(
    iap: iap,
    resolver: PaymentProviderResolver(platform: () => TargetPlatform.iOS),
    register: RegisterAppleTransactionUseCase(repository),
    getSubscription: GetSubscriptionUseCase(repository),
    userId: () async => userId,
    rejectedStore: rejectedStore,
  );

  setUp(() async {
    iap = FakeIapService();
    repository = FakeSubscriptionRepository();
    rejectedStore = MemoryIapRejectedStore();
    userId = _userA;
    controller = build();
    await controller.start();
    await pumpEventQueue();
  });

  tearDown(() {
    controller.dispose();
    SessionEvents.clearListeners();
  });

  group('nunca fica girando para sempre', () {
    test(
      'compra da Apple ligada a outra conta do Leme avisa na hora',
      () async {
        iap.onBuy = (product) => [_pending('7101', owner: _userB)];
        await controller.loadProducts([plusPlanApple]);

        await controller.buy(plusPlanApple);
        await pumpEventQueue();

        expect(controller.status, ApplePurchaseStatus.error);
        expect(controller.isBusy, isFalse);
        expect(controller.message, contains('outra conta'));
        expect(repository.appleCalls, isEmpty);
        expect(iap.completed, isEmpty);
      },
    );

    test('transação já recusada antes avisa em vez de girar', () async {
      await rejectedStore.add('7102');
      iap.onBuy = (product) => [_pending('7102', owner: _userA)];
      await controller.loadProducts([plusPlanApple]);

      await controller.buy(plusPlanApple);
      await pumpEventQueue();

      expect(controller.status, ApplePurchaseStatus.error);
      expect(controller.message, contains('suporte'));
      expect(repository.appleCalls, isEmpty);
    });

    test(
      'compra antiga de outro usuário não derruba a compra em andamento',
      () async {
        iap.onBuy = (product) => const [];
        iap.unfinishedList = [
          IapPurchase(
            status: IapPurchaseStatus.purchased,
            productId: proProductId,
            transactionId: '7103',
            signedTransaction: _jws(_userB),
          ),
        ];
        await controller.loadProducts([plusPlanApple, proPlanApple]);

        await controller.buy(plusPlanApple);
        await controller.resync();
        await pumpEventQueue();

        // Produto diferente do que está na folha: ignorada, a folha segue aberta.
        expect(controller.status, ApplePurchaseStatus.purchasing);
      },
    );

    test('Apple conclui sem avisar: o app acha a compra guardada', () {
      fakeAsync((async) {
        iap.onBuy = (product) => const []; // nenhum evento chega
        controller.loadProducts([plusPlanApple]);
        async.flushMicrotasks();
        repository.appleResult = Right(buildSubscription(plan: plusPlanApple));
        repository.subscriptionResult = Right(
          buildSubscription(plan: plusPlanApple),
        );

        controller.buy(plusPlanApple);
        async.flushMicrotasks();
        expect(controller.status, ApplePurchaseStatus.purchasing);

        iap.unfinishedList = [_pending('7104', owner: _userA)];
        async.elapse(const Duration(seconds: 4));
        async.flushMicrotasks();

        expect(repository.appleCalls, hasLength(1));
        expect(controller.status, ApplePurchaseStatus.success);
        expect(controller.isBusy, isFalse);
      });
    });

    test('backend que não responde: vira aviso, nunca giro eterno', () {
      fakeAsync((async) {
        final slow = _SlowRepository();
        iap = FakeIapService()..onBuy = (product) => [_pending('7105')];
        repository = slow;
        controller.dispose();
        controller = build();
        controller.start();
        async.flushMicrotasks();
        controller.loadProducts([plusPlanApple]);
        async.flushMicrotasks();

        controller.buy(plusPlanApple);
        async.flushMicrotasks();
        expect(controller.status, ApplePurchaseStatus.verifying);

        async.elapse(const Duration(seconds: 101));
        async.flushMicrotasks();

        expect(controller.status, ApplePurchaseStatus.error);
        expect(controller.isBusy, isFalse);
        expect(controller.hasUndeliveredPurchase, isTrue);
        expect(controller.message, contains('guardada na Apple'));
        expect(iap.completed, isEmpty, reason: 'sem confirmação não finaliza');
      });
    });

    test('folha da Apple que nunca responde também sai do giro', () {
      fakeAsync((async) {
        iap.onBuy = (product) => const [];
        controller.loadProducts([plusPlanApple]);
        async.flushMicrotasks();

        controller.buy(plusPlanApple);
        async.flushMicrotasks();
        expect(controller.isBusy, isTrue);

        async.elapse(const Duration(minutes: 4, seconds: 1));
        async.flushMicrotasks();

        expect(controller.status, ApplePurchaseStatus.error);
        expect(controller.isBusy, isFalse);
      });
    });
  });

  group('compra recusada de vez depois de cobrada', () {
    const cases = {
      'ALREADY_SUBSCRIBED_OTHER_SOURCE': 409,
      'ALREADY_SUBSCRIBED': 409,
      'APPLE_TRANSACTION_LINKED_TO_OTHER_USER': 409,
      'APPLE_PRODUCT_UNKNOWN': 409,
      'APPLE_PRODUCT_NOT_FOUND': 409,
      'MANAGED_BY_APPLE': 409,
      'INVALID_APPLE_TRANSACTION': 400,
      'INVALID_FIELD': 400,
      'ALGO_NOVO': 422,
    };

    for (final entry in cases.entries) {
      test('${entry.value} ${entry.key}: texto claro e sem reenvio', () async {
        iap.onBuy = (product) => [_pending('7001')];
        repository.appleResult = Left(_failure(entry.value, entry.key));
        await controller.loadProducts([plusPlanApple]);

        await controller.buy(plusPlanApple);
        await pumpEventQueue();

        expect(controller.status, ApplePurchaseStatus.error);
        expect(controller.failureCode, entry.key);
        expect(controller.hasBlockedPurchase, isTrue);
        expect(controller.hasUndeliveredPurchase, isFalse);
        expect(iap.completed, isEmpty);
        expect(repository.appleCalls, hasLength(1));

        final message = controller.message!;
        if (entry.key == 'MANAGED_BY_APPLE') {
          expect(message, contains('Gerenciar assinatura'));
        } else {
          expect(message, contains('suporte'));
          expect(message, contains('não se perdeu'));
        }
        expect(message, isNot(contains('msg do servidor')));

        // Próxima abertura: a Apple ainda guarda a compra, o app não reenvia.
        iap.unfinishedList = [_pending('7001')];
        await controller.resync();
        await pumpEventQueue();
        expect(repository.appleCalls, hasLength(1));
        expect(controller.hasBlockedPurchase, isTrue);
      });
    }

    test('depois de reiniciar o app também não reenvia', () async {
      iap.onBuy = (product) => [_pending('7002')];
      repository.appleResult = Left(
        _failure(409, 'ALREADY_SUBSCRIBED_OTHER_SOURCE'),
      );
      await controller.loadProducts([plusPlanApple]);
      await controller.buy(plusPlanApple);
      await pumpEventQueue();
      expect(repository.appleCalls, hasLength(1));

      // "Reabre o app": controller novo, mesma lista guardada no aparelho.
      controller.dispose();
      iap = FakeIapService()..unfinishedList = [_pending('7002')];
      controller = build();
      await controller.start();
      await pumpEventQueue();

      expect(repository.appleCalls, hasLength(1));
      expect(controller.hasBlockedPurchase, isTrue);
    });

    test('Restaurar compras tenta de novo as recusadas', () async {
      iap.unfinishedList = [_pending('7003')];
      repository.appleResult = Left(
        _failure(409, 'ALREADY_SUBSCRIBED_OTHER_SOURCE'),
      );
      await controller.resync();
      await pumpEventQueue();
      expect(repository.appleCalls, hasLength(1));
      expect(controller.hasBlockedPurchase, isTrue);

      // O usuário resolveu (ex.: cancelou a outra assinatura) e restaura.
      repository.appleResult = Right(buildSubscription(plan: plusPlanApple));
      iap.restorable = [_pending('7003')];
      await controller.restore();
      await pumpEventQueue();

      expect(repository.appleCalls, hasLength(2));
      expect(controller.status, ApplePurchaseStatus.restored);
      expect(controller.hasBlockedPurchase, isFalse);
      expect(iap.completed.single.transactionId, '7003');
    });
  });

  group('erro passageiro continua reenviando a cada abertura', () {
    final transient = {
      'rede sem resposta': const ApiFailure('sem rede'),
      '401 sessão': _failure(401, 'UNAUTHORIZED'),
      '429': _failure(429, 'RATE_LIMIT'),
      '500': _failure(500, 'INTERNAL'),
      '502 APPLE_UNAVAILABLE': _failure(502, 'APPLE_UNAVAILABLE'),
      '503 APPLE_NOT_CONFIGURED': _failure(503, 'APPLE_NOT_CONFIGURED'),
    };

    for (final entry in transient.entries) {
      test(entry.key, () async {
        iap.unfinishedList = [_pending('8001')];
        repository.appleResult = Left(entry.value);

        await controller.resync();
        await pumpEventQueue();
        await controller.resync();
        await pumpEventQueue();

        expect(repository.appleCalls, hasLength(2));
        expect(controller.hasBlockedPurchase, isFalse);
        expect(controller.hasUndeliveredPurchase, isTrue);
        expect(iap.completed, isEmpty);
      });
    }
  });

  group('sessão: nada cruza de um usuário para outro', () {
    test('sair da conta limpa estado e compra pendente', () async {
      iap.unfinishedList = [_pending('9001', owner: _userA)];
      repository.appleResult = Left(_failure(409, 'APPLE_PRODUCT_UNKNOWN'));
      await controller.resync();
      await pumpEventQueue();
      expect(controller.hasBlockedPurchase, isTrue);
      expect(controller.failureCode, isNotNull);

      controller.onSessionEnded();

      expect(controller.status, ApplePurchaseStatus.idle);
      expect(controller.message, isNull);
      expect(controller.failureCode, isNull);
      expect(controller.subscription, isNull);
      expect(controller.hasBlockedPurchase, isFalse);
      expect(controller.hasUndeliveredPurchase, isFalse);
      expect(await rejectedStore.load(), isEmpty);
    });

    test('login de outro usuário não reenvia a compra do anterior', () async {
      iap.unfinishedList = [_pending('9002', owner: _userA)];
      repository.appleResult = Left(const ApiFailure('sem rede'));
      await controller.resync();
      await pumpEventQueue();
      expect(repository.appleCalls, hasLength(1));
      expect(controller.hasUndeliveredPurchase, isTrue);

      // A sai, B entra no mesmo aparelho (mesma conta Apple).
      controller.onSessionEnded();
      userId = _userB;
      repository.appleResult = Right(buildSubscription(plan: plusPlanApple));
      await controller.onSessionStarted(_userB);
      await pumpEventQueue();

      expect(repository.appleCalls, hasLength(1), reason: 'B não envia a de A');
      expect(iap.completed, isEmpty);
      expect(controller.hasUndeliveredPurchase, isFalse);
      expect(controller.subscription, isNull);

      // Quando A volta, a compra dele é entregue normalmente.
      controller.onSessionEnded();
      userId = _userA;
      await controller.onSessionStarted(_userA);
      await pumpEventQueue();

      expect(repository.appleCalls, hasLength(2));
      expect(iap.completed.single.transactionId, '9002');
    });

    test(
      'troca direta de usuário (sem passar pelo logout) também limpa',
      () async {
        iap.unfinishedList = [_pending('9003', owner: _userA)];
        repository.appleResult = Left(_failure(409, 'APPLE_PRODUCT_UNKNOWN'));
        await controller.onSessionStarted(_userA);
        await pumpEventQueue();
        expect(controller.hasBlockedPurchase, isTrue);

        userId = _userB;
        await controller.onSessionStarted(_userB);
        await pumpEventQueue();

        expect(controller.hasBlockedPurchase, isFalse);
        expect(controller.failureCode, isNull);
        expect(repository.appleCalls, hasLength(1));
      },
    );

    test('compra sem dono legível segue o fluxo normal', () async {
      iap.unfinishedList = [_pending('9004')];
      repository.appleResult = Right(buildSubscription(plan: plusPlanApple));

      await controller.onSessionStarted(_userA);
      await pumpEventQueue();

      expect(repository.appleCalls, hasLength(1));
      expect(iap.completed.single.transactionId, '9004');
    });

    test('abrir a sessão reenvia a compra do próprio usuário', () async {
      iap.unfinishedList = [_pending('9005', owner: _userA.toUpperCase())];
      repository.appleResult = Right(buildSubscription(plan: plusPlanApple));

      await controller.onSessionStarted(_userA);
      await pumpEventQueue();

      expect(repository.appleCalls, hasLength(1));
      expect(iap.completed, hasLength(1));
    });

    test('resposta que chega depois de sair da conta é ignorada', () async {
      final slow = _SlowRepository();
      controller.dispose();
      repository = slow;
      controller = build();
      await controller.start();
      iap.unfinishedList = [_pending('9006', owner: _userA)];

      await controller.resync();
      await pumpEventQueue();
      expect(slow.waiting, isNotNull, reason: 'envio em andamento');

      controller.onSessionEnded();
      slow.waiting!.complete(Left(_failure(409, 'APPLE_PRODUCT_UNKNOWN')));
      await pumpEventQueue();

      expect(controller.hasBlockedPurchase, isFalse);
      expect(controller.failureCode, isNull);
      expect(controller.status, ApplePurchaseStatus.idle);
      expect(await rejectedStore.load(), isEmpty);
    });

    test('os avisos de sessão chegam ao controller', () async {
      SessionEvents.listen(
        'apple_purchases',
        onStarted: controller.onSessionStarted,
        onEnded: () async => controller.onSessionEnded(),
      );
      iap.unfinishedList = [_pending('9007', owner: _userA)];
      repository.appleResult = Right(buildSubscription(plan: plusPlanApple));

      SessionEvents.notifyStarted(_userA);
      await pumpEventQueue();
      expect(repository.appleCalls, hasLength(1));

      SessionEvents.notifyEnded();
      await pumpEventQueue();
      expect(controller.subscription, isNull);
      expect(controller.status, ApplePurchaseStatus.idle);
    });
  });
}
