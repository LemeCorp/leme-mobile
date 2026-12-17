import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/services/iap_rejected_store.dart';
import '../../domain/services/iap_service.dart';
import '../../domain/services/payment_provider_resolver.dart';
import '../../domain/services/subscription_capabilities.dart';
import '../../domain/usecases/subscription_usecases.dart';

/// Situação da lista de produtos da App Store (preços).
enum AppleCatalogStatus {
  /// Ainda não buscou (ou não é iOS).
  idle,
  loading,

  /// Produtos carregados. Plano sem produto = indisponível ([isUnavailable]).
  ready,

  /// App Store fora do ar, bloqueada no aparelho ou sem nenhum produto.
  unavailable,

  /// Falha ao buscar (rede, plugin). Dá para tentar de novo.
  error,
}

/// Situação do fluxo de compra / restauração em andamento.
enum ApplePurchaseStatus {
  idle,

  /// Folha de compra da Apple aberta ou abrindo.
  purchasing,

  /// Apple aguarda aprovação (Pedir para Comprar, SCA). Sem acesso ainda.
  pending,

  /// Compra feita; backend validando com a Apple.
  verifying,

  /// Backend confirmou: acesso liberado. [ApplePurchaseController.subscription]
  /// traz a assinatura nova.
  success,

  /// Usuário fechou a folha de compra. Não é erro: volte ao normal sem aviso.
  canceled,

  /// Falhou. [ApplePurchaseController.message] explica; veja também
  /// [ApplePurchaseController.hasUndeliveredPurchase].
  error,

  /// Restaurando compras na Apple.
  restoring,

  /// Compras restauradas e confirmadas pelo backend.
  restored,

  /// A conta Apple não tem assinatura ativa para restaurar.
  nothingToRestore,
}

/// O que o botão de um plano deve fazer no iOS.
enum ApplePlanAction {
  /// É o plano do usuário agora. Sem ação.
  current,

  /// Comprar pela Apple ([ApplePurchaseController.buy]).
  buy,

  /// Assinatura da Apple: troca/cancelamento acontecem no gerenciador da
  /// Apple ([ApplePurchaseController.openManage]).
  manage,

  /// Sem produto na App Store (ainda não configurado ou não encontrado).
  unavailable,

  /// Há assinatura de outra origem (cartão) ativa: o iOS só mostra estado,
  /// sem comprar nem ensinar a pagar fora da Apple.
  blocked,
}

/// Compra interna do iOS (StoreKit via [IapService]) do começo ao fim.
///
/// - Singleton, iniciado em `main()` ([start]): precisa escutar as compras
///   desde a abertura do app, senão renovações e compras interrompidas se
///   perdem. Fora do iOS não faz nada.
/// - Quem decide o acesso é o backend. O plugin só entrega o JWS; o plano só
///   muda depois da resposta 200/201 do backend.
/// - A transação só é finalizada na Apple (`complete`) depois de 200/201 ou de
///   409 APPLE_SUBSCRIPTION_NOT_ACTIVE. Falha de rede/502/503 não finaliza: a
///   compra fica guardada na Apple e é reenviada na próxima abertura ([resync]).
///
/// Para a tela: use [catalogStatus]/[priceOf] (preços), [status]/[message]
/// (andamento da compra), [actionFor] (o que cada plano faz), [buy],
/// [restore] e [openManage]. Ver `iap-ios-app-states.md` em Shared.
class ApplePurchaseController extends ChangeNotifier {
  final IapService _iap;
  final PaymentProviderResolver _resolver;
  final RegisterAppleTransactionUseCase _register;
  final GetSubscriptionUseCase _getSubscription;
  final Future<String?> Function() _userId;
  final Future<void> Function()? _onSubscriptionChanged;
  final Future<bool> Function(Uri uri) _launch;
  final IapRejectedStore _rejectedStore;

