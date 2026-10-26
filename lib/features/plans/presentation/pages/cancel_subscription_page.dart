import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../domain/entities/plan_comparison.dart';
import '../../domain/entities/subscription.dart';
import '../controllers/plans_controller.dart';
import '../controllers/subscription_controller.dart';
import '../subscription_navigation.dart';
import '../widgets/subscription_layout.dart';

const _reasons = [
  'Está caro para mim',
  'Não estou usando',
  'Falta um recurso que preciso',
  'Outro motivo',
];

/// Tela 14: cancelar assinatura. O acesso segue até o fim do período pago.
class CancelSubscriptionPage extends StatefulWidget {
  const CancelSubscriptionPage({super.key});

  @override
  State<CancelSubscriptionPage> createState() => _CancelSubscriptionPageState();
}

class _CancelSubscriptionPageState extends State<CancelSubscriptionPage> {
  final _controller = injector<SubscriptionController>();
  final _plans = injector<PlansController>();
  String? _reason;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.subscription == null) _controller.load();
      if (_plans.freePlan == null) _plans.loadPlans();
    });
  }

  Future<void> _confirm(Subscription subscription) async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.cancel(reason: _reason);
    if (!mounted) return;
    if (!success) {
      showLemeSnackBarOn(
        messenger,
        _controller.errorMessage ?? 'Não foi possível cancelar',
        error: true,
      );
      return;
    }
    final lastDay = _controller.subscription?.lastPaidDay;
    showLemeSnackBarOn(
      messenger,
      lastDay == null
          ? 'Assinatura cancelada. Você voltou para o Free.'
          : 'Assinatura cancelada. Você continua no '
                '${subscription.plan.name} até ${formatDate(lastDay)}.',
    );
    openMySubscription(context);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, _plans]),
      builder: (context, _) {
        final subscription = _controller.subscription;
        const header = SubscriptionHeader(title: 'Cancelar assinatura');
        if (subscription == null) {
          return const SubscriptionScaffold(
            header: header,
            children: [Center(child: CircularProgressIndicator())],
          );
        }

        final plan = subscription.plan;
        final free = _plans.freePlan;
        final restrictions = free == null
            ? <String>[]
            : freePlanRestrictions(plan, free);
        final lastDay = subscription.lastPaidDay;
        final keepsAccess = subscription.isActive && lastDay != null;

        return SubscriptionScaffold(
          header: header,
          gap: 18,
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LemePrimaryButton(
                label: 'Manter assinatura',
                onPressed: _controller.isBusy
                    ? null
                    : () => Navigator.pop(context),
              ),
              const SizedBox(height: 10),
              DestructiveOutlineButton(
                label: 'Confirmar cancelamento',
                loading: _controller.isBusy,
                onPressed: () => _confirm(subscription),
              ),
            ],
          ),
          children: [
            LemeCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    keepsAccess
                        ? 'Você continua no ${plan.name} até '
                              '${formatDate(lastDay)}'
                        : 'Sua assinatura termina agora',
                    style: AppTextStyles.cardTitle,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    keepsAccess
                        ? 'Depois disso, sua conta volta para o Free e não '
                              'haverá novas cobranças. Seus dados não são '
                              'apagados.'
                        : 'Como a cobrança está em aberto, sua conta volta '
                              'para o Free ao confirmar. Seus dados não são '
                              'apagados.',
                    style: const TextStyle(
                      color: AppColors.cinza,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            if (restrictions.isNotEmpty)
              HighlightList(title: 'No Free', items: restrictions),
            _ReasonPicker(
              value: _reason,
              onChanged: (reason) => setState(() => _reason = reason),
            ),
          ],
        );
      },
    );
  }
}

class _ReasonPicker extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  const _ReasonPicker({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Por que está cancelando? (opcional)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ExcludeSemantics(
            child: Text(
              'Por que está cancelando? (opcional)',
              style: AppTextStyles.label,
            ),
          ),
          const SizedBox(height: 6),
          RadioGroup<String>(
            groupValue: value,
            onChanged: onChanged,
            child: Column(
              children: [
                for (final reason in _reasons)
                  RadioListTile<String>(
                    value: reason,
                    title: Text(
                      reason,
                      style: const TextStyle(
                        color: AppColors.marfim,
                        fontSize: 15,
                      ),
                    ),
                    activeColor: AppColors.lataoClaro,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
