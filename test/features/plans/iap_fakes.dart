import 'dart:async';

import 'package:finance_app_mobile/features/plans/domain/entities/plan.dart';
import 'package:finance_app_mobile/features/plans/domain/services/iap_service.dart';

import 'fakes.dart';

const plusProductId = 'br.com.leme.plus.monthly';
const proProductId = 'br.com.leme.pro.monthly';

Plan planWithApple(Plan plan, String productId) => Plan(
  id: plan.id,
  type: plan.type,
  name: plan.name,
  price: plan.price,
  billingPeriod: plan.billingPeriod,
  active: plan.active,
  appleProductId: productId,
  features: plan.features,
  createdAt: plan.createdAt,
  updatedAt: plan.updatedAt,
);

/// Planos do catálogo já com o produto da App Store.
final plusPlanApple = planWithApple(plusPlan, plusProductId);
final proPlanApple = planWithApple(proPlan, proProductId);

const plusProduct = IapProduct(
  id: plusProductId,
  title: 'Leme Plus',
  description: 'Plano Plus',
  price: 'R\$ 12,90',
  rawPrice: 12.9,
  currencyCode: 'BRL',
);

const proProduct = IapProduct(
  id: proProductId,
  title: 'Leme Pro',
  description: 'Plano Pro',
  price: 'R\$ 24,90',
  rawPrice: 24.9,
  currencyCode: 'BRL',
);

IapPurchase purchased(
  String productId, {
  String transactionId = '1000',
  String jws = 'jws-1000',
  IapPurchaseStatus status = IapPurchaseStatus.purchased,
}) => IapPurchase(
  status: status,
  productId: productId,
  transactionId: transactionId,
  signedTransaction: jws,
);

/// Loja falsa: nenhum plugin é tocado. Os eventos de compra são emitidos pelo
/// teste (ou por [onBuy], que simula a resposta da folha de compra).
class FakeIapService implements IapService {
  bool supported = true;
  bool available = true;
  Object? queryError;
  Object? buyError;
  Object? restoreError;
  List<IapProduct> products = [plusProduct, proProduct];
  Set<String> notFound = {};

  /// Eventos emitidos quando o usuário "compra".
  List<IapPurchase> Function(IapProduct product)? onBuy;

  /// Assinaturas devolvidas por [restore] (cada uma vira evento restored).
  List<IapPurchase> restorable = [];

  /// Transações que a Apple ainda considera não entregues.
  List<IapPurchase> unfinishedList = [];

  final _controller = StreamController<IapPurchase>.broadcast();
  int startCalls = 0;
  int queryCalls = 0;
  final bought = <({String productId, String userId})>[];
  final completed = <IapPurchase>[];

  void emit(IapPurchase purchase) => _controller.add(purchase);

  @override
  bool get isSupported => supported;

  @override
  Stream<IapPurchase> get purchases => _controller.stream;

  @override
  Future<void> start() async => startCalls++;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<IapCatalog> queryProducts(Set<String> ids) async {
    queryCalls++;
    if (queryError != null) throw queryError!;
    return IapCatalog(
      products: products.where((p) => ids.contains(p.id)).toList(),
      notFoundIds: {
        ...notFound,
        ...ids.where((id) => !products.any((p) => p.id == id)),
      },
    );
  }

  @override
  Future<void> buy(IapProduct product, {required String userId}) async {
    if (buyError != null) throw buyError!;
    bought.add((productId: product.id, userId: userId));
    for (final event in onBuy?.call(product) ?? const <IapPurchase>[]) {
      emit(event);
    }
  }

  @override
  Future<int> restore() async {
    if (restoreError != null) throw restoreError!;
    for (final item in restorable) {
      emit(
        IapPurchase(
          status: IapPurchaseStatus.restored,
          productId: item.productId,
          transactionId: item.transactionId,
          signedTransaction: item.signedTransaction,
        ),
      );
    }
    return restorable.length;
  }

  @override
  Future<void> complete(IapPurchase purchase) async => completed.add(purchase);

  @override
  Future<List<IapPurchase>> unfinished() async => unfinishedList;

  /// Resposta da folha nativa "Gerenciar assinaturas" (falso = usa o link).
  bool manageSheetOpens = false;
  int manageSheetCalls = 0;

  @override
  Future<bool> showManageSubscriptions() async {
    manageSheetCalls++;
    return manageSheetOpens;
  }
}