  ApplePurchaseController({
    required this._iap,
    required this._resolver,
    required this._register,
    required this._getSubscription,
    required this._userId,
    this._onSubscriptionChanged,
    Future<bool> Function(Uri uri)? launch,
    IapRejectedStore? rejectedStore,
  }) : _launch =
           launch ??
           ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication)),
       _rejectedStore = rejectedStore ?? MemoryIapRejectedStore();

  StreamSubscription<IapPurchase>? _events;
  bool _started = false;

  AppleCatalogStatus _catalogStatus = AppleCatalogStatus.idle;
  final Map<String, IapProduct> _products = {};
  Set<String> _notFound = {};

  ApplePurchaseStatus _status = ApplePurchaseStatus.idle;
  String? _message;
  String? _failureCode;
  String? _activeProductId;
  Subscription? _subscription;
  bool _undelivered = false;

  final Map<String, Future<bool>> _inFlight = {};
  final Set<String> _rejected = {};
  bool _rejectedLoaded = false;
  bool _blocked = false;
  int _restoreFailures = 0;

  /// Conta que está usando o app agora. Muda no login/logout ([onSessionStarted]
  /// e [onSessionEnded]); serve para nada de um usuário cruzar para outro.
  String? _sessionUserId;
  int _generation = 0;

  // Guarda contra o "carregando para sempre": se a compra fica numa etapa
  // ocupada por tempo demais, a tela volta ao normal com um aviso.
  Timer? _watchdog;
  Timer? _poller;
  ApplePurchaseStatus? _watched;
  bool _disposed = false;

  /// Folha da Apple aberta: dá tempo de a pessoa autenticar.
  static const _purchasingLimit = Duration(minutes: 4);

  /// Backend validando: cobre os 75 s de espera da API mais finalizar e
  /// atualizar as telas.
  static const _verifyingLimit = Duration(seconds: 100);
  static const _restoringLimit = Duration(seconds: 90);

  /// Enquanto a folha está aberta, olha se a Apple já guardou a compra: o
  /// StoreKit às vezes conclui a compra sem avisar o app.
  static const _pollEvery = Duration(seconds: 3);

  /// Cada passo de fechamento (finalizar na Apple, ler a assinatura, atualizar
  /// telas) tem teto próprio: nenhum deles pode segurar o sucesso.
  static const _stepLimit = Duration(seconds: 12);

  // ---------------------------------------------------------------- estado

  /// Este aparelho vende pela Apple (iOS). Fora disso nada aqui se aplica.
  bool get isActive => _resolver.usesApple && _iap.isSupported;

  AppleCatalogStatus get catalogStatus => _catalogStatus;
  bool get isLoadingCatalog => _catalogStatus == AppleCatalogStatus.loading;

  ApplePurchaseStatus get status => _status;

  /// Texto pronto (pt-BR) para erro, aviso de pendente, sucesso ou "nada a
  /// restaurar". `null` quando não há o que dizer (ex.: compra cancelada).
  String? get message => _message;

  /// `code` do backend na última recusa (ex.: ALREADY_SUBSCRIBED_OTHER_SOURCE).
  String? get failureCode => _failureCode;

  /// Plano em compra agora (produto da App Store), para marcar o botão.
  String? get activeProductId => _activeProductId;

  /// Assinatura devolvida pelo backend na última compra/restauração.
  Subscription? get subscription => _subscription;

  /// Há compra paga na Apple que o backend ainda não confirmou. Ela fica
  /// guardada e é reenviada sozinha; a tela pode mostrar um aviso discreto.
  bool get hasUndeliveredPurchase => _undelivered;

  /// O backend recusou de vez uma compra já paga na Apple (conflito, produto
  /// desconhecido...). O app NÃO reenvia sozinho: o usuário precisa falar com o
  /// suporte. [failureCode] e [message] dizem o motivo quando acabou de
  /// acontecer. "Restaurar compras" tenta de novo de propósito.
  bool get hasBlockedPurchase => _blocked;

  /// Trava os botões enquanto uma compra/restauração roda.
  bool get isBusy => switch (_status) {
    ApplePurchaseStatus.purchasing ||
    ApplePurchaseStatus.verifying ||
    ApplePurchaseStatus.restoring => true,
    _ => false,
  };

  bool get canPurchase =>
      isActive && !isBusy && _catalogStatus == AppleCatalogStatus.ready;

  IapProduct? productFor(Plan plan) {
    final id = plan.appleProductId;
    return id == null ? null : _products[id];
  }

  /// Preço pronto da App Store (ex.: "R$ 19,90"). Nunca use `plan.price` no
  /// iOS. `null` = ainda carregando ou plano sem produto.
  String? priceOf(Plan plan) => productFor(plan)?.price;

  /// Catálogo carregado e este plano não tem produto na loja.
  bool isUnavailable(Plan plan) =>
      !plan.isFree &&
      _catalogStatus == AppleCatalogStatus.ready &&
      productFor(plan) == null;

  @override
  void notifyListeners() {
    if (_disposed) return;
    _syncWatchdog();
    super.notifyListeners();
  }

  void _syncWatchdog() {
    if (!isBusy) {
      _watchdog?.cancel();
      _poller?.cancel();
      _watchdog = _poller = null;
      _watched = null;
      return;
    }
    if (_watched == _status) return;
    _watched = _status;
    _watchdog?.cancel();
    _poller?.cancel();
    _poller = null;
    _watchdog = Timer(switch (_status) {
      ApplePurchaseStatus.purchasing => _purchasingLimit,
      ApplePurchaseStatus.restoring => _restoringLimit,
      _ => _verifyingLimit,
    }, _onStuck);
    if (_status == ApplePurchaseStatus.purchasing) {
      _poller = Timer.periodic(_pollEvery, (_) => unawaited(resync()));
    }
  }

  void _onStuck() {
    if (_disposed || !isBusy || _status != _watched) return;
    _log('travado em $_status: voltando a tela ao normal');
    switch (_status) {
      case ApplePurchaseStatus.verifying:
        _undelivered = true;
        _fail(
          'Não conseguimos confirmar sua compra agora. Ela está guardada na '
          'Apple e confirmamos de novo quando você abrir o app.',
        );
      case ApplePurchaseStatus.restoring:
        _fail('Não foi possível restaurar as compras. Tente de novo.');
      default:
        _fail(
          'Não recebemos a confirmação da Apple. Se a compra foi feita, ela '
          'fica guardada e confirmamos quando você abrir o app. Se não, '
          'tente de novo.',
        );
    }
  }

  /// Registro curto no console (sem JWS nem dados pessoais).
  void _log(String message) => debugPrint('[iap] $message');

  // ---------------------------------------------------------------- partida

  /// Liga a escuta de compras. Chamar no início do app (idempotente).
  Future<void> start() async {
    if (_started || !isActive) return;
    _started = true;
    _events = _iap.purchases.listen(_onEvent);
    await _iap.start();
    unawaited(resync());
  }

  /// Reenvia ao backend compras que a Apple ainda não considera entregues.
  /// Chamar na abertura do app, depois do login e ao abrir a tela de planos.
  Future<void> resync() async {
    if (!isActive || !_started) return;
    final pending = await _iap.unfinished();
    for (final purchase in pending) {
      if (purchase.isDeliverable) unawaited(_deliver(purchase));
    }
  }

  Future<void> _loadRejected() async {
    if (_rejectedLoaded) return;
    try {
      _rejected.addAll(await _rejectedStore.load());
    } catch (_) {
      // Sem a lista, no pior caso reenvia uma vez (o backend recusa igual).
    }
    _rejectedLoaded = true;
  }

  /// Limpa o estado de sessão (logout/troca de usuário). Mantém os produtos.
  void reset() {
    _generation++;
    _status = ApplePurchaseStatus.idle;
    _message = null;
    _failureCode = null;
    _activeProductId = null;
    _subscription = null;
    _undelivered = false;
    _blocked = false;
    _rejected.clear();
    _rejectedLoaded = false;
    unawaited(_rejectedStore.clear().catchError((_) {}));
    notifyListeners();
  }

  /// Sessão aberta (login, biometria, app aberto já logado). Se mudou o
  /// usuário, limpa tudo do anterior antes de reenviar compras pendentes.
  Future<void> onSessionStarted(String? userId) async {
    final previous = _sessionUserId;
    _sessionUserId = userId;
    if (previous != null && previous != userId) reset();
    await resync();
  }

  /// Sessão encerrada (sair da conta, sessão expirada).
  void onSessionEnded() {
    _sessionUserId = null;
    reset();
  }

  /// Volta o fluxo para [ApplePurchaseStatus.idle] depois que a tela mostrou
  /// sucesso, cancelamento ou erro.
  void acknowledge() {
    if (isBusy) return;
    _status = ApplePurchaseStatus.idle;
    _message = null;
    _failureCode = null;
    _activeProductId = null;
    notifyListeners();
  }

  // --------------------------------------------------------------- catálogo

  /// Busca na App Store os produtos dos [plans] (pelo `appleProductId`).
  Future<void> loadProducts(List<Plan> plans) async {
    if (!isActive) return;
    final ids = <String>{
      for (final plan in plans)
        if (!plan.isFree && plan.appleProductId != null) plan.appleProductId!,
    };
    _catalogStatus = AppleCatalogStatus.loading;
    notifyListeners();

    try {
      if (ids.isEmpty || !await _iap.isAvailable()) {
        _catalogStatus = AppleCatalogStatus.unavailable;
      } else {
        final catalog = await _iap.queryProducts(ids);
        // Soma ao que já veio (a tela de assinatura busca só o plano dela).
        _products.addEntries(catalog.products.map((p) => MapEntry(p.id, p)));
        _notFound = catalog.notFoundIds;
        _catalogStatus = _products.isEmpty
            ? AppleCatalogStatus.unavailable
            : AppleCatalogStatus.ready;
      }
    } catch (_) {
      _catalogStatus = AppleCatalogStatus.error;
    }
    notifyListeners();
  }

  /// Ids que a App Store não reconheceu na última busca.
  Set<String> get notFoundProductIds => _notFound;

  // ------------------------------------------------------------ o que fazer

  /// Ação do botão de [plan] no iOS, dado o estado atual do usuário.
  ApplePlanAction actionFor(
    Plan plan, {
    required Subscription? subscription,
    required Plan? currentPlan,
  }) {
    final live = subscription != null && _isLive(subscription);

    if (live && subscription.isAsaas) {
      // Cartão ativo: só estado. Nada de comprar por cima (cobraria 2x).
      return currentPlan?.id == plan.id
          ? ApplePlanAction.current
          : ApplePlanAction.blocked;
    }

    if (live && subscription.isApple) {
      if (currentPlan?.id == plan.id && !subscription.isCanceled) {
        return ApplePlanAction.current;
      }
      // Free é "cancelar": só no gerenciador da Apple.
      if (plan.isFree) return ApplePlanAction.manage;
    }

    if (plan.isFree) return ApplePlanAction.current;
    if (currentPlan?.id == plan.id && !(subscription?.isCanceled ?? false)) {
      return ApplePlanAction.current;
    }
    if (plan.appleProductId == null || isUnavailable(plan)) {
      return ApplePlanAction.unavailable;
    }
    return ApplePlanAction.buy;
  }

  /// Assinatura ainda vale (acesso ou cobrança em andamento).
  bool _isLive(Subscription s) =>
      s.hasAccess || s.isActive || s.isPending || s.isPastDue;

  /// Abre o gerenciador de assinaturas da Apple (cancelar, trocar, ver).
  /// Tenta a folha nativa (mostra também as de teste/TestFlight); se não
  /// abrir, usa o link da App Store.
  Future<bool> openManage([Subscription? subscription]) async {
    if (_iap.isSupported && await _iap.showManageSubscriptions()) return true;
    final url = SubscriptionCapabilities(
      subscription ?? _subscription,
      _resolver.provider,
    ).manageUrl;
    return _launch(Uri.parse(url));
  }

  // ----------------------------------------------------------------- compra

  /// Abre a folha de compra da Apple para [plan]. O resultado vem pelo fluxo
  /// de eventos e aparece em [status].
  Future<void> buy(Plan plan) async {
    if (!canPurchase) return;
    final product = productFor(plan);
    if (product == null) {
      _fail('Esse plano não está disponível na App Store agora.');
      return;
    }
    final userId = await _userId();
    if (userId == null) {
      _fail('Entre na sua conta para assinar.');
      return;
    }

    _status = ApplePurchaseStatus.purchasing;
    _message = null;
    _failureCode = null;
    _activeProductId = product.id;
    notifyListeners();

    try {
      await _iap.buy(product, userId: userId);
    } on IapException catch (error) {
      if (error.code == 'storekit_duplicate_product_object') {
        // Há uma compra anterior ainda não entregue: reenvia em vez de cobrar.
        _fail(
          'Você já tem uma compra desse plano em andamento. '
          'Estamos confirmando com a Apple.',
        );
        unawaited(resync());
      } else {
        _fail('Não foi possível abrir a compra. Tente de novo.');
      }
    } catch (_) {
      _fail('Não foi possível abrir a compra. Tente de novo.');
    }
  }

  /// "Restaurar compras": busca as assinaturas ativas da conta Apple e
  /// confirma cada uma no backend.
  Future<void> restore() async {
    if (!isActive || isBusy) return;
    _status = ApplePurchaseStatus.restoring;
    _message = null;
    _failureCode = null;
    _restoreFailures = 0;
    // Pedido do usuário: tenta de novo até as que foram recusadas antes.
    _rejected.clear();
    _rejectedLoaded = true;
    _blocked = false;
    unawaited(_rejectedStore.clear().catchError((_) {}));
    notifyListeners();

    try {
      final count = await _iap.restore();
      await Future.wait(_inFlight.values.toList());
      if (count == 0) {
        _status = ApplePurchaseStatus.nothingToRestore;
        _message =
            'Não encontramos assinaturas para restaurar nesta conta '
            'Apple.';
      } else if (_restoreFailures > 0) {
        _status = ApplePurchaseStatus.error;
        _message ??= 'Não conseguimos restaurar sua assinatura agora.';
      } else {
        _status = ApplePurchaseStatus.restored;
        _message = 'Compras restauradas.';
      }
    } catch (_) {
      _status = ApplePurchaseStatus.error;
      _message = 'Não foi possível restaurar as compras. Tente de novo.';
    }
    _activeProductId = null;
    notifyListeners();
  }

  // ----------------------------------------------------------------- eventos

  void _onEvent(IapPurchase purchase) {
    _log(
      'evento ${purchase.status.name} produto=${purchase.productId} '
      'transacao=${purchase.transactionId}',
    );
    switch (purchase.status) {
      case IapPurchaseStatus.pending:
        _status = ApplePurchaseStatus.pending;
        _message =
            'Compra aguardando aprovação. Assim que a Apple aprovar, '
            'liberamos seu plano.';
        notifyListeners();
      case IapPurchaseStatus.canceled:
        if (_status == ApplePurchaseStatus.purchasing ||
            _status == ApplePurchaseStatus.pending) {
          _status = ApplePurchaseStatus.canceled;
          _message = null;
          _activeProductId = null;
          notifyListeners();
        }
      case IapPurchaseStatus.error:
        if (_status == ApplePurchaseStatus.purchasing ||
            _status == ApplePurchaseStatus.pending) {
          _fail(
            purchase.errorMessage ??
                'A compra não foi concluída. Tente de novo.',
          );
        }
      case IapPurchaseStatus.purchased || IapPurchaseStatus.restored:
        if (!purchase.isDeliverable) {
          if (purchase.status == IapPurchaseStatus.purchased) {
            _undelivered = true;
            _fail('Não conseguimos ler os dados da compra. Tente restaurar.');
          }
          return;
        }
        unawaited(_deliver(purchase));
    }
  }

  /// Entrega a compra ao backend. Uma transação por vez (por id).
  Future<bool> _deliver(IapPurchase purchase) {
    final id = purchase.transactionId!;
    return _inFlight[id] ??= _guarded(purchase, _generation).whenComplete(() {
      _inFlight.remove(id);
    });
  }

  Future<bool> _guarded(IapPurchase purchase, int generation) async {
    await _loadRejected();
    if (_rejected.contains(purchase.transactionId)) {
      // Já recusada de vez antes: não reenvia (só lembra que há pendência).
      if (_stranded(
        purchase,
        'Não conseguimos ativar sua compra. $_supportHint',
      )) {
        return false;
      }
      if (!_blocked) {
        _blocked = true;
        notifyListeners();
      }
      return false;
    }
    return _process(purchase, generation);
  }

  Future<bool> _process(IapPurchase purchase, int generation) async {
    final userId = await _userId();
    // Sem login não dá para validar: fica guardada na Apple até logar.
    if (userId == null) {
      _stranded(purchase, 'Entre na sua conta para concluir a compra.');
      return false;
    }
    // Compra feita por outra conta neste aparelho: não é desta sessão. Fica
    // guardada na Apple (sem finalizar, sem recusar) até o dono entrar.
    if (_belongsToOtherUser(purchase, userId)) {
      _stranded(
        purchase,
        'Essa compra da Apple está ligada a outra conta do Leme. '
        '$_supportHint',
      );
      return false;
    }

    final restoring = purchase.status == IapPurchaseStatus.restored;
    final visible =
        _status == ApplePurchaseStatus.purchasing ||
        _status == ApplePurchaseStatus.pending ||
        _status == ApplePurchaseStatus.verifying;
    if (visible && !restoring) {
      _status = ApplePurchaseStatus.verifying;
      _message = null;
      notifyListeners();
    }

    final result = await _register(
      productId: purchase.productId,
      transactionId: purchase.transactionId!,
      signedTransaction: purchase.signedTransaction!,
    );

    // A sessão mudou no meio da chamada: o resultado não é mais desta tela.
    final stale = generation != _generation;
    return result.fold(
      (failure) => stale
          ? Future.value(false)
          : _onRejected(purchase, failure, visible || restoring),
      (subscription) => stale
          ? _finish(purchase).then((_) => true)
          : _onAccepted(purchase, subscription, visible),
    );
  }

  /// A compra que a pessoa está fazendo agora não pôde seguir (sem login, de
  /// outra conta, recusada antes). Sem isto o botão ficava girando para sempre.
  /// Não mexe em compras antigas que só chegaram pela reentrega.
  bool _stranded(IapPurchase purchase, String message) {
    final onScreen =
        (_status == ApplePurchaseStatus.purchasing ||
            _status == ApplePurchaseStatus.pending ||
            _status == ApplePurchaseStatus.verifying) &&
        purchase.status != IapPurchaseStatus.restored &&
        purchase.productId == _activeProductId;
    if (!onScreen) return false;
    _log('compra ${purchase.transactionId} parada: $message');
    _fail(message);
    return true;
  }

  /// O JWS da Apple traz o `appAccountToken` (o id do usuário que comprou,
  /// gravado na compra). Só olhamos o conteúdo para saber de quem é; quem
  /// valida a assinatura é o backend. Sem token legível, segue o fluxo normal.
  bool _belongsToOtherUser(IapPurchase purchase, String userId) {
    final token = _appAccountToken(purchase.signedTransaction);
    return token != null && token.toLowerCase() != userId.toLowerCase();
  }

  static String? _appAccountToken(String? jws) {
    final parts = jws?.split('.');
    if (parts == null || parts.length < 2) return null;
    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final data = jsonDecode(payload);
      final token = data is Map ? data['appAccountToken'] : null;
      return token is String && token.isNotEmpty ? token : null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> _onAccepted(
    IapPurchase purchase,
    Subscription fromBackend,
    bool visible,
  ) async {
    await _finish(purchase);
    _undelivered = false;
    _subscription = await _freshSubscription() ?? fromBackend;
    await _refreshApp();

    if (purchase.status == IapPurchaseStatus.restored) {
      // O texto final é decidido em [restore] (conta quantas vieram).
    } else if (visible) {
      _status = ApplePurchaseStatus.success;
      _message = 'Assinatura ativada. Obrigado!';
      _activeProductId = null;
    }
    notifyListeners();
    return true;
  }

  Future<bool> _onRejected(
    IapPurchase purchase,
    ApiFailure failure,
    bool visible,
  ) async {
    _failureCode = failure.code;

    if (failure.code == 'APPLE_SUBSCRIPTION_NOT_ACTIVE') {
      // A Apple confirma que ela já não vale: finaliza e reflete o estado real.
      await _finish(purchase);
      _subscription = await _freshSubscription() ?? _subscription;
      await _refreshApp();
      _signal(purchase, visible, 'Essa assinatura já não está ativa na Apple.');
      return false;
    }

    if (!_isDefinitive(failure)) {
      _undelivered = true;
      _signal(
        purchase,
        visible,
        'Não conseguimos confirmar sua compra agora. Ela está guardada na '
        'Apple e confirmamos de novo quando você abrir o app.',
      );
      return false;
    }

    // Recusa definitiva do backend (conflito, produto desconhecido...). A
    // transação NÃO é finalizada (a Apple guarda a compra) e NÃO é reenviada
    // a cada abertura: o erro seria o mesmo. O usuário fala com o suporte.
    _undelivered = false;
    _blocked = true;
    final id = purchase.transactionId;
    if (id != null) {
      _rejected.add(id);
      try {
        await _rejectedStore.add(id);
      } catch (_) {
        // Sem gravar, no pior caso reenvia uma vez na próxima abertura.
      }
    }
    _signal(purchase, visible, definitiveMessageFor(failure));
    return false;
  }

  /// Recusa que não muda sozinha: 400 (dados/assinatura inválidos), 409
  /// (conflito) e 422. Rede, timeout, 401, 429 e 5xx (502/503) tentam de novo.
  /// (409 `APPLE_SUBSCRIPTION_NOT_ACTIVE` é tratado antes: finaliza.)
  static bool _isDefinitive(ApiFailure failure) {
    final status = failure.statusCode;
    return status == 400 || status == 409 || status == 422;
  }

  static const _supportHint =
      'Seu pagamento não se perdeu: a compra fica guardada na Apple. '
      'Fale com o suporte do Leme para resolvermos.';

  /// Texto (pt-BR) de cada recusa definitiva. Sempre diz que a compra não se
  /// perdeu e manda para o suporte. Público para as telas/testes usarem.
  static String definitiveMessageFor(ApiFailure failure) =>
      switch (failure.code) {
        'ALREADY_SUBSCRIBED_OTHER_SOURCE' =>
          'Você já tem uma assinatura ativa do Leme por outro meio, então não '
              'conseguimos ativar esta. $_supportHint',
        'ALREADY_SUBSCRIBED' =>
          'Você já tem uma assinatura ativa do Leme, então não conseguimos '
              'ativar esta. $_supportHint',
        'APPLE_TRANSACTION_LINKED_TO_OTHER_USER' =>
          'Essa compra da Apple está ligada a outra conta do Leme. '
              '$_supportHint',
        'APPLE_PRODUCT_UNKNOWN' || 'APPLE_PRODUCT_NOT_FOUND' =>
          'Esse plano ainda não está liberado no Leme. $_supportHint',
        'INVALID_APPLE_TRANSACTION' =>
          'Não conseguimos validar essa compra com a Apple. $_supportHint',
        'MANAGED_BY_APPLE' =>
          'Sua assinatura já é gerenciada pela Apple. Use "Gerenciar '
              'assinatura" para alterar ou cancelar.',
        _ => 'Não conseguimos ativar sua compra. $_supportHint',
      };

  void _signal(IapPurchase purchase, bool visible, String message) {
    if (purchase.status == IapPurchaseStatus.restored) {
      _restoreFailures++;
      _message = message;
    } else if (visible) {
      _status = ApplePurchaseStatus.error;
      _message = message;
      _activeProductId = null;
    }
    notifyListeners();
  }

  Future<void> _finish(IapPurchase purchase) async {
    try {
      await _iap.complete(purchase).timeout(_stepLimit);
    } catch (_) {
      // Já entregue ao backend; se a Apple não finalizar, o reenvio é idempotente.
    }
  }

  Future<Subscription?> _freshSubscription() async {
    Either<ApiFailure, Subscription?>? result;
    try {
      result = await _getSubscription().timeout(_stepLimit);
    } catch (_) {
      result = null;
    }
    return result?.fold((_) => null, (subscription) => subscription);
  }

  Future<void> _refreshApp() async {
    try {
      await _onSubscriptionChanged?.call().timeout(_stepLimit);
    } catch (_) {
      // Atualização das telas é best effort; o acesso já está no backend.
    }
  }

  void _fail(String message) {
    _status = ApplePurchaseStatus.error;
    _message = message;
    _activeProductId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _watchdog?.cancel();
    _poller?.cancel();
    _events?.cancel();
    super.dispose();
  }
}
