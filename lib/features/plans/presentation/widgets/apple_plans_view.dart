// O aviso de `material.dart` obsoleto vale para o app inteiro (ainda não há
// `material_ui` no projeto); aqui ele só repetiria o ruído do analyze.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/subscription.dart';
import '../controllers/apple_purchase_controller.dart';
import '../controllers/plans_controller.dart';
import 'apple_plan_parts.dart';
import 'subscription_layout.dart';

/// Abre um link fora do app (Termos e Privacidade). Trocável nos testes.
typedef LinkOpener = Future<bool> Function(Uri uri);

Future<bool> _launchExternal(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// Tela de planos no iPhone (Apple): preço da App Store, compra pela Apple,
/// restaurar compras e os textos que a Apple exige.
///
/// Só desenha e repassa toques para o [ApplePurchaseController]; as regras de
/// compra, preço e acesso ficam nele e no backend. Quem escolhe esta tela é
/// `PaymentProviderResolver.usesApple`, nunca a plataforma direto.
class ApplePlansView extends StatefulWidget {
  final PlansController plans;
  final ApplePurchaseController apple;

  /// Busca de novo os planos (e os preços da App Store).
  final Future<void> Function() onReload;
  final LinkOpener? openLink;

  const ApplePlansView({
    super.key,
    required this.plans,
    required this.apple,
    required this.onReload,
    this.openLink,
  });

  @override
  State<ApplePlansView> createState() => _ApplePlansViewState();
}

class _ApplePlansViewState extends State<ApplePlansView> {
  /// Último erro da compra, guardado aqui porque o controller esquece o texto
  /// assim que a tela o reconhece. Fica até a pessoa fechar ou tentar de novo.
  String? _error;

  PlansController get _plans => widget.plans;
  ApplePurchaseController get _apple => widget.apple;

  @override
  void initState() {
    super.initState();
    _apple.addListener(_onAppleChanged);
  }

  @override
  void dispose() {
    _apple.removeListener(_onAppleChanged);
    super.dispose();
  }

  /// Sucesso e "restaurado" viram um aviso rápido; erro fica na tela até a
  /// pessoa ler; cancelar a folha da Apple não é erro e some sem aviso.
  void _onAppleChanged() {
    if (!mounted) return;
    final message = _apple.message;
    switch (_apple.status) {
      case ApplePurchaseStatus.success ||
          ApplePurchaseStatus.restored ||
          ApplePurchaseStatus.nothingToRestore:
        showLemeSnackBar(context, message ?? '');
        _apple.acknowledge();
      case ApplePurchaseStatus.error:
        setState(() => _error = message ?? 'Algo deu errado. Tente de novo.');
        _apple.acknowledge();
      case ApplePurchaseStatus.canceled:
        _apple.acknowledge();
      case ApplePurchaseStatus.purchasing ||
          ApplePurchaseStatus.verifying ||
          ApplePurchaseStatus.restoring:
        if (_error != null) setState(() => _error = null);
      default:
        break;
    }
  }

  Future<void> _openLink(Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await (widget.openLink ?? _launchExternal)(uri);
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      showLemeSnackBarOn(
        messenger,
        'Não foi possível abrir o link.',
        error: true,
      );
    }
  }

  Future<void> _manage() async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await _apple.openManage(_plans.subscription);
    if (!opened) {
      showLemeSnackBarOn(
        messenger,
        'Não foi possível abrir as assinaturas da Apple.',
        error: true,
      );
    }
  }

  Future<void> _openSubscription() async {
    await Navigator.pushNamed(context, AppRoutes.mySubscription);
    if (mounted) widget.onReload();
  }

  /// Assinatura que ainda não está em dia. Do cartão (feita fora do iPhone)
  /// vale tudo que ainda dá acesso; da Apple, só o que está pendente ou
  /// atrasado. O iPhone só mostra o estado, sem orientar a pagar.
  Subscription? get _blocking {
    final subscription = _plans.subscription;
    if (subscription == null || subscription.isActive) return null;
    final live = subscription.isAsaas
        ? subscription.hasAccess ||
              subscription.isPending ||
              subscription.isPastDue
        : subscription.isPending || subscription.isPastDue;
    return live ? subscription : null;
  }

  /// Texto do estado da assinatura (neutro: sem ensinar a pagar por fora).
  String? _subscriptionNotice(Subscription? subscription) {
    if (subscription == null) return null;
    final lastDay = subscription.lastPaidDay;
    if (_blocking != null) {
      return switch (subscription.status) {
        SubscriptionStatus.pending =>
          'Sua assinatura ainda está sendo confirmada. Acompanhe em Minha '
              'assinatura.',
        SubscriptionStatus.pastDue =>
          subscription.isApple
              ? 'A Apple não conseguiu renovar sua assinatura. Veja os '
                    'detalhes em Minha assinatura.'
              : 'Há uma pendência nesta assinatura. Veja os detalhes em Minha '
                    'assinatura.',
        _ =>
          lastDay == null
              ? 'Sua assinatura foi cancelada.'
              : 'Sua assinatura foi cancelada e termina em '
                    '${formatDate(lastDay)}.',
      };
    }
    if (subscription.isApple &&
        subscription.isCanceled &&
        subscription.hasAccess) {
      return lastDay == null
          ? 'Sua assinatura não será renovada.'
          : 'Sua assinatura não será renovada. Seu acesso continua até '
                '${formatDate(lastDay)}.';
    }
    return null;
  }

  List<Widget> _notices() {
    final catalog = _apple.catalogStatus;
    final subscriptionText = _subscriptionNotice(_plans.subscription);
    final blockedGeneric =
        _apple.hasBlockedPurchase && !_apple.isBusy && _error == null;
    return [
      if (_apple.status == ApplePurchaseStatus.purchasing)
        const AppleNotice(message: 'Abrindo a compra na Apple…', loading: true),
      if (_apple.status == ApplePurchaseStatus.verifying)
        const AppleNotice(
          message: 'Confirmando sua compra com a Apple…',
          loading: true,
        ),
      if (_apple.status == ApplePurchaseStatus.restoring)
        const AppleNotice(message: 'Restaurando suas compras…', loading: true),
      if (_error != null)
        AppleNotice(
          tone: LemeTone.error,
          icon: Icons.error_outline_rounded,
          title: 'Não foi possível concluir',
          message: _error!,
          actionLabel: 'Entendi',
          onAction: () => setState(() => _error = null),
        ),
      if (blockedGeneric)
        const AppleNotice(
          tone: LemeTone.warning,
          icon: Icons.support_agent_rounded,
          title: 'Uma compra sua precisa de ajuda',
          message:
              'Seu pagamento não se perdeu: a compra fica guardada na Apple. '
              'Fale com o suporte do Leme para resolvermos.',
        ),
      if (_apple.status == ApplePurchaseStatus.pending)
        AppleNotice(
          tone: LemeTone.warning,
          icon: Icons.hourglass_top_rounded,
          title: 'Aguardando aprovação',
          message:
              _apple.message ??
              'Compra aguardando aprovação. Assim que a Apple aprovar, '
                  'liberamos seu plano.',
        ),
      if (_apple.hasUndeliveredPurchase)
        const AppleNotice(
          message:
              'Estamos confirmando uma compra sua com a Apple. Assim que '
              'terminar, seu plano é liberado.',
        ),
      if (catalog == AppleCatalogStatus.unavailable)
        AppleNotice(
          icon: Icons.storefront_outlined,
          message:
              'A App Store não está disponível agora. Tente de novo mais '
              'tarde.',
          actionLabel: 'Tentar de novo',
          onAction: () => _apple.loadProducts(_plans.plans),
        ),
      if (catalog == AppleCatalogStatus.error)
        AppleNotice(
          icon: Icons.cloud_off_rounded,
          message: 'Não conseguimos carregar os preços da App Store.',
          actionLabel: 'Tentar de novo',
          onAction: () => _apple.loadProducts(_plans.plans),
        ),
      if (subscriptionText != null) AppleNotice(message: subscriptionText),
    ];
  }

  Widget _card(Plan plan, Subscription? blocking) {
    final subscription = _plans.subscription;
    var action = _apple.actionFor(
      plan,
      subscription: subscription,
      currentPlan: _plans.currentPlan,
    );
    // Com uma assinatura ainda em andamento o iPhone não vende outra por
    // cima: leva para Minha assinatura.
    if (blocking != null && action != ApplePlanAction.current) {
      action = ApplePlanAction.blocked;
    }

    final productId = plan.appleProductId;
    final mine = productId != null && _apple.activeProductId == productId;
    final catalog = _apple.catalogStatus;
    final price = _apple.priceOf(plan);
    final changing =
        (subscription?.isApple ?? false) && (subscription?.hasAccess ?? false);

    return ApplePlanCard(
      plan: plan,
      isCurrent: _plans.isCurrent(plan),
      price: price,
      priceLoading:
          catalog == AppleCatalogStatus.idle ||
          catalog == AppleCatalogStatus.loading,
      action: action,
      catalogDown:
          catalog == AppleCatalogStatus.unavailable ||
          catalog == AppleCatalogStatus.error,
      buyLabel: changing ? 'Mudar para ${plan.name}' : 'Assinar ${plan.name}',
      canBuy: _apple.canPurchase && price != null,
      buying: _apple.isBusy && mine,
      awaitingApproval: _apple.status == ApplePurchaseStatus.pending && mine,
      locked: _apple.isBusy,
      onBuy: () => _apple.buy(plan),
      onManage: _manage,
      onOpenSubscription: _openSubscription,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_plans, _apple]),
      builder: (context, _) {
        final noPlans = _plans.plans.isEmpty;
        final loadingPlans =
            noPlans &&
            (_plans.status == PlansStatus.initial ||
                _plans.status == PlansStatus.loading);
        final blocking = _blocking;

        return SubscriptionScaffold(
          gap: 16,
          header: const Align(
            alignment: Alignment.centerLeft,
            child: SubscriptionBackButton(),
          ),
          // Termos, Privacidade e "Restaurar compras" ficam fixos e à vista em
          // qualquer estado (carregando, erro, comprando, sem planos).
          footer: AppleLegalFooter(
            restoreEnabled: !_apple.isBusy,
            onRestore: _apple.restore,
            onOpenLink: _openLink,
          ),
          children: [
            const _Title(),
            if (!loadingPlans) ..._notices(),
            if (loadingPlans) ...const [
              ApplePlanSkeleton(),
              ApplePlanSkeleton(),
            ],
            if (noPlans && !loadingPlans)
              LemeErrorState(
                message: _plans.errorMessage ?? 'Erro ao carregar planos',
                onRetry: widget.onReload,
              ),
            for (final plan in _plans.plans) _card(plan, blocking),
            const AppleRenewalText(),
          ],
        );
      },
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: const Text(
            'Escolha seu plano',
            style: TextStyle(
              color: AppColors.marfim,
              fontSize: 28,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Cobrança mensal na sua conta Apple. Cancele quando quiser.',
          style: AppTextStyles.body,
        ),
      ],
    );
  }
}
