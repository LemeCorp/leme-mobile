import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/services/payment_provider_resolver.dart';
import '../../domain/services/subscription_capabilities.dart';
import '../controllers/apple_purchase_controller.dart';
import '../controllers/subscription_controller.dart';
import '../subscription_navigation.dart';
import '../widgets/apple_plan_parts.dart';
import '../widgets/card_widgets.dart';
import '../widgets/subscription_layout.dart';
import '../widgets/subscription_pills.dart';

/// Telas 09 e 15: minha assinatura, inclusive com pagamento pendente.
class MySubscriptionPage extends StatefulWidget {
  const MySubscriptionPage({super.key});

  @override
  State<MySubscriptionPage> createState() => _MySubscriptionPageState();
}

class _MySubscriptionPageState extends State<MySubscriptionPage> {
  final _controller = injector<SubscriptionController>();
  final _apple = injector<ApplePurchaseController>();
  final _resolver = injector<PaymentProviderResolver>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    await _controller.load();
    // iOS: o valor mostrado é o da App Store, não o do backend.
    final plan = _controller.subscription?.plan;
    if (_resolver.usesApple && plan != null) {
      await _apple.loadProducts([plan]);
    }
  }

  Future<void> _open(String route) async {
    await Navigator.pushNamed(context, route);
    if (mounted) _refresh();
  }

  Future<void> _retryPayment() async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.retryPayment();
    showLemeSnackBarOn(
      messenger,
      success
          ? 'Pagamento aprovado. Sua assinatura está em dia.'
          : _controller.errorMessage ?? 'O pagamento não foi aprovado',
      error: !success,
    );
  }

  Future<void> _reactivate(String successMessage) async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.reactivate();
    showLemeSnackBarOn(
      messenger,
      success
          ? successMessage
          : _controller.errorMessage ?? 'Não foi possível reativar',
      error: !success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, _apple]),
      builder: (context, _) {
        final status = _controller.status;
        final subscription = _controller.subscription;
        const header = SubscriptionHeader(title: 'Minha assinatura');

        if (status == SubscriptionLoadStatus.initial ||
            (status == SubscriptionLoadStatus.loading &&
                subscription == null)) {
          return const SubscriptionScaffold(
            header: header,
            children: [Center(child: LemeLoader())],
          );
        }
        if (status == SubscriptionLoadStatus.error && subscription == null) {
          return SubscriptionScaffold(
            header: header,
            children: [
              LemeErrorState(
                message: _controller.errorMessage ?? 'Erro ao carregar',
                onRetry: _controller.load,
              ),
            ],
          );
        }
        final caps = SubscriptionCapabilities(subscription, _resolver.provider);
        if (subscription == null) {
          return _FreeView(onOpen: _open, canManageCards: !_resolver.usesApple);
        }

        return SubscriptionScaffold(
          header: header,
          footer: _Footer(
            subscription: subscription,
            caps: caps,
            busy: _controller.isBusy,
            onRetry: _retryPayment,
            onReactivate: () => _reactivate('Assinatura reativada'),
            onCancel: () => _open(AppRoutes.cancelSubscription),
            onManage: () => _apple.openManage(subscription),
          ),
          children: [
            if (subscription.isPastDue || subscription.firstPaymentRefused)
              _PaymentAlert(
                subscription: subscription,
                caps: caps,
                onUpdateCard: () => _open(AppRoutes.paymentMethods),
              ),
            _SummaryCard(
              subscription: subscription,
              caps: caps,
              applePrice: _apple.priceOf(subscription.plan),
              priceLoading:
                  _apple.catalogStatus == AppleCatalogStatus.idle ||
                  _apple.catalogStatus == AppleCatalogStatus.loading,
              usesApple: _resolver.usesApple,
            ),
            if (_resolver.usesApple && subscription.isApple)
              _AppleRenewalNote(subscription: subscription),
            if (subscription.hasScheduledDowngrade)
              _ScheduledChangeCard(
                subscription: subscription,
                busy: _controller.isBusy,
                canKeep: caps.canKeepPlan,
                onKeep: () =>
                    _reactivate('Você continua no ${subscription.plan.name}'),
              ),
            // Na cobrança pendente (tela 15) a única saída é regularizar
            if (!subscription.isPastDue && !subscription.firstPaymentRefused)
              _ActionsGroup(
                subscription: subscription,
                caps: caps,
                onOpen: _open,
              ),
          ],
        );
      },
    );
  }
}

