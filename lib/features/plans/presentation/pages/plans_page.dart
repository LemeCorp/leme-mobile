import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/services/payment_provider_resolver.dart';
import '../controllers/apple_purchase_controller.dart';
import '../controllers/checkout_controller.dart';
import '../controllers/plans_controller.dart';
import '../controllers/subscription_controller.dart';
import '../widgets/apple_plans_view.dart';
import '../widgets/subscription_layout.dart';

/// Tela 02: escolha do plano.
///
/// No iPhone (compra pela Apple) a tela é a [ApplePlansView]; nas demais
/// plataformas segue o fluxo do cartão, sem nenhuma mudança.
class PlansPage extends StatefulWidget {
  /// Abre os links dos Termos e da Privacidade (só no iPhone). Nulo = abre
  /// no navegador; os testes trocam por um falso.
  final LinkOpener? openLink;

  const PlansPage({super.key, this.openLink});

  @override
  State<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends State<PlansPage> {
  final _controller = injector<PlansController>();
  final _apple = injector<ApplePurchaseController>();

  /// iOS: compra, preço e gestão pela Apple (decisão única no resolver).
  final bool _isApple = injector<PaymentProviderResolver>().usesApple;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await _controller.loadPlans();
    if (!mounted) return;
    setState(() => _selectedId ??= _initialSelection()?.id);
    if (_isApple) {
      _apple.resync();
      await _apple.loadProducts(_controller.plans);
    }
  }

  Plan? _initialSelection() {
    final plans = _controller.plans;
    if (plans.isEmpty) return null;
    final current = _controller.currentPlan;
    if (current != null && !current.isFree) return current;
    return plans.firstWhere((p) => !p.isFree, orElse: () => plans.first);
  }

  Plan? get _selected {
    for (final plan in _controller.plans) {
      if (plan.id == _selectedId) return plan;
    }
    return null;
  }

  /// Assinatura que ainda não está em dia (processando, pendente, cancelada).
  Subscription? get _blockingSubscription {
    final subscription = _controller.subscription;
    if (subscription == null || subscription.isActive) return null;
    return subscription;
  }

  String _ctaLabel(Plan? selected) {
    if (_blockingSubscription != null) return 'Ver minha assinatura';
    if (selected == null) return 'Escolha um plano';
    if (_controller.isCurrent(selected)) return 'Seu plano atual';
    if (_controller.subscription == null) {
      return 'Continuar com ${selected.name}';
    }
    return selected.isFree
        ? 'Voltar para o Free'
        : 'Mudar para ${selected.name}';
  }

  VoidCallback? _ctaAction(Plan? selected) {
    if (_blockingSubscription != null) {
      return () => Navigator.pushNamed(context, AppRoutes.mySubscription);
    }
    if (selected == null || _controller.isCurrent(selected)) return null;
    return () => _continue(selected);
  }

  Future<void> _continue(Plan selected) async {
    if (_controller.subscription == null) {
      injector<CheckoutController>().startSubscribe(
        selected,
        currentPlan: _controller.currentPlan,
      );
      await Navigator.pushNamed(context, AppRoutes.checkoutHolder);
    } else if (selected.isFree) {
      await Navigator.pushNamed(context, AppRoutes.cancelSubscription);
    } else {
      injector<SubscriptionController>().loadPreview(selected.id);
      await Navigator.pushNamed(context, AppRoutes.changePlan);
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_isApple) {
      return ApplePlansView(
        plans: _controller,
        apple: _apple,
        onReload: _load,
        openLink: widget.openLink,
      );
    }
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.isLoading && _controller.plans.isEmpty) {
          return const Scaffold(
            body: Center(child: LemeLoader()),
          );
        }
        if (_controller.plans.isEmpty) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: LemeErrorState(
                message: _controller.errorMessage ?? 'Erro ao carregar planos',
                onRetry: _load,
              ),
            ),
          );
        }

        final selected = _selected;
        final blocking = _blockingSubscription;
        return SubscriptionScaffold(
          header: const Align(
            alignment: Alignment.centerLeft,
            child: SubscriptionBackButton(),
          ),
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LemePrimaryButton(
                label: _ctaLabel(selected),
                onPressed: _ctaAction(selected),
              ),
              const SizedBox(height: 10),
              const Text(
                'Renovação automática todo mês. '
                'Você pode trocar de plano depois.',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption,
              ),
            ],
          ),
          children: [
            const _Title(),
            if (blocking != null) _SubscriptionNotice(subscription: blocking),
            for (final plan in _controller.plans)
              _PlanCard(
                plan: plan,
                isCurrent: _controller.isCurrent(plan),
                isSelected: plan.id == _selectedId,
                onTap: () => setState(() => _selectedId = plan.id),
              ),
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
          'Cobrança mensal no cartão. Cancele quando quiser.',
          style: AppTextStyles.body,
        ),
      ],
    );
  }
}

class _SubscriptionNotice extends StatelessWidget {
  final Subscription subscription;

  const _SubscriptionNotice({required this.subscription});

  String get _message {
    final lastDay = subscription.lastPaidDay;
    return switch (subscription.status) {
      SubscriptionStatus.pending =>
        'Seu pagamento ainda está em análise. Acompanhe em Minha assinatura.',
      SubscriptionStatus.pastDue =>
        'Há uma cobrança em aberto. Atualize o pagamento antes de mudar de '
            'plano.',
      _ =>
        lastDay == null
            ? 'Sua assinatura foi cancelada. Reative-a para mudar de plano.'
            : 'Sua assinatura foi cancelada e termina em ${formatDate(lastDay)}. '
                  'Reative-a para mudar de plano.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: AppColors.lataoClaro,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _message,
              style: const TextStyle(
                color: AppColors.textoSuave,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final Plan plan;
  final bool isCurrent;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.isCurrent,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final features = plan.features.where((f) => f.included).toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return Semantics(
      selected: isSelected,
      button: true,
      label: 'Plano ${plan.name}',
      child: LemeCard(
        onTap: onTap,
        border: isSelected
            ? const BorderSide(color: AppColors.lataoClaro, width: 1.5)
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    plan.name,
                    style: const TextStyle(
                      color: AppColors.marfim,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isCurrent)
                  const LemePill(label: 'Plano atual', tone: LemeTone.neutral)
                else if (isSelected)
                  const LemePill(label: 'Selecionado'),
              ],
            ),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                text: formatMoney(plan.price),
                children: [
                  if (!plan.isFree)
                    const TextSpan(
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
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            if (features.isNotEmpty) const SizedBox(height: 12),
            for (final feature in features)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: plan.isFree
                    ? Text(
                        feature.name,
                        style: const TextStyle(
                          color: AppColors.cinza,
                          fontSize: 14,
                        ),
                      )
                    : Row(
                        children: [
                          const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: AppColors.lataoClaro,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              feature.name,
                              style: const TextStyle(
                                color: AppColors.marfim,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
