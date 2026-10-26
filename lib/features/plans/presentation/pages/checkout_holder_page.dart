import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/formatters/mask_input_formatter.dart';
import '../../../../core/utils/document_validator.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/billing_customer.dart';
import '../controllers/checkout_controller.dart';
import '../widgets/subscription_layout.dart';

/// Tela 03: dados do titular da cobrança.
///
/// Com [standalone], é pedida antes de adicionar um cartão fora da
/// contratação e fecha com `true` quando os dados são salvos.
class CheckoutHolderPage extends StatefulWidget {
  final bool standalone;

  const CheckoutHolderPage({super.key, this.standalone = false});

  @override
  State<CheckoutHolderPage> createState() => _CheckoutHolderPageState();
}

class _CheckoutHolderPageState extends State<CheckoutHolderPage> {
  final _controller = injector<CheckoutController>();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _document = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _postalCode = TextEditingController();
  final _number = TextEditingController();

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  @override
  void dispose() {
    for (final field in [
      _name,
      _document,
      _email,
      _phone,
      _postalCode,
      _number,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  /// Usa os dados já salvos do titular ou, na primeira vez, os do perfil.
  Future<void> _prefill() async {
    await _controller.loadCustomer();
    final customer = _controller.customer;
    if (customer != null) {
      _name.text = customer.name;
      _document.text = MaskInputFormatter.cpf.apply(customer.cpfCnpj);
      _email.text = customer.email;
      _phone.text = MaskInputFormatter.phone.apply(customer.phone);
      _postalCode.text = MaskInputFormatter.cep.apply(customer.postalCode);
      _number.text = customer.addressNumber;
      return;
    }

    final storage = injector<FlutterSecureStorage>();
    final name = await storage.read(key: 'user_name') ?? '';
    final lastName = await storage.read(key: 'user_lastName') ?? '';
    _name.text = '$name $lastName'.trim();
    _email.text = await storage.read(key: 'user_email') ?? '';
    _phone.text = MaskInputFormatter.phone.apply(
      await storage.read(key: 'user_phone') ?? '',
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final messenger = ScaffoldMessenger.of(context);

    final saved = await _controller.saveCustomer(
      BillingCustomer(
        name: _name.text.trim(),
        cpfCnpj: onlyDigits(_document.text),
        email: _email.text.trim(),
        phone: onlyDigits(_phone.text),
        postalCode: onlyDigits(_postalCode.text),
        addressNumber: _number.text.trim(),
      ),
    );
    if (!mounted) return;
    if (saved && widget.standalone) {
      Navigator.pop(context, true);
    } else if (saved) {
      Navigator.pushNamed(context, AppRoutes.checkoutCard);
    } else {
      showLemeSnackBarOn(
        messenger,
        _controller.failure?.message ?? 'Erro ao salvar os dados do titular',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Form(
        key: _formKey,
        child: SubscriptionScaffold(
          header: widget.standalone
              ? const SubscriptionHeader(title: 'Adicionar cartão')
              : const CheckoutStepHeader(step: 1),
          gap: 18,
          footer: LemePrimaryButton(
            label: 'Continuar',
            loading: _controller.isSavingCustomer,
            onPressed: _controller.isLoadingCustomer ? null : _submit,
          ),
          children: [
            CheckoutStepTitle(
              title: 'Dados do titular',
              subtitle: widget.standalone
                  ? 'Precisamos desses dados para cadastrar o cartão no seu '
                        'nome.'
                  : 'Precisamos desses dados para emitir a cobrança no seu '
                        'nome.',
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LemeTextField(
                  label: 'Nome completo',
                  controller: _name,
                  hint: 'Como no documento',
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: (value) =>
                      (value ?? '').trim().split(RegExp(r'\s+')).length < 2
                      ? 'Informe nome e sobrenome'
                      : null,
                ),
                const SizedBox(height: 14),
                LemeTextField(
                  label: 'CPF',
                  controller: _document,
                  hint: '000.000.000-00',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: const [MaskInputFormatter.cpf],
                  validator: (value) =>
                      isValidCpf(value ?? '') ? null : 'CPF inválido',
                ),
                const SizedBox(height: 14),
                LemeTextField(
                  label: 'E-mail',
                  controller: _email,
                  hint: 'voce@email.com',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: (value) =>
                      RegExp(
                        r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                      ).hasMatch((value ?? '').trim())
                      ? null
                      : 'E-mail inválido',
                ),
                const SizedBox(height: 14),
                LemeTextField(
                  label: 'Celular',
                  controller: _phone,
                  hint: '(00) 00000-0000',
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  inputFormatters: const [MaskInputFormatter.phone],
                  autofillHints: const [AutofillHints.telephoneNumber],
                  validator: (value) {
                    final length = onlyDigits(value ?? '').length;
                    return length < 10 ? 'Celular inválido' : null;
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: LemeTextField(
                        label: 'CEP',
                        controller: _postalCode,
                        hint: '00000-000',
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        inputFormatters: const [MaskInputFormatter.cep],
                        autofillHints: const [AutofillHints.postalCode],
                        validator: (value) =>
                            onlyDigits(value ?? '').length == 8
                            ? null
                            : 'CEP inválido',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: LemeTextField(
                        label: 'Número',
                        controller: _number,
                        hint: '123',
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Informe o número'
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