/// Usuário no plano gratuito: convida a ver os planos.
class _FreeView extends StatelessWidget {
  final Future<void> Function(String route) onOpen;

  /// No iOS não há cartão para gerenciar (a cobrança é da Apple).
  final bool canManageCards;

  const _FreeView({required this.onOpen, this.canManageCards = true});

  @override
  Widget build(BuildContext context) {
    return SubscriptionScaffold(
      header: const SubscriptionHeader(title: 'Minha assinatura'),
      footer: LemePrimaryButton(
        label: 'Ver planos',
        onPressed: () => onOpen(AppRoutes.plans),
      ),
      children: [
        LemeCard(
          radius: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(child: Text('Plano Free', style: _planTitle)),
                  LemePill(label: 'Gratuito', tone: LemeTone.neutral),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Você usa o Leme sem custo. Assine um plano para liberar mais '
                'recursos.',
                style: AppTextStyles.body.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
        LemeGroup(
          children: [
            if (canManageCards)
              LemeListTile(
                title: 'Formas de pagamento',
                onTap: () => onOpen(AppRoutes.paymentMethods),
              ),
            LemeListTile(
              title: 'Histórico de cobranças',
              onTap: () => onOpen(AppRoutes.paymentHistory),
            ),
          ],
        ),
      ],
    );
  }
}

/// Atalhos da assinatura. Quais aparecem depende de quem cobra e do aparelho.
class _ActionsGroup extends StatelessWidget {
  final Subscription subscription;
  final SubscriptionCapabilities caps;
  final Future<void> Function(String route) onOpen;

  const _ActionsGroup({
    required this.subscription,
    required this.caps,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final tiles = [
      if (subscription.isActive && caps.canChangePlan)
        LemeListTile(
          title: 'Mudar de plano',
          onTap: () => onOpen(AppRoutes.plans),
        ),
      if (caps.canManageCards)
        LemeListTile(
          title: 'Formas de pagamento',
          onTap: () => onOpen(AppRoutes.paymentMethods),
        ),
      if (caps.canViewPaymentHistory)
        LemeListTile(
          title: 'Histórico de cobranças',
          onTap: () => onOpen(AppRoutes.paymentHistory),
        ),
    ];
    if (tiles.isEmpty) return const SizedBox.shrink();
    return LemeGroup(children: tiles);
  }
}

const _planTitle = TextStyle(
  color: AppColors.marfim,
  fontSize: 24,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.5,
);

/// Aviso da tela 15 (cobrança recusada) com "Atualizar cartão".
class _PaymentAlert extends StatelessWidget {
  final Subscription subscription;
  final SubscriptionCapabilities caps;
  final VoidCallback onUpdateCard;

  const _PaymentAlert({
    required this.subscription,
    required this.caps,
    required this.onUpdateCard,
  });

  @override
  Widget build(BuildContext context) {
    final grace = subscription.graceUntil;
    if (caps.isAppleManaged) {
      // A ação é o "Gerenciar assinatura" do rodapé (mesmo botão, uma vez só).
      return SubscriptionAlert(
        title: 'A Apple não conseguiu renovar',
        message: grace == null
            ? 'Confira a forma de pagamento do seu Apple ID.'
            : 'Confira a forma de pagamento do seu Apple ID até '
                  '${formatDate(grace)} para manter seu plano.',
      );
    }
    if (!caps.canManageCards) {
      // iOS com assinatura feita fora do iPhone: só o estado, sem orientar a
      // pagar nem citar como. O acesso segue até o fim da tolerância.
      return SubscriptionAlert(
        title: 'Assinatura com pendência',
        message: grace == null
            ? 'Há uma pendência nesta assinatura.'
            : 'Há uma pendência nesta assinatura. Seu acesso ao '
                  '${subscription.plan.name} continua até ${formatDate(grace)}.',
      );
    }
    final message = subscription.isPastDue && grace != null
        ? 'Atualize a forma de pagamento até ${formatDate(grace)} para não '
              'voltar ao Free.'
        : subscription.openPayment?.failureReason ??
              'O banco recusou a cobrança. Atualize o cartão e tente de novo.';
    return SubscriptionAlert(
      title: subscription.isPastDue
          ? 'Não conseguimos cobrar seu cartão'
          : 'O pagamento não foi aprovado',
      message: message,
      actionLabel: 'Atualizar cartão',
      onAction: onUpdateCard,
    );
  }
}

/// Card com plano, status e os quatro dados da assinatura.
class _SummaryCard extends StatelessWidget {
  final Subscription subscription;
  final SubscriptionCapabilities caps;

