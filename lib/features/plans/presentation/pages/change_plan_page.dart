import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/plan_change.dart';
import '../../domain/entities/plan_comparison.dart';
import '../controllers/checkout_controller.dart';
import '../controllers/subscription_controller.dart';
import '../subscription_navigation.dart';
import '../widgets/card_widgets.dart';
import '../widgets/subscription_layout.dart';

/// Telas 10 (upgrade imediato) e 11 (downgrade no fim do período). A prévia é
/// carregada por quem abre a tela, via [SubscriptionController.loadPreview].
class ChangePlanPage extends StatefulWidget {
  const ChangePlanPage({super.key});

  @override
  State<ChangePlanPage> createState() => _ChangePlanPageState();
}

class _ChangePlanPageState extends State<ChangePlanPage> {
  final _controller = injector<SubscriptionController>();

  @override
  void initState() {
    super.initState();
    if (_controller.subscription == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _controller.load());
    }
  }

  Future<void> _changeCard() async {
    await Navigator.pushNamed(context, AppRoutes.paymentMethods);
    if (mounted) _controller.load();
  }

  void _upgrade(PlanChangePreview preview) {
    injector<CheckoutController>().startUpgrade(
      preview,
      card: _controller.subscription?.paymentMethod,
    );
    Navigator.pushNamed(context, AppRoutes.checkoutProcessing);
  }

  Future<void> _downgrade(PlanChangePreview preview) async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.scheduleDowngrade(preview.toPlan.id);
    if (!mounted) return;
    if (success) {
      showLemeSnackBarOn(
        messenger,
        'Mudança agendada para ${formatDate(preview.effectiveAt)}',
      );
      openMySubscription(context);
    } else {
      showLemeSnackBarOn(
        messenger,
        _controller.errorMessage ?? 'Não foi possível agendar a mudança',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final preview = _controller.preview;
        if (preview == null) {
          final failed =
              _controller.previewStatus == SubscriptionLoadStatus.error;
          return SubscriptionScaffold(
            header: const SubscriptionHeader(title: 'Mudar de plano'),
            children: [
              if (failed)
                LemeEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Não foi possível calcular',
                  message: _controller.errorMessage,
                )
              else
                const Center(child: CircularProgressIndicator()),
            ],
          );
        }
        return preview.isUpgrade
            ? _UpgradeView(
                preview: preview,
                onChangeCard: _changeCard,
                onConfirm: () => _upgrade(preview),
              )
            : _DowngradeView(
                preview: preview,
                busy: _controller.isBusy,
                onConfirm: () => _downgrade(preview),
              );
      },
    );
  }
}

class _UpgradeView extends StatelessWidget {
  final PlanChangePreview preview;
  final VoidCallback onChangeCard;
  final VoidCallback onConfirm;

  const _UpgradeView({
    required this.preview,
    required this.onChangeCard,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final card = injector<SubscriptionController>().subscription?.paymentMethod;
    final to = preview.toPlan;
    final nextDue = preview.nextDueDate;
    final charge = preview.proration;

    return SubscriptionScaffold(
      header: SubscriptionHeader(title: 'Mudar para ${to.name}'),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LemePrimaryButton(
            label: charge > 0
                ? 'Pagar ${formatMoney(charge)} e mudar'
                : 'Mudar para ${to.name}',
            onPressed: onConfirm,
          ),
          const SizedBox(height: 8),
          SubscriptionLink(
            label: 'Quero um plano menor',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _PlanBox(label: 'Atual', plan: preview.fromPlan),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PlanBox(label: 'Novo', plan: to, highlight: true),
            ),
          ],
        ),
        SummaryCard(
          label: 'Como fica a cobrança',
          rows: [
            SummaryRow(
              label: charge > 0
                  ? 'Hoje, proporcional a ${preview.remainingDays} dias'
                  : 'Hoje',
              value: charge > 0 ? formatMoney(charge) : 'Sem cobrança',
            ),
            SummaryRow(
              label: nextDue == null
                  ? 'Próximas mensalidades'
                  : 'A partir de ${formatDate(nextDue)}',
              value: monthlyPrice(preview.newPrice),
            ),
          ],
          note:
              'O ${to.name} é liberado assim que o valor proporcional for '
              'aprovado. A data de vencimento não muda.',
        ),
        if (card != null)
          LemeCard(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(cardLabel(card), style: AppTextStyles.rowTitle),
                ),
                SubscriptionLink(label: 'Alterar', onPressed: onChangeCard),
              ],
            ),
          ),
      ],
    );
  }
}

class _PlanBox extends StatelessWidget {
  final String label;
  final Plan plan;
  final bool highlight;

  const _PlanBox({
    required this.label,
    required this.plan,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      padding: const EdgeInsets.all(16),
      border: highlight
          ? const BorderSide(color: AppColors.lataoClaro, width: 1.5)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: highlight ? AppColors.lataoClaro : AppColors.cinza,
              fontSize: 12,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(plan.name, style: AppTextStyles.sectionTitle),
          const SizedBox(height: 4),
          Text(
            monthlyPrice(plan.price),
            style: TextStyle(
              color: highlight ? AppColors.textoSuave : AppColors.cinza,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _DowngradeView extends StatelessWidget {
  final PlanChangePreview preview;
  final bool busy;
  final VoidCallback onConfirm;

  const _DowngradeView({
    required this.preview,
    required this.busy,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final from = preview.fromPlan;
    final to = preview.toPlan;
    final starts = preview.effectiveAt;
    final losses = planLosses(from, to);

    return SubscriptionScaffold(
      header: SubscriptionHeader(title: 'De ${from.name} para ${to.name}'),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LemePrimaryButton(
            label: 'Agendar mudança',
            loading: busy,
            onPressed: onConfirm,
          ),
          const SizedBox(height: 10),
          LemeSecondaryButton(
            label: 'Manter ${from.name}',
            onPressed: busy ? null : () => Navigator.pop(context),
          ),
        ],
      ),
      children: [
        SummaryCard(
          label: 'Como fica',
          rows: [
            SummaryRow(
              label: '${from.name} até',
              value: formatDate(starts.subtract(const Duration(days: 1))),
            ),
            SummaryRow(
              label: '${to.name} a partir de',
              value: formatDate(starts),
            ),
            SummaryRow(
              label: 'Nova mensalidade',
              value: monthlyPrice(preview.newPrice),
            ),
          ],
          note:
              'Você já pagou este mês, então continua no ${from.name} até o '
              'fim do período. Não há cobrança hoje.',
        ),
        if (losses.isNotEmpty)
          HighlightList(title: 'Você vai perder', items: losses),
      ],
    );
  }
}
