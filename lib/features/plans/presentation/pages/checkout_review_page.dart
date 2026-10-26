import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/checkout_controller.dart';
import '../subscription_navigation.dart';
import '../widgets/card_widgets.dart';
import '../widgets/subscription_layout.dart';

/// Tela 05: revisão e confirmação da assinatura.
class CheckoutReviewPage extends StatelessWidget {
  const CheckoutReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = injector<CheckoutController>();
    final plan = controller.plan;
    final card = controller.paymentMethod;
    if (plan == null || card == null) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final price = monthlyPrice(plan.price);

    return SubscriptionScaffold(
      header: const CheckoutStepHeader(step: 3),
      gap: 18,
      footer: LemePrimaryButton(
        label: 'Assinar por $price',
        onPressed: () =>
            Navigator.pushNamed(context, AppRoutes.checkoutProcessing),
      ),
      children: [
        const CheckoutStepTitle(title: 'Revise sua assinatura'),
        LemeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Plano ${plan.name}',
                          style: const TextStyle(
                            color: AppColors.marfim,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Mensal, renovação automática',
                          style: TextStyle(
                            color: AppColors.cinza,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SubscriptionLink(
                    label: 'Trocar',
                    onPressed: () => Navigator.popUntil(
                      context,
                      (route) =>
                          route.settings.name == AppRoutes.plans ||
                          route.isFirst,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: AppColors.linha),
              const SizedBox(height: 14),
              SummaryRow(label: 'Cobrado hoje', value: formatMoney(plan.price)),
              const SizedBox(height: 14),
              SummaryRow(
                label: 'Próxima cobrança',
                value: formatDate(addOneMonth(DateTime.now())),
              ),
              const SizedBox(height: 14),
              SummaryRow(label: 'Depois', value: price),
            ],
          ),
        ),
        LemeCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Expanded(child: PaymentMethodSummary(method: card)),
              SubscriptionLink(
                label: 'Alterar',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Text(
          'Ao assinar, você autoriza a cobrança mensal de '
          '${formatMoney(plan.price)} neste cartão até cancelar. '
          'Cancele quando quiser em Minha assinatura.',
          style: const TextStyle(
            color: AppColors.cinza,
            fontSize: 13,
            height: 1.55,
          ),
        ),
      ],
    );
  }
}
