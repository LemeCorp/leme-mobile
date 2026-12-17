import 'dart:async';

/// Produto de assinatura da App Store, já com o preço no formato do país
/// da conta Apple do usuário. No iOS esse preço é o que vale: nunca mostre o
/// `priceCents` do plano.
class IapProduct {
  final String id;
  final String title;
  final String description;

  /// Texto pronto para mostrar (ex.: "R$ 19,90").
  final String price;
  final double rawPrice;
  final String currencyCode;

  const IapProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.rawPrice,
    required this.currencyCode,
  });
}

/// Resultado de buscar produtos na App Store. [notFoundIds] são os que a loja
/// não conhece (ainda não aprovados, id errado ou conta sem acordo ativo).
class IapCatalog {
  final List<IapProduct> products;
  final Set<String> notFoundIds;

  const IapCatalog({this.products = const [], this.notFoundIds = const {}});
}

enum IapPurchaseStatus { purchased, restored, pending, canceled, error }

/// Evento de compra vindo da loja.
///
/// Para o backend vão só três campos: [productId], [transactionId] e
/// [signedTransaction] (JWS assinado pela Apple, StoreKit 2).
class IapPurchase {
  final IapPurchaseStatus status;
  final String productId;
  final String? transactionId;

  /// JWS da transação (StoreKit 2). Nunca registrar em log.
  final String? signedTransaction;
  final String? errorMessage;

  /// Referência interna do plugin usada por [IapService.complete]. Opaco.
  final Object? handle;

  const IapPurchase({
    required this.status,
    required this.productId,
    this.transactionId,
    this.signedTransaction,
    this.errorMessage,
    this.handle,
  });

  /// Compra com dados suficientes para o backend validar.
  bool get isDeliverable =>
      (status == IapPurchaseStatus.purchased ||
          status == IapPurchaseStatus.restored) &&
      (transactionId?.isNotEmpty ?? false) &&
      (signedTransaction?.isNotEmpty ?? false);
}

class IapException implements Exception {
  final String message;
  final String? code;

  const IapException(this.message, {this.code});

  @override
  String toString() => 'IapException(${code ?? '-'}): $message';
}

/// Porta para a compra interna da loja. No app existe uma implementação real
/// (só iOS) e um fake para os testes. Fora do iOS [isSupported] é falso e
/// nada do plugin é tocado (o Android nunca conecta ao Google Play Billing).
abstract class IapService {
  bool get isSupported;

  /// Eventos de compra. Precisa estar escutado desde a abertura do app, senão
  /// transações pendentes (renovação, compra interrompida) se perdem.
  Stream<IapPurchase> get purchases;

  /// Liga o plugin. Idempotente; sem efeito fora do iOS.
  Future<void> start();

  Future<bool> isAvailable();

  Future<IapCatalog> queryProducts(Set<String> ids);

  /// Abre a folha de compra da Apple. O resultado chega em [purchases].
  /// [userId] vira o `appAccountToken` (precisa ser UUID, senão é ignorado).
  Future<void> buy(IapProduct product, {required String userId});

  /// Pede à Apple as assinaturas ativas da conta. Cada uma chega em
  /// [purchases] como restored. Devolve quantas vieram (0 = nada a restaurar).
  Future<int> restore();

  /// Avisa a Apple que a entrega foi feita. Só depois do backend aceitar.
  Future<void> complete(IapPurchase purchase);

  /// Transações que a Apple ainda considera não entregues (ex.: o backend
  /// estava fora do ar na compra). Devolve no mesmo formato de [purchases].
  Future<List<IapPurchase>> unfinished();

  /// Abre a folha nativa da Apple "Gerenciar assinaturas" (StoreKit). Ao
  /// contrário do link da web, ela mostra também as assinaturas de teste
  /// (sandbox/TestFlight). Devolve falso se não abriu, e aí vale o link.
  Future<bool> showManageSubscriptions();
}
