import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/checkout_controller.dart';
import '../widgets/subscription_layout.dart';

/// Tela 08: pagamento recusado. Nada foi cobrado.
class CheckoutRefusedPage extends StatelessWidget {
  const CheckoutRefusedPage({super.key});

  void _useAnotherCard(BuildContext context, CheckoutController controller) {
    if (controller.isUpgrade) {
      Navigator.pushReplacementNamed(context, AppRoutes.paymentMethods);
      return;
    }
    controller.requestNewCard();
    final navigator = Navigator.of(context);
    navigator.popUntil(
      (route) => route.settings.name == AppRoutes.checkoutCard || route.isFirst,
    );
    // A etapa do cartão já está montada: recria para abrir o formulário.
    navigator.pushReplacementNamed(AppRoutes.checkoutCard);
  }

  @override
  Widget build(BuildContext context) {
    final controller = injector<CheckoutController>();
    final card = controller.isUpgrade
        ? controller.subscription?.paymentMethod ?? controller.paymentMethod
        : controller.paymentMethod;
    final reason = controller.failure?.message;
    final cardText = card == null
        ? 'no seu cartão'
        : 'no cartão ${card.maskedNumber}';

    return Scaffold(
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
                          icon: Icons.error_outline_rounded,
                          color: AppColors.error,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Semantics(
                        header: true,
                        child: const Text(
                          'Pagamento não aprovado',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.marfim,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'O banco emissor recusou a cobrança $cardText. '
                        'Nada foi cobrado.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body,
                      ),
                      if (reason != null && reason.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Motivo: $reason',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.caption,
                        ),
                      ],
                      const SizedBox(height: 20),
                      const LemeCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'O que costuma resolver',
                              style: AppTextStyles.label,
                            ),
                            SizedBox(height: 10),
                            _Tip('Conferir número, validade e CVV'),
                            SizedBox(height: 10),
                            _Tip('Verificar o limite disponível'),
                            SizedBox(height: 10),
                            _Tip('Liberar compras online no app do banco'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              LemePrimaryButton(
                label: 'Usar outro cartão',
                onPressed: () => _useAnotherCard(context, controller),
              ),
              const SizedBox(height: 10),
              LemeSecondaryButton(
                label: 'Tentar novamente',
                onPressed: () => Navigator.pushReplacementNamed(
                  context,
                  AppRoutes.checkoutProcessing,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  final String text;

  const _Tip(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.marfim,
        fontSize: 15,
        height: 1.45,
      ),
    );
  }
}
