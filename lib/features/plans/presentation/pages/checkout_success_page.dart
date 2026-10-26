import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../domain/entities/plan_comparison.dart';
import '../controllers/checkout_controller.dart';
import '../subscription_navigation.dart';
import '../widgets/subscription_layout.dart';

/// Tela 07: assinatura ativa (ou upgrade aplicado).
class CheckoutSuccessPage extends StatelessWidget {
  const CheckoutSuccessPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = injector<CheckoutController>();
    final plan = controller.subscription?.plan ?? controller.plan;
    if (plan == null) return const Scaffold(body: SizedBox.shrink());

    final from = controller.fromPlan;
    final unlocked = from == null
        ? plan.features.where((f) => f.included).map((f) => f.name).toList()
        : planGains(from, plan);
    final nextDue = controller.subscription?.nextDueDate;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) backToHome(context);
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Center(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        const Center(
                          child: ResultBadge(
                            icon: Icons.check_rounded,
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Semantics(
                          header: true,
                          child: Text(
                            'Bem-vindo ao ${plan.name}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.marfim,
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          nextDue == null
                              ? 'Sua assinatura está ativa.'
                              : 'Sua assinatura está ativa. A próxima cobrança '
                                    'será em ${formatDate(nextDue)}.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body,
                        ),
                        if (unlocked.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          LemeCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Liberado agora',
                                  style: AppTextStyles.label,
                                ),
                                for (final item in unlocked) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    item,
                                    style: const TextStyle(
                                      color: AppColors.marfim,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                LemePrimaryButton(
                  label: 'Começar a usar',
                  onPressed: () => backToHome(context),
                ),
                const SizedBox(height: 4),
                SubscriptionLink(
                  label: 'Ver minha assinatura',
                  fontSize: 15,
                  onPressed: () => openMySubscription(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
