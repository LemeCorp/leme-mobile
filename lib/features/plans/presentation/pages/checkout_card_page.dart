import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/payment_method.dart';
import '../controllers/checkout_controller.dart';
import '../controllers/payment_methods_controller.dart';
import '../widgets/card_form.dart';
import '../widgets/card_widgets.dart';
import '../widgets/subscription_layout.dart';

/// Tela 04: cartão da assinatura. Com cartões salvos, o usuário escolhe um
/// deles ou adiciona outro.
class CheckoutCardPage extends StatefulWidget {
  const CheckoutCardPage({super.key});

  @override
  State<CheckoutCardPage> createState() => _CheckoutCardPageState();
}

class _CheckoutCardPageState extends State<CheckoutCardPage> {
  final _checkout = injector<CheckoutController>();
  final _methods = injector<PaymentMethodsController>();
  final _formKey = GlobalKey<CardFormState>();
  bool _addingNew = false;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _addingNew = _checkout.consumeNewCardRequest();
    _load();
  }

  Future<void> _load() async {
    await _methods.load();
    if (!mounted) return;
    final usable = _methods.usableMethods;
    setState(() {
      _selectedId =
          _checkout.paymentMethod?.id ??
          _methods.defaultMethod?.id ??
          (usable.isEmpty ? null : usable.first.id);
    });
  }

  /// Há cartões salvos e o usuário não pediu para adicionar outro.
  bool get _choosingSaved => !_addingNew && _methods.usableMethods.isNotEmpty;

  Future<void> _continue() async {
    final PaymentMethod? method;
    if (_choosingSaved) {
      method = _methods.usableMethods
          .where((m) => m.id == _selectedId)
          .firstOrNull;
    } else {
      method = await _addCard();
    }
    if (method == null || !mounted) return;

    _checkout.selectPaymentMethod(method);
    Navigator.pushNamed(context, AppRoutes.checkoutReview);
  }

  Future<PaymentMethod?> _addCard() async {
    final form = _formKey.currentState;
    final input = form?.submit();
    if (form == null || input == null) return null;

    final messenger = ScaffoldMessenger.of(context);
    final created = await _methods.add(input);
    if (created == null) {
      showLemeSnackBarOn(
        messenger,
        _methods.errorMessage ?? 'Não foi possível adicionar o cartão',
        error: true,
      );
      return null;
    }
    form.clear();
    setState(() {
      _addingNew = false;
      _selectedId = created.id;
    });
    return created;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _methods,
      builder: (context, _) {
        final loading =
            _methods.status == PaymentMethodsStatus.loading &&
            _methods.methods.isEmpty;
        return SubscriptionScaffold(
          header: const CheckoutStepHeader(step: 2),
          gap: 18,
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SecurePaymentNote(),
              const SizedBox(height: 12),
              LemePrimaryButton(
                label: 'Continuar',
                loading: _methods.isSaving,
                onPressed: loading ? null : _continue,
              ),
            ],
          ),
          children: [
            const CheckoutStepTitle(title: 'Cartão de crédito'),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (_choosingSaved) ...[
              for (final method in _methods.usableMethods)
                _SavedCardOption(
                  method: method,
                  selected: method.id == _selectedId,
                  onTap: () => setState(() => _selectedId = method.id),
                ),
              LemeSecondaryButton(
                label: 'Adicionar outro cartão',
                icon: Icons.add_rounded,
                onPressed: () => setState(() => _addingNew = true),
              ),
            ] else ...[
              CardForm(key: _formKey),
              if (_methods.usableMethods.isNotEmpty)
                Center(
                  child: SubscriptionLink(
                    label: 'Usar um cartão salvo',
                    onPressed: () => setState(() => _addingNew = false),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _SavedCardOption extends StatelessWidget {
  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  const _SavedCardOption({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: LemeCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: selected
            ? const BorderSide(color: AppColors.lataoClaro, width: 1.5)
            : null,
        child: Row(
          children: [
            Expanded(child: PaymentMethodSummary(method: method)),
            if (method.isDefault) ...[
              const LemePill(label: 'Padrão'),
              const SizedBox(width: 8),
            ],
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.lataoClaro : AppColors.seta,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
