import 'package:flutter/material.dart';

import '../../../../core/formatters/mask_input_formatter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/card_input.dart';
import 'card_widgets.dart';

/// Algoritmo de Luhn: pega erros de digitação antes de chamar o gateway.
bool isValidCardNumber(String digits) {
  if (digits.length < 13 || digits.length > 19) return false;
  var sum = 0;
  var doubleIt = false;
  for (var i = digits.length - 1; i >= 0; i--) {
    var value = int.parse(digits[i]);
    if (doubleIt) {
      value *= 2;
      if (value > 9) value -= 9;
    }
    sum += value;
    doubleIt = !doubleIt;
  }
  return sum % 10 == 0;
}

/// "MM/AA" -> (mês, ano com 4 dígitos), ou `null` se inválida ou vencida.
(int, int)? parseCardExpiry(String value, {DateTime? now}) {
  final digits = onlyDigits(value);
  if (digits.length != 4) return null;
  final month = int.parse(digits.substring(0, 2));
  final year = 2000 + int.parse(digits.substring(2));
  if (month < 1 || month > 12) return null;
  final today = now ?? DateTime.now();
  if (!DateTime(year, month + 1).isAfter(today)) return null;
  return (month, year);
}

/// Prévia + campos do cartão (tela 04). Use [CardFormState.submit] para
/// validar e montar o [CardInput].
class CardForm extends StatefulWidget {
  final bool showDefaultSwitch;
  final bool initialDefault;

  const CardForm({
    super.key,
    this.showDefaultSwitch = true,
    this.initialDefault = true,
  });

  @override
  State<CardForm> createState() => CardFormState();
}

class CardFormState extends State<CardForm> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _holder = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  late bool _isDefault = widget.initialDefault;

  @override
  void initState() {
    super.initState();
    for (final controller in [_number, _holder, _expiry]) {
      controller.addListener(_refreshPreview);
    }
  }

  void _refreshPreview() => setState(() {});

  @override
  void dispose() {
    for (final controller in [_number, _holder, _expiry, _cvv]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Valida e devolve os dados digitados, ou `null` se houver erro.
  CardInput? submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return null;
    final (month, year) = parseCardExpiry(_expiry.text)!;
    return CardInput(
      number: onlyDigits(_number.text),
      holderName: _holder.text.trim(),
      expiryMonth: month,
      expiryYear: year,
      cvv: onlyDigits(_cvv.text),
      isDefault: _isDefault,
    );
  }

  /// Apaga os dados sensíveis da memória depois do envio.
  void clear() {
    _number.clear();
    _cvv.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardPreview(
            digits: onlyDigits(_number.text),
            holderName: _holder.text,
            expiry: _expiry.text,
          ),
          const SizedBox(height: 18),
          LemeTextField(
            label: 'Número do cartão',
            controller: _number,
            hint: '0000 0000 0000 0000',
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: const [MaskInputFormatter.cardNumber],
            autofillHints: const [AutofillHints.creditCardNumber],
            validator: (value) => isValidCardNumber(onlyDigits(value ?? ''))
                ? null
                : 'Confira o número do cartão',
          ),
          const SizedBox(height: 14),
          LemeTextField(
            label: 'Nome impresso no cartão',
            controller: _holder,
            hint: 'Como aparece no cartão',
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.creditCardName],
            validator: (value) => (value ?? '').trim().length < 3
                ? 'Informe o nome impresso no cartão'
                : null,
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LemeTextField(
                  label: 'Validade',
                  controller: _expiry,
                  hint: 'MM/AA',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: const [MaskInputFormatter.cardExpiry],
                  autofillHints: const [AutofillHints.creditCardExpirationDate],
                  validator: (value) => parseCardExpiry(value ?? '') == null
                      ? 'Validade inválida'
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LemeTextField(
                  label: 'CVV',
                  controller: _cvv,
                  hint: '123',
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  autofillHints: const [AutofillHints.creditCardSecurityCode],
                  validator: (value) {
                    final length = onlyDigits(value ?? '').length;
                    return length < 3 ? 'CVV inválido' : null;
                  },
                ),
              ),
            ],
          ),
          if (widget.showDefaultSwitch) ...[
            const SizedBox(height: 14),
            LemeSwitchRow(
              title: 'Usar como cartão padrão',
              value: _isDefault,
              onChanged: (value) => setState(() => _isDefault = value),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Pagamento processado pelo Asaas. Não guardamos o número do cartão."
class SecurePaymentNote extends StatelessWidget {
  const SecurePaymentNote({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.cinza),
        SizedBox(width: 8),
        Flexible(
          child: Text(
            'Pagamento processado pelo Asaas. '
            'Não guardamos o número do cartão.',
            style: AppTextStyles.caption,
          ),
        ),
      ],
    );
  }
}