  /// iOS: preço da App Store do plano (nulo = ainda sem preço da loja).
  final String? applePrice;
  final bool priceLoading;
  final bool usesApple;

  const _SummaryCard({
    required this.subscription,
    required this.caps,
    this.applePrice,
    this.priceLoading = false,
    this.usesApple = false,
  });

  /// iOS com assinatura da Apple: o valor é o da App Store, em destaque
  /// (fora da lista de dados).
  bool get _showsApplePrice => usesApple && subscription.isApple;

  /// Linha de cobrança: cartão (Asaas, só onde o cartão é gerenciável),
  /// "Apple" (assinatura da Apple) ou nada (iOS com assinatura do cartão).
  (String, String)? get _billing {
    if (caps.isAppleManaged) return ('Cobrança', 'Conta Apple');
    if (!caps.canManageCards) return null;
    final card = subscription.paymentMethod;
    return ('Cartão', card == null ? '—' : cardLabel(card));
  }

  List<(String, String)> get _stats {
    final billing = _billing;
    // iOS: nunca o valor do backend. Da Apple vai em destaque no cartão; de
    // assinatura feita fora do iPhone não se mostra valor nenhum.
    final value = usesApple ? null : monthlyPrice(subscription.price);
    final open = subscription.openPayment;
    final plan = subscription.plan.name;

    if (subscription.isPastDue || subscription.firstPaymentRefused) {
      final grace = subscription.graceUntil;
      return [
        if (!usesApple)
          ('Valor em aberto', formatMoney(open?.amount ?? subscription.price)),
        if (!usesApple)
          ('Venceu em', open == null ? '—' : formatDate(open.dueDate)),
        ?billing,
        if (grace != null) ('Acesso ao $plan até', formatDate(grace)),
      ];
    }

    final lastDay = subscription.lastPaidDay;
    final nextDue = subscription.nextDueDate;
    return [
      ?(value == null ? null : ('Valor', value)),
      if (subscription.isCanceled)
        ('Acesso até', lastDay == null ? '—' : formatDate(lastDay))
      else
        (
          usesApple
              ? (subscription.isApple ? 'Renova em' : 'Próxima renovação')
              : 'Próxima cobrança',
          nextDue == null ? '—' : formatDate(nextDue),
        ),
      ?billing,
      ('Assinante desde', formatMonthYear(subscription.subscriberSince)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    return LemeCard(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Plano ${subscription.plan.name}',
                  style: _planTitle,
                ),
              ),
              SubscriptionStatusPill(status: subscription.status),
            ],
          ),
          if (subscription.isPending && !subscription.firstPaymentRefused) ...[
            const SizedBox(height: 8),
            Text(
              !usesApple
                  ? 'Estamos confirmando o pagamento com o seu banco.'
                  : subscription.isApple
                  ? 'Estamos confirmando sua compra com a Apple.'
                  : 'Estamos confirmando sua assinatura.',
              style: AppTextStyles.body.copyWith(fontSize: 14),
            ),
          ],
          if (_showsApplePrice) ...[
            const SizedBox(height: 14),
            _ApplePriceStrip(price: applePrice, loading: priceLoading),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.linha),
          const SizedBox(height: 16),
          for (var i = 0; i < stats.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: LemeStat(label: stats[i].$1, value: stats[i].$2),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < stats.length
                      ? LemeStat(label: stats[i + 1].$1, value: stats[i + 1].$2)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// iOS: valor da assinatura na App Store, em destaque dentro do cartão.
class _ApplePriceStrip extends StatelessWidget {
  final String? price;
  final bool loading;

  const _ApplePriceStrip({required this.price, required this.loading});

  @override
  Widget build(BuildContext context) {
    if (price == null && !loading) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.lataoClaro.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lataoClaro.withValues(alpha: 0.25)),
      ),
      child: price == null
          ? Semantics(
              label: 'Carregando valor',
              excludeSemantics: true,
              child: const AppleSkeletonBar(width: 132, height: 28),
            )
          : Semantics(
              label: 'Valor: $price por mês',
              excludeSemantics: true,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: Text.rich(
                  TextSpan(
                    text: price,
                    children: const [
                      TextSpan(
                        text: ' /mês',
                        style: TextStyle(
                          color: AppColors.cinza,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(
                    color: AppColors.marfim,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
            ),
    );
  }
}

/// iOS: como a renovação da assinatura da Apple funciona (ou que ela está
/// desligada). Sem falar de nenhuma outra forma de pagar.
class _AppleRenewalNote extends StatelessWidget {
  final Subscription subscription;

  const _AppleRenewalNote({required this.subscription});

  String? get _text {
    if (subscription.isPastDue || subscription.isPending) return null;
    if (subscription.isCanceled) {
      final lastDay = subscription.lastPaidDay;
      return lastDay == null
          ? 'A renovação automática está desligada. Para reativar, use '
                'Gerenciar assinatura.'
          : 'A renovação automática está desligada. Seu acesso continua até '
                '${formatDate(lastDay)}. Para reativar, use Gerenciar '
                'assinatura.';
    }
    return 'Renovação automática todo mês, cobrada na sua conta Apple '
        '(Apple ID). Para não renovar, cancele pelo menos 24 horas antes do '
        'fim do período. Para alterar ou cancelar, use Gerenciar assinatura '
        'ou Ajustes do iPhone > seu nome > Assinaturas.';
  }

  @override
  Widget build(BuildContext context) {
    final text = _text;
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.cinza,
          fontSize: 13,
          height: 1.5,
        ),
      ),
    );
  }
}

/// Downgrade agendado, com a opção de manter o plano atual.
class _ScheduledChangeCard extends StatelessWidget {
  final Subscription subscription;
  final bool busy;
  final bool canKeep;
  final VoidCallback onKeep;

  const _ScheduledChangeCard({
    required this.subscription,
    required this.busy,
    required this.onKeep,
    this.canKeep = true,
  });

  @override
  Widget build(BuildContext context) {
    final change = subscription.scheduledChange!;
    final target = change.toPlan?.name ?? 'outro plano';
    return LemeCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Muda para o $target em ${formatDate(change.effectiveAt)}',
                  style: AppTextStyles.rowTitle,
                ),
                const SizedBox(height: 2),
                Text(
                  'Até lá, você segue no ${subscription.plan.name}.',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          if (canKeep)
            SubscriptionLink(
              label: 'Manter ${subscription.plan.name}',
              onPressed: busy ? null : onKeep,
            ),
        ],
      ),
    );
  }
}

/// Ação principal do rodapé conforme o estado da assinatura.
class _Footer extends StatelessWidget {
  final Subscription subscription;
  final SubscriptionCapabilities caps;
  final bool busy;
  final VoidCallback onRetry;
  final VoidCallback onReactivate;
  final VoidCallback onCancel;
  final VoidCallback onManage;

