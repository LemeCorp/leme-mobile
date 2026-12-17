import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import '../../domain/services/iap_service.dart';

/// Compra interna da App Store (StoreKit 2, padrão do plugin; o app exige
/// iOS 15+). Só o iOS toca o plugin: em qualquer outra plataforma
/// [isSupported] é falso e `InAppPurchase.instance` nem é acessado, então o
/// Android nunca conecta ao Google Play Billing por causa deste serviço.
///
/// O que vai ao backend: `purchaseID` (id da transação), `productID` e o JWS
/// da transação (`verificationData.serverVerificationData`).
class StoreKitIapService implements IapService {
  final TargetPlatform Function() _platform;
  final bool Function() _isWeb;

  StoreKitIapService({
    TargetPlatform Function()? platform,
    bool Function()? isWeb,
  }) : _platform = platform ?? (() => defaultTargetPlatform),
       _isWeb = isWeb ?? (() => kIsWeb);

  final StreamController<IapPurchase> _purchases =
      StreamController<IapPurchase>.broadcast();
  final Map<String, ProductDetails> _details = {};
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  int? _restoredCount;

  /// Tempo para os eventos "restored" chegarem depois que o plugin termina.
  static const _restoreGrace = Duration(milliseconds: 400);

  @override
  bool get isSupported => !_isWeb() && _platform() == TargetPlatform.iOS;

  @override
  Stream<IapPurchase> get purchases => _purchases.stream;

  @override
  Future<void> start() async {
    if (!isSupported || _subscription != null) return;
    _subscription = InAppPurchase.instance.purchaseStream.listen(
      (batch) {
        for (final details in batch) {
          final purchase = _map(details);
          if (purchase.status == IapPurchaseStatus.restored) {
            _restoredCount = (_restoredCount ?? 0) + 1;
          }
          _purchases.add(purchase);
        }
      },
      onError: (Object error) => _purchases.add(
        IapPurchase(
          status: IapPurchaseStatus.error,
          productId: '',
          errorMessage: _describe(error),
        ),
      ),
    );
  }

  @override
  Future<bool> isAvailable() async {
    if (!isSupported) return false;
    try {
      return await InAppPurchase.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<IapCatalog> queryProducts(Set<String> ids) async {
    if (!isSupported || ids.isEmpty) return const IapCatalog();
    final response = await InAppPurchase.instance.queryProductDetails(ids);
    if (response.error != null) {
      throw IapException(response.error!.message, code: response.error!.code);
    }
    for (final product in response.productDetails) {
      _details[product.id] = product;
    }
    return IapCatalog(
      products: [
        for (final p in response.productDetails)
          IapProduct(
            id: p.id,
            title: p.title,
            description: p.description,
            price: p.price,
            rawPrice: p.rawPrice,
            currencyCode: p.currencyCode,
          ),
      ],
      notFoundIds: response.notFoundIDs.toSet(),
    );
  }

  @override
  Future<void> buy(IapProduct product, {required String userId}) async {
    final details = _details[product.id];
    if (!isSupported || details == null) {
      throw const IapException('Produto indisponível na App Store.');
    }
    try {
      await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: Sk2PurchaseParam(
          productDetails: details,
          // Vira o appAccountToken da transação. O StoreKit só aceita UUID.
          applicationUserName: _isUuid(userId) ? userId : null,
        ),
      );
    } on IapException {
      rethrow;
    } catch (error) {
      throw IapException(_describe(error), code: _code(error));
    }
  }

  @override
  Future<int> restore() async {
    if (!isSupported) return 0;
    _restoredCount = 0;
    try {
      await InAppPurchase.instance.restorePurchases();
      await Future<void>.delayed(_restoreGrace);
      return _restoredCount ?? 0;
    } catch (error) {
      throw IapException(_describe(error), code: _code(error));
    } finally {
      _restoredCount = null;
    }
  }

  @override
  Future<void> complete(IapPurchase purchase) async {
    final handle = purchase.handle;
    if (!isSupported) return;
    if (handle is PurchaseDetails) {
      await InAppPurchase.instance.completePurchase(handle);
      return;
    }
    // Vindo de [unfinished]: não há PurchaseDetails, só o id da transação.
    final id = int.tryParse(purchase.transactionId ?? '');
    if (id != null) await SK2Transaction.finish(id);
  }

  @override
  Future<bool> showManageSubscriptions() async {
    if (!isSupported) return false;
    try {
      await InAppPurchase.instance
          .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>()
          .showManageSubscriptions();
      return true;
    } catch (error) {
      debugPrint('[iap] folha de gerenciar assinaturas falhou: $error');
      return false;
    }
  }

  @override
  Future<List<IapPurchase>> unfinished() async {
    if (!isSupported) return const [];
    try {
      final transactions = await SK2Transaction.unfinishedTransactions();
      return [
        for (final t in transactions)
          IapPurchase(
            status: IapPurchaseStatus.purchased,
            productId: t.productId,
            transactionId: t.id,
            signedTransaction: t.receiptData,
          ),
      ];
    } catch (_) {
      return const [];
    }
  }

  IapPurchase _map(PurchaseDetails details) {
    final status = switch (details.status) {
      PurchaseStatus.purchased => IapPurchaseStatus.purchased,
      PurchaseStatus.restored => IapPurchaseStatus.restored,
      PurchaseStatus.pending => IapPurchaseStatus.pending,
      PurchaseStatus.canceled => IapPurchaseStatus.canceled,
      PurchaseStatus.error => IapPurchaseStatus.error,
    };
    return IapPurchase(
      status: status,
      productId: details.productID,
      transactionId: details.purchaseID,
      signedTransaction: details.verificationData.serverVerificationData,
      errorMessage: details.error?.message,
      handle: details,
    );
  }

  String _describe(Object error) => error is IAPError
      ? error.message
      : 'Não foi possível falar com a App Store.';

  String? _code(Object error) => error is IAPError ? error.code : null;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool _isUuid(String value) => _uuid.hasMatch(value);
}
