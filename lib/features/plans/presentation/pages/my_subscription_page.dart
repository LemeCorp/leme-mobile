import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/subscription.dart';
import '../controllers/subscription_controller.dart';
import '../subscription_navigation.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _controller.load());
  }

  Future<void> _open(String route) async {
    await Navigator.pushNamed(context, route);
    if (mounted) _controller.load();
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
      listenable: _controller,
      builder: (context, _) {
        final status = _controller.status;
        final subscription = _controller.subscription;
        const header = SubscriptionHeader(title: 'Minha assinatura');

        if (status == SubscriptionLoadStatus.initial ||
            (status == SubscriptionLoadStatus.loading &&
                subscription == null)) {
          return const SubscriptionScaffold(
            header: header,
            children: [Center(child: CircularProgressIndicator())],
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
        if (subscription == null) return _FreeView(onOpen: _open);

        return SubscriptionScaffold(
          header: header,
          footer: _Footer(
            subscription: subscription,
            busy: _controller.isBusy,
            onRetry: _retryPayment,
            onReactivate: () => _reactivate('Assinatura reativada'),
            onCancel: () => _open(AppRoutes.cancelSubscription),
          ),
          children: [
            if (subscription.isPastDue || subscription.firstPaymentRefused)
              _PaymentAlert(
                subscription: subscription,
                onUpdateCard: () => _open(AppRoutes.paymentMethods),
              ),
            _SummaryCard(subscription: subscription),
            if (subscription.hasScheduledDowngrade)
              _ScheduledChangeCard(
                subscription: subscription,
                busy: _controller.isBusy,
                onKeep: () =>
                    _reactivate('Você continua no ${subscription.plan.name}'),
              ),
            // Na cobrança pendente (tela 15) a única saída é regularizar
            if (!subscription.isPastDue && !subscription.firstPaymentRefused)
              LemeGroup(
                children: [
                  if (subscription.isActive)
                    LemeListTile(
                      title: 'Mudar de plano',
                      onTap: () => _open(AppRoutes.plans),
                    ),
                  LemeListTile(
                    title: 'Formas de pagamento',
                    onTap: () => _open(AppRoutes.paymentMethods),
                  ),
                  LemeListTile(
                    title: 'Histórico de cobranças',
                    onTap: () => _open(AppRoutes.paymentHistory),
                  ),
                ],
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

  const _FreeView({required this.onOpen});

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

const _planTitle = TextStyle(
  color: AppColors.marfim,
  fontSize: 24,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.5,
);

/// Aviso da tela 15 (cobrança recusada) com "Atualizar cartão".
class _PaymentAlert extends StatelessWidget {
  final Subscription subscription;
  final VoidCallback onUpdateCard;

  const _PaymentAlert({required this.subscription, required this.onUpdateCard});

  @override
  Widget build(BuildContext context) {
    final grace = subscription.graceUntil;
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

  const _SummaryCard({required this.subscription});

  List<(String, String)> get _stats {
    final card = subscription.paymentMethod;
    final cardText = card == null ? '—' : cardLabel(card);
    final open = subscription.openPayment;
    final plan = subscription.plan.name;

    if (subscription.isPastDue || subscription.firstPaymentRefused) {
      final grace = subscription.graceUntil;
      return [
        ('Valor em aberto', formatMoney(open?.amount ?? subscription.price)),
        ('Venceu em', open == null ? '—' : formatDate(open.dueDate)),
        ('Cartão', cardText),
        if (grace != null) ('Acesso ao $plan até', formatDate(grace)),
      ];
    }

    final lastDay = subscription.lastPaidDay;
    final nextDue = subscription.nextDueDate;
    return [
      ('Valor', monthlyPrice(subscription.price)),
      if (subscription.isCanceled)
        ('Acesso até', lastDay == null ? '—' : formatDate(lastDay))
      else
        ('Próxima cobrança', nextDue == null ? '—' : formatDate(nextDue)),
      ('Cartão', cardText),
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
              'Estamos confirmando o pagamento com o seu banco.',
              style: AppTextStyles.body.copyWith(fontSize: 14),
            ),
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

/// Downgrade agendado, com a opção de manter o plano atual.
class _ScheduledChangeCard extends StatelessWidget {
  final Subscription subscription;
  final bool busy;
  final VoidCallback onKeep;

  const _ScheduledChangeCard({
    required this.subscription,
    required this.busy,
    required this.onKeep,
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
  final bool busy;
  final VoidCallback onRetry;
  final VoidCallback onReactivate;
  final VoidCallback onCancel;

  const _Footer({
    required this.subscription,
    required this.busy,
    required this.onRetry,
    required this.onReactivate,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    if (subscription.isPastDue || subscription.firstPaymentRefused) {
      return _BusyOutlineButton(
        label: 'Tentar cobrar de novo',
        busy: busy,
        onPressed: onRetry,
      );
    }
    if (subscription.isCanceled) {
      return LemePrimaryButton(
        label: 'Reativar assinatura',
        loading: busy,
        onPressed: onReactivate,
      );
    }
    if (subscription.isPending) return const SizedBox.shrink();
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
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : Text(label),
      ),
    );
  }
}