  const _Footer({
    required this.subscription,
    required this.caps,
    required this.busy,
    required this.onRetry,
    required this.onReactivate,
    required this.onCancel,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    // Assinatura da Apple: tudo se resolve no gerenciador da Apple.
    if (caps.canManageOnApple) {
      return Semantics(
        hint: 'Abre as assinaturas da Apple',
        child: LemePrimaryButton(
          label: 'Gerenciar assinatura',
          icon: Icons.open_in_new_rounded,
          onPressed: onManage,
        ),
      );
    }
    if (subscription.isPastDue || subscription.firstPaymentRefused) {
      if (!caps.canRetryPayment) return const SizedBox.shrink();
      return _BusyOutlineButton(
        label: 'Tentar cobrar de novo',
        busy: busy,
        onPressed: onRetry,
      );
    }
    if (subscription.isCanceled) {
      if (!caps.canReactivate) return const SizedBox.shrink();
      return LemePrimaryButton(
        label: 'Reativar assinatura',
        loading: busy,
        onPressed: onReactivate,
      );
    }
    if (subscription.isPending || !caps.canCancel) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: 48,
      child: TextButton(
        onPressed: onCancel,
        style: TextButton.styleFrom(foregroundColor: AppColors.error),
        child: const Text('Cancelar assinatura'),
      ),
    );
  }
}

class _BusyOutlineButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback onPressed;

  const _BusyOutlineButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: busy ? null : onPressed,
        child: busy
            ? const LemeLoader(size: 24, color: AppColors.lataoClaro)
            : Text(label),
      ),
    );
  }
}
