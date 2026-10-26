import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/payment_method.dart';
import '../controllers/payment_methods_controller.dart';
import '../widgets/card_widgets.dart';
import '../widgets/subscription_layout.dart';

/// Tela 12: formas de pagamento da assinatura.
class PaymentMethodsPage extends StatefulWidget {
  const PaymentMethodsPage({super.key});

  @override
  State<PaymentMethodsPage> createState() => _PaymentMethodsPageState();
}

class _PaymentMethodsPageState extends State<PaymentMethodsPage> {
  final _controller = injector<PaymentMethodsController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _controller.load());
  }

  Future<void> _add() async {
    final added = await Navigator.pushNamed(
      context,
      AppRoutes.addPaymentMethod,
    );
    if (added == true && mounted) _controller.load();
  }

  Future<void> _setDefault(PaymentMethod method) async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.setDefault(method.id);
    showLemeSnackBarOn(
      messenger,
      success
          ? 'Cartão padrão atualizado'
          : _controller.errorMessage ?? 'Erro ao trocar o cartão padrão',
      error: !success,
    );
  }

  Future<void> _remove(PaymentMethod method) async {
    final confirmed = await showLemeConfirmDialog(
      context,
      title: 'Remover cartão?',
      message:
          '${cardLabel(method)} deixa de aparecer nas formas de '
          'pagamento.',
      confirmLabel: 'Remover',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.remove(method.id);
    showLemeSnackBarOn(
      messenger,
      success
          ? 'Cartão removido'
          : _controller.errorMessage ?? 'Erro ao remover o cartão',
      error: !success,
    );
  }

  void _showActions(PaymentMethod method) {
    showLemeActions(
      context,
      title: cardLabel(method),
      actions: [
        if (!method.isDefault && !method.expired)
          LemeSheetAction(
            icon: Icons.check_circle_outline_rounded,
            label: 'Tornar padrão',
            onTap: () => _setDefault(method),
          ),
        LemeSheetAction(
          icon: Icons.delete_outline_rounded,
          label: 'Remover cartão',
          destructive: true,
          onTap: () => _remove(method),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final methods = _controller.methods;
        final loading =
            _controller.status == PaymentMethodsStatus.loading &&
            methods.isEmpty;
        return SubscriptionScaffold(
          header: const SubscriptionHeader(title: 'Formas de pagamento'),
          footer: LemeSecondaryButton(
            label: 'Adicionar cartão',
            icon: Icons.add_rounded,
            onPressed: _add,
          ),
          children: [
            Text(
              'A assinatura é cobrada no cartão padrão. Trocar o padrão vale a '
              'partir da próxima cobrança.',
              style: AppTextStyles.body.copyWith(fontSize: 14),
            ),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (_controller.status == PaymentMethodsStatus.error)
              LemeErrorState(
                message: _controller.errorMessage ?? 'Erro ao carregar',
                onRetry: _controller.load,
              )
            else if (methods.isEmpty)
              const LemeEmptyState(
                icon: Icons.credit_card_rounded,
                title: 'Nenhum cartão',
                message: 'Adicione um cartão para pagar a assinatura.',
              )
            else
              for (final method in methods)
                _MethodCard(
                  method: method,
                  busy: _controller.busyId == method.id,
                  onSetDefault: () => _setDefault(method),
                  onRemove: () => _remove(method),
                  onMore: () => _showActions(method),
                ),
          ],
        );
      },
    );
  }
}

class _MethodCard extends StatelessWidget {
  final PaymentMethod method;
  final bool busy;
  final VoidCallback onSetDefault;
  final VoidCallback onRemove;
  final VoidCallback onMore;

  const _MethodCard({
    required this.method,
    required this.busy,
    required this.onSetDefault,
    required this.onRemove,
    required this.onMore,
  });

  Widget get _trailing {
    if (busy) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (method.expired) {
      return IconButton(
        tooltip: 'Remover cartão final ${method.last4}',
        onPressed: onRemove,
        icon: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.cinza,
          size: 20,
        ),
      );
    }
    if (method.isDefault) {
      return const Padding(
        padding: EdgeInsets.only(right: 8),
        child: LemePill(label: 'Padrão'),
      );
    }
    return SubscriptionLink(label: 'Tornar padrão', onPressed: onSetDefault);
  }

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      onTap: method.expired ? null : onMore,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      border: method.isDefault
          ? const BorderSide(color: AppColors.lataoClaro, width: 1.5)
          : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(child: PaymentMethodSummary(method: method)),
            _trailing,
          ],
        ),
      ),
    );
  }
}
