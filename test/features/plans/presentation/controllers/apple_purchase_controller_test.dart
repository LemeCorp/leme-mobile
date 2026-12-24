import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription.dart';
import 'package:finance_app_mobile/features/plans/domain/services/iap_service.dart';
import 'package:finance_app_mobile/features/plans/domain/services/payment_provider_resolver.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/apple_purchase_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../fakes.dart';
import '../../iap_fakes.dart';

Subscription _appleSub({
  SubscriptionStatus status = SubscriptionStatus.active,
}) => buildSubscription(
  status: status,
  plan: plusPlanApple,
  source: SubscriptionSource.apple,
  manageUrl: 'https://apps.apple.com/account/subscriptions',
);

void main() {
  late FakeIapService iap;
  late FakeSubscriptionRepository repository;
  late ApplePurchaseController controller;
  late int refreshes;
  String? userId;
  Uri? launched;

  ApplePurchaseController build({TargetPlatform platform = TargetPlatform.iOS}) {
    return ApplePurchaseController(
      iap: iap,
      resolver: PaymentProviderResolver(platform: () => platform),
      register: RegisterAppleTransactionUseCase(repository),
      getSubscription: GetSubscriptionUseCase(repository),
      userId: () async => userId,
      onSubscriptionChanged: () async => refreshes++,
      launch: (uri) async {
        launched = uri;
        return true;
      },
    );
  }

  setUp(() {
    iap = FakeIapService();
    repository = FakeSubscriptionRepository();
    refreshes = 0;
    userId = '0b7f7f0e-41c8-4a38-9a2c-6a5a2f1f4c11';
    launched = null;
    controller = build();
  });

  tearDown(() => controller.dispose());

  Future<void> loaded() => controller.loadProducts([
    freePlan,
    plusPlanApple,
    proPlanApple,
  ]);

  group('decisão de plataforma', () {
    test('iOS vende pela Apple, Android e web pelo cartão', () {
      expect(
        PaymentProviderResolver(platform: () => TargetPlatform.iOS).usesApple,
        isTrue,
      );
      for (final platform in [
        TargetPlatform.android,
        TargetPlatform.macOS,
        TargetPlatform.windows,
      ]) {
        final resolver = PaymentProviderResolver(platform: () => platform);
        expect(resolver.usesApple, isFalse, reason: '$platform');
        expect(resolver.usesCardCheckout, isTrue, reason: '$platform');
      }
      expect(
        PaymentProviderResolver(
          platform: () => TargetPlatform.iOS,
          isWeb: () => true,
        ).usesApple,
        isFalse,
      );
    });

    test('a plataforma padrão dos testes (Android) cobra pelo cartão', () {
      expect(PaymentProviderResolver().usesCardCheckout, isTrue);
    });

    test('no Android nada do plugin é tocado', () async {
      final android = build(platform: TargetPlatform.android);

      await android.start();
      await android.loadProducts([plusPlanApple]);
      await android.restore();
      await android.buy(plusPlanApple);

      expect(android.isActive, isFalse);
      expect(iap.startCalls, 0);
      expect(iap.queryCalls, 0);
      expect(iap.bought, isEmpty);
      expect(android.status, ApplePurchaseStatus.idle);
      android.dispose();
    });

    test('iOS sem suporte do serviço também fica inativo', () async {
      iap.supported = false;
      await controller.start();
      expect(controller.isActive, isFalse);
      expect(iap.startCalls, 0);
    });
  });

  group('catálogo', () {
    test('mostra o preço da App Store, nunca o do backend', () async {
      await loaded();

      expect(controller.catalogStatus, AppleCatalogStatus.ready);
      expect(controller.priceOf(plusPlanApple), 'R\$ 12,90');
      expect(controller.priceOf(proPlanApple), 'R\$ 24,90');
      expect(controller.priceOf(freePlan), isNull);
    });

    test('plano sem produto na loja fica indisponível', () async {
      iap.products = [plusProduct];
      await loaded();

      expect(controller.isUnavailable(plusPlanApple), isFalse);
      expect(controller.isUnavailable(proPlanApple), isTrue);
      expect(controller.notFoundProductIds, {proProductId});
    });

    test('App Store indisponível', () async {
      iap.available = false;
      await loaded();
      expect(controller.catalogStatus, AppleCatalogStatus.unavailable);
      expect(iap.queryCalls, 0);
    });

    test('nenhum produto encontrado', () async {
      iap.products = [];
      await loaded();
      expect(controller.catalogStatus, AppleCatalogStatus.unavailable);
    });

    test('plano sem appleProductId não consulta a loja', () async {
      await controller.loadProducts([freePlan, plusPlan]);
      expect(controller.catalogStatus, AppleCatalogStatus.unavailable);
      expect(iap.queryCalls, 0);
    });

    test('falha ao buscar vira erro e dá para tentar de novo', () async {
      iap.queryError = const IapException('boom');
      await loaded();
      expect(controller.catalogStatus, AppleCatalogStatus.error);

      iap.queryError = null;
      await loaded();
      expect(controller.catalogStatus, AppleCatalogStatus.ready);
    });
  });

  group('compra', () {
    setUp(() async {
      await controller.start();
      await loaded();
    });

    test('ok: manda o JWS ao backend, só então finaliza e libera', () async {
      iap.onBuy = (product) => [
        purchased(product.id, transactionId: '2001', jws: 'jws-2001'),
      ];
      final sub = _appleSub();
      repository.appleResult = Right(sub);
      repository.subscriptionResult = Right(sub);

      await controller.buy(plusPlanApple);
      await pumpEventQueue();

      expect(iap.bought.single.productId, plusProductId);
      expect(iap.bought.single.userId, userId);
      expect(repository.appleCalls.single.productId, plusProductId);
      expect(repository.appleCalls.single.transactionId, '2001');
      expect(repository.appleCalls.single.jws, 'jws-2001');
      expect(iap.completed.single.transactionId, '2001');
      expect(controller.status, ApplePurchaseStatus.success);
      expect(controller.subscription, sub);
      expect(controller.hasUndeliveredPurchase, isFalse);
      expect(refreshes, 1);
    });

    test('o plano só muda depois da resposta do backend', () async {
      iap.onBuy = (product) => [purchased(product.id)];
      repository.appleResult = Right(_appleSub());
      await controller.buy(plusPlanApple);

      // Plugin já disse "comprou", backend ainda não respondeu.
      expect(controller.status, ApplePurchaseStatus.purchasing);
      expect(controller.subscription, isNull);
      expect(iap.completed, isEmpty);
      await pumpEventQueue();
      expect(controller.subscription, isNotNull);
    });

    test('cancelada pelo usuário não é erro', () async {
      iap.onBuy = (product) => [
        IapPurchase(
          status: IapPurchaseStatus.canceled,
          productId: product.id,
        ),
      ];

      await controller.buy(plusPlanApple);
      await pumpEventQueue();

      expect(controller.status, ApplePurchaseStatus.canceled);
      expect(controller.message, isNull);
      expect(repository.appleCalls, isEmpty);
      expect(iap.completed, isEmpty);
      expect(controller.canPurchase, isTrue);
    });

    test('pendente (pedir para comprar) avisa e libera quando aprovar', () async {
      iap.onBuy = (product) => [
        IapPurchase(status: IapPurchaseStatus.pending, productId: product.id),
      ];
      await controller.buy(plusPlanApple);
      await pumpEventQueue();

      expect(controller.status, ApplePurchaseStatus.pending);
      expect(controller.message, contains('aprovação'));
      expect(repository.appleCalls, isEmpty);

      repository.appleResult = Right(_appleSub());
      iap.emit(purchased(plusProductId, transactionId: '3001'));
      await pumpEventQueue();

      expect(controller.status, ApplePurchaseStatus.success);
      expect(iap.completed.single.transactionId, '3001');
    });

    test('falha de rede NÃO finaliza e guarda para reenviar', () async {
      iap.onBuy = (product) => [purchased(product.id, transactionId: '4001')];
      repository.appleResult = const Left(
        ApiFailure('Sem conexão.', code: ApiFailure.networkError),
      );

      await controller.buy(plusPlanApple);
      await pumpEventQueue();

      expect(controller.status, ApplePurchaseStatus.error);
      expect(controller.hasUndeliveredPurchase, isTrue);
      expect(iap.completed, isEmpty);
      expect(controller.subscription, isNull);

      // Próxima abertura: a Apple ainda lista a transação e o backend responde.
      repository.appleResult = Right(_appleSub());
      iap.unfinishedList = [purchased(plusProductId, transactionId: '4001')];
      await controller.resync();
      await pumpEventQueue();

      expect(repository.appleCalls, hasLength(2));
      expect(iap.completed.single.transactionId, '4001');
      expect(controller.hasUndeliveredPurchase, isFalse);
      expect(controller.subscription, isNotNull);
    });

    for (final (statusCode, code) in [
      (502, 'APPLE_UNAVAILABLE'),
      (503, 'APPLE_NOT_CONFIGURED'),
    ]) {
      test('$statusCode $code NÃO finaliza', () async {
        iap.onBuy = (product) => [purchased(product.id)];
        repository.appleResult = Left(
          ApiFailure('Apple fora do ar', code: code, statusCode: statusCode),
        );

        await controller.buy(plusPlanApple);
        await pumpEventQueue();

        expect(iap.completed, isEmpty);
        expect(controller.hasUndeliveredPurchase, isTrue);
        expect(controller.status, ApplePurchaseStatus.error);
        expect(controller.message, contains('guardada na Apple'));
      });
    }

    test('409 de conflito: mostra o motivo, não finaliza, não repete', () async {
      iap.onBuy = (product) => [purchased(product.id, transactionId: '5001')];
      repository.appleResult = const Left(
        ApiFailure(
          'Já existe assinatura',
          code: 'ALREADY_SUBSCRIBED_OTHER_SOURCE',
          statusCode: 409,
        ),
      );

      await controller.buy(plusPlanApple);
      await pumpEventQueue();

      expect(controller.status, ApplePurchaseStatus.error);
      expect(controller.failureCode, 'ALREADY_SUBSCRIBED_OTHER_SOURCE');
      expect(controller.message, contains('assinatura ativa'));
      expect(iap.completed, isEmpty);

      // O mesmo evento de novo não bate no backend outra vez na sessão.
      iap.emit(purchased(plusProductId, transactionId: '5001'));
      await pumpEventQueue();
      expect(repository.appleCalls, hasLength(1));
    });

    test('409 NOT_ACTIVE finaliza mesmo assim e atualiza o estado', () async {
      iap.onBuy = (product) => [purchased(product.id, transactionId: '6001')];
      repository.appleResult = const Left(
        ApiFailure(
          'Não está ativa',
          code: 'APPLE_SUBSCRIPTION_NOT_ACTIVE',
          statusCode: 409,
        ),
      );

      await controller.buy(plusPlanApple);
      await pumpEventQueue();

      expect(iap.completed.single.transactionId, '6001');
      expect(controller.status, ApplePurchaseStatus.error);
      expect(repository.getSubscriptionCalls, 1);
      expect(refreshes, 1);
    });

    test('sem login não valida nem finaliza', () async {
      userId = null;
      iap.emit(purchased(plusProductId, transactionId: '7001'));
      await pumpEventQueue();

      expect(repository.appleCalls, isEmpty);
      expect(iap.completed, isEmpty);
    });

    test('duas notificações da mesma transação viram uma chamada', () async {
      repository.appleResult = Right(_appleSub());
      iap.emit(purchased(plusProductId, transactionId: '8001'));
      iap.emit(purchased(plusProductId, transactionId: '8001'));
      await pumpEventQueue();

      expect(repository.appleCalls, hasLength(1));
    });

    test('compra sem JWS é erro e nunca vai ao backend', () async {
      iap.onBuy = (product) => [
        IapPurchase(
          status: IapPurchaseStatus.purchased,
          productId: product.id,
          transactionId: '9001',
        ),
      ];

      await controller.buy(plusPlanApple);
      await pumpEventQueue();

      expect(controller.status, ApplePurchaseStatus.error);
      expect(repository.appleCalls, isEmpty);
      expect(iap.completed, isEmpty);
    });

    test('erro ao abrir a compra volta a permitir tentar de novo', () async {
      iap.buyError = const IapException('x');
      await controller.buy(plusPlanApple);

      expect(controller.status, ApplePurchaseStatus.error);
      expect(controller.canPurchase, isTrue);
    });

    test('compra pendente de entrega duplicada pede reenvio', () async {
      iap.buyError = const IapException(
        'dup',
        code: 'storekit_duplicate_product_object',
      );
      iap.unfinishedList = [purchased(plusProductId, transactionId: '1100')];
      repository.appleResult = Right(_appleSub());

      await controller.buy(plusPlanApple);
      await pumpEventQueue();

      expect(repository.appleCalls.single.transactionId, '1100');
      expect(iap.completed.single.transactionId, '1100');
    });

    test('renovação que chega sozinha é entregue sem mostrar aviso', () async {
      repository.appleResult = Right(_appleSub());
      iap.emit(purchased(plusProductId, transactionId: '1200'));
      await pumpEventQueue();

      expect(iap.completed.single.transactionId, '1200');
      expect(controller.status, ApplePurchaseStatus.idle);
      expect(refreshes, 1);
    });

    test('acknowledge volta ao ocioso e reset limpa a sessão', () async {
      iap.onBuy = (product) => [purchased(product.id)];
      repository.appleResult = Right(_appleSub());
      await controller.buy(plusPlanApple);
      await pumpEventQueue();
      expect(controller.status, ApplePurchaseStatus.success);

      controller.acknowledge();
      expect(controller.status, ApplePurchaseStatus.idle);
      controller.reset();
      expect(controller.subscription, isNull);
    });

    test('não compra sem catálogo carregado', () async {
      iap.products = [];
      final other = build();
      await other.start();
      await other.loadProducts([plusPlanApple]);
      await other.buy(plusPlanApple);

      expect(iap.bought, isEmpty);
      other.dispose();
    });
  });

  group('restaurar compras', () {
    setUp(() async {
      await controller.start();
      await loaded();
    });

    test('com assinatura na conta Apple: confirma no backend', () async {
      iap.restorable = [purchased(plusProductId, transactionId: '1300')];
      repository.appleResult = Right(_appleSub());

      await controller.restore();

      expect(controller.status, ApplePurchaseStatus.restored);
      expect(repository.appleCalls.single.transactionId, '1300');
      expect(iap.completed.single.transactionId, '1300');
      expect(refreshes, 1);
    });

    test('sem nada para restaurar', () async {
      iap.restorable = [];

      await controller.restore();

      expect(controller.status, ApplePurchaseStatus.nothingToRestore);
      expect(controller.message, contains('Não encontramos'));
      expect(repository.appleCalls, isEmpty);
    });

    test('backend recusa: erro, nada finalizado', () async {
      iap.restorable = [purchased(plusProductId, transactionId: '1400')];
      repository.appleResult = const Left(
        ApiFailure(
          'Outra conta',
          code: 'APPLE_TRANSACTION_LINKED_TO_OTHER_USER',
          statusCode: 409,
        ),
      );

      await controller.restore();

      expect(controller.status, ApplePurchaseStatus.error);
      expect(controller.message, contains('outra conta'));
      expect(iap.completed, isEmpty);
    });

    test('falha do plugin ao restaurar vira erro', () async {
      iap.restoreError = const IapException('x');
      await controller.restore();
      expect(controller.status, ApplePurchaseStatus.error);
    });
  });

  group('o que cada plano faz no iOS', () {
    ApplePlanAction action(
      plan, {
      Subscription? subscription,
      current,
    }) => controller.actionFor(
      plan,
      subscription: subscription,
      currentPlan: current ?? freePlan,
    );

    setUp(() async {
      await controller.start();
      await loaded();
    });

    test('sem assinatura: Free é o atual, pagos compram', () {
      expect(action(freePlan), ApplePlanAction.current);
      expect(action(plusPlanApple), ApplePlanAction.buy);
      expect(action(proPlanApple), ApplePlanAction.buy);
    });

    test('assinatura da Apple: atual, trocar compra, Free gerencia', () {
      final sub = _appleSub();
      expect(
        action(plusPlanApple, subscription: sub, current: plusPlanApple),
        ApplePlanAction.current,
      );
      expect(
        action(proPlanApple, subscription: sub, current: plusPlanApple),
        ApplePlanAction.buy,
      );
      expect(
        action(freePlan, subscription: sub, current: plusPlanApple),
        ApplePlanAction.manage,
      );
    });

    test('assinatura do cartão ativa: só estado, nada de comprar', () {
      final sub = buildSubscription(plan: plusPlanApple);
      expect(
        action(plusPlanApple, subscription: sub, current: plusPlanApple),
        ApplePlanAction.current,
      );
      expect(
        action(proPlanApple, subscription: sub, current: plusPlanApple),
        ApplePlanAction.blocked,
      );
      expect(
        action(freePlan, subscription: sub, current: plusPlanApple),
        ApplePlanAction.blocked,
      );
    });

    test('assinatura do cartão vencida e sem acesso libera comprar', () {
      final sub = buildSubscription(
        status: SubscriptionStatus.expired,
        plan: plusPlanApple,
      );
      expect(action(plusPlanApple, subscription: sub), ApplePlanAction.buy);
    });

    test('plano sem produto na loja', () async {
      final unknown = planWithApple(proPlan, 'app.leme.inexistente');
      await controller.loadProducts([unknown]);
      expect(action(unknown), ApplePlanAction.unavailable);
      expect(action(plusPlan), ApplePlanAction.unavailable);
    });
  });

  group('gerenciar assinatura', () {
    test('abre o link do backend', () async {
      await controller.openManage(
        buildSubscription(
          source: SubscriptionSource.apple,
          manageUrl: 'https://apps.apple.com/account/subscriptions',
        ),
      );
      expect(
        launched.toString(),
        'https://apps.apple.com/account/subscriptions',
      );
    });

    test('sem link do backend usa o padrão da Apple', () async {
      await controller.openManage(
        buildSubscription(source: SubscriptionSource.apple),
      );
      expect(launched.toString(), contains('apps.apple.com'));
    });

    test('usa a folha nativa da Apple quando ela abre', () async {
      iap.manageSheetOpens = true;
      final opened = await controller.openManage(
        buildSubscription(source: SubscriptionSource.apple),
      );
      expect(opened, isTrue);
      expect(iap.manageSheetCalls, 1);
      expect(launched, isNull);
    });

    test('se a folha nativa não abre, cai no link da App Store', () async {
      iap.manageSheetOpens = false;
      await controller.openManage(
        buildSubscription(source: SubscriptionSource.apple),
      );
      expect(iap.manageSheetCalls, 1);
      expect(launched.toString(), contains('apps.apple.com'));
    });
  });
}
