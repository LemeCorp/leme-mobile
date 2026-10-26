import 'package:flutter/material.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/checkout_controller.dart';
import '../controllers/payment_methods_controller.dart';
import '../widgets/card_form.dart';
import '../widgets/subscription_layout.dart';

/// Adicionar cartão fora da contratação (formas de pagamento e cobrança
/// pendente). Fecha com `true` quando o cartão é salvo.
class AddPaymentMethodPage extends StatefulWidget {
  const AddPaymentMethodPage({super.key});

  @override
  State<AddPaymentMethodPage> createState() => _AddPaymentMethodPageState();
}

class _AddPaymentMethodPageState extends State<AddPaymentMethodPage> {
  final _controller = injector<PaymentMethodsController>();
  final _checkout = injector<CheckoutController>();
  final _formKey = GlobalKey<CardFormState>();
  bool _checkingHolder = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureHolder());
  }

  /// O Asaas só tokeniza o cartão com os dados do titular: quem ainda não
  /// contratou um plano preenche esses dados antes do cartão.
  Future<void> _ensureHolder() async {
    await _checkout.loadCustomer();
    if (!mounted) return;
    if (_checkout.customer == null) {
      final saved = await Navigator.pushNamed(context, AppRoutes.billingHolder);
      if (!mounted) return;
      if (saved != true) {
        Navigator.pop(context);
        return;
      }
    }
    setState(() => _checkingHolder = false);
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    final input = form?.submit();
    if (form == null || input == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final created = await _controller.add(input);
    if (!mounted) return;
    if (created == null) {
      showLemeSnackBarOn(
        messenger,
        _controller.errorMessage ?? 'Não foi possível adicionar o cartão',
        error: true,
      );
      return;
    }
    form.clear();
    Navigator.pop(context, true);
    showLemeSnackBarOn(
      messenger,
      created.isDefault
          ? 'Cartão adicionado e definido como padrão'
          : 'Cartão adicionado',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => SubscriptionScaffold(
        header: const SubscriptionHeader(title: 'Adicionar cartão'),
        gap: 18,
        footer: _checkingHolder
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SecurePaymentNote(),
                  const SizedBox(height: 12),
                  LemePrimaryButton(
                    label: 'Salvar cartão',
                    loading: _controller.isSaving,
                    onPressed: _save,
                  ),
                ],
              ),
        children: [
          if (_checkingHolder)
            const Center(child: CircularProgressIndicator())
          else
            CardForm(key: _formKey),
        ],
      ),
    );
  }
}
