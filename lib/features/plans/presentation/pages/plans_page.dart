import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../domain/entities/plan.dart';
import '../controllers/plans_controller.dart';

class PlansPage extends StatefulWidget {
  const PlansPage({super.key});

  @override
  State<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends State<PlansPage> {
  late final PlansController _controller;

  @override
  void initState() {
    super.initState();
    _controller = injector<PlansController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.loadPlans();
    });
  }

  bool _isCurrent(Plan plan) =>
      _controller.currentPlan?.id == plan.id ||
      _controller.currentPlan?.type == plan.type;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plano de assinatura')),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_controller.errorMessage != null && _controller.plans.isEmpty) {
            return Center(
              child: LemeErrorState(
                message: _controller.errorMessage!,
                onRetry: _controller.loadPlans,
              ),
            );
          }

          final plans = _controller.plans;

          return RefreshIndicator(
            onRefresh: _controller.loadPlans,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  children: [
                    const Text(
                      'Escolha o plano que acompanha o seu momento. Você pode trocar quando quiser.',
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: 20),
                    for (final plan in plans) ...[
                      _PlanCard(
                        plan: plan,
                        isCurrentPlan: _isCurrent(plan),
                        isSubscribing: _controller.isSubscribing,
                        onSelect: () => _confirmPlanChange(plan),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmPlanChange(Plan plan) async {
    if (_isCurrent(plan)) return;

    final confirmed = await showLemeConfirmDialog(
      context,
      title: 'Mudar para ${plan.name}?',
      message: plan.price == 0
          ? 'Seu plano passa a ser o ${plan.name}, sem custo.'
          : 'Seu plano passa a ser o ${plan.name} por ${formatMoney(plan.price)}/mês.',
      confirmLabel: 'Confirmar',
    );
    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.subscribe(plan);
    showLemeSnackBarOn(
      messenger,
      success
          ? 'Plano ${plan.name} ativado'
          : (_controller.errorMessage ?? 'Erro ao alterar plano'),
      error: !success,
    );
  }
}

class _PlanCard extends StatelessWidget {
  final Plan plan;
  final bool isCurrentPlan;
  final bool isSubscribing;
  final VoidCallback onSelect;

  const _PlanCard({
    required this.plan,
    required this.isCurrentPlan,
    required this.isSubscribing,
    required this.onSelect,
  });

  IconData get _icon {
    if (plan.isFree) return Icons.sailing_outlined;
    if (plan.isPlus) return Icons.explore_outlined;
    return Icons.workspace_premium_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      radius: 24,
      border: isCurrentPlan
          ? const BorderSide(color: AppColors.lataoClaro, width: 1.5)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LemeIconBox(icon: _icon),
              const SizedBox(width: 12),
              Expanded(
                child: Text(plan.name, style: AppTextStyles.sheetTitle),
              ),
              if (isCurrentPlan) const LemePill(label: 'Plano atual'),
            ],
          ),
          const SizedBox(height: 16),
          Text.rich(
            TextSpan(
              text: formatMoney(plan.price),
              children: [
                const TextSpan(
                    text: ' /mês',
                    style: TextStyle(
                      color: AppColors.cinza,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                    ),
                  ),
              ],
            ),
            style: AppTextStyles.amount.copyWith(fontSize: 28),
          ),
          if (plan.description != null && plan.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(plan.description!, style: AppTextStyles.body.copyWith(fontSize: 14)),
          ],
          if (plan.features.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 14),
            for (final feature in plan.features)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: MergeSemantics(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        feature.included ? Icons.check_rounded : Icons.close_rounded,
                        size: 18,
                        semanticLabel: feature.included ? 'Incluso' : 'Não incluso',
                        color: feature.included ? AppColors.success : AppColors.nevoa,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          feature.name,
                          style: TextStyle(
                            fontSize: 14,
                            color: feature.included ? AppColors.marfim : AppColors.cinza,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 18),
          if (isCurrentPlan)
            const LemeSecondaryButton(label: 'Seu plano atual')
          else
            LemePrimaryButton(
              label: 'Escolher ${plan.name}',
              onPressed: isSubscribing ? null : onSelect,
            ),
        ],
      ),
    );
  }
}
