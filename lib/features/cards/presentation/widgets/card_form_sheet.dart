import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/currency_input_formatter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/card.dart';
import '../controllers/cards_controller.dart';
import 'card_options.dart';

/// Cadastro ou edição de cartão. Fecha com `true` quando salva.
class CardFormSheet extends StatefulWidget {
  final CreditCard? card;

  const CardFormSheet({super.key, this.card});

  @override
  State<CardFormSheet> createState() => _CardFormSheetState();
}

class _CardFormSheetState extends State<CardFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _lastDigitsController;
  late final TextEditingController _holderController;
  late final TextEditingController _limitController;
  late String _issuer;
  late String _brand;
  late int _dueDay;
  late int _closingDay;
  late String _color;
  late String _icon;
  bool _saving = false;

  bool get _isEdit => widget.card != null;

  @override
  void initState() {
    super.initState();
    final card = widget.card;
    _nameController = TextEditingController(text: card?.nome ?? '');
    _lastDigitsController = TextEditingController(text: card?.finalNumero ?? '');
    _holderController = TextEditingController(text: card?.nomeTitular ?? '');
    _limitController = TextEditingController(
      text: card == null ? '' : CurrencyInputFormatter.format(card.limiteDisponivel),
    );
    _issuer = card?.emissora ?? 'OUTRO';
    _brand = card?.bandeira ?? 'OUTRA';
    _dueDay = card?.diaVencimento ?? 10;
    _closingDay = card?.diaFechamento ?? 5;
    _color = card?.cor ?? cardColorChoices.keys.first;
    _icon = card?.icone ?? 'credit_card';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _lastDigitsController.dispose();
    _holderController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);

    final controller = GetIt.instance<CardsController>();
    final limit = CurrencyInputFormatter.parse(_limitController.text);
    final messenger = ScaffoldMessenger.of(context);

    final bool success;
    if (_isEdit) {
      success = await controller.updateCard(
        id: widget.card!.id,
        nome: _nameController.text.trim(),
        emissora: _issuer,
        bandeira: _brand,
        finalNumero: _lastDigitsController.text.trim(),
        nomeTitular: _holderController.text.trim(),
        diaVencimento: _dueDay,
        diaFechamento: _closingDay,
        limiteDisponivel: limit,
        cor: _color,
        icone: _icon,
      );
    } else {
      success = await controller.createCard(
        nome: _nameController.text.trim(),
        emissora: _issuer,
        bandeira: _brand,
        finalNumero: _lastDigitsController.text.trim(),
        nomeTitular: _holderController.text.trim(),
        diaVencimento: _dueDay,
        diaFechamento: _closingDay,
        limiteDisponivel: limit,
        cor: _color,
        icone: _icon,
      );
    }

    if (!mounted) return;

    if (success) {
      Navigator.pop(context, true);
      showLemeSnackBarOn(
        messenger,
        _isEdit ? 'Cartão atualizado' : 'Cartão cadastrado',
      );
    } else {
      setState(() => _saving = false);
      showLemeSnackBarOn(
        messenger,
        controller.errorMessage ??
            (_isEdit ? 'Erro ao atualizar cartão' : 'Erro ao cadastrar cartão'),
        error: true,
      );
    }
  }

  List<DropdownMenuItem<String>> _labelItems(
    Map<String, String> options,
    String current,
    String Function(String) label,
  ) {
    final keys = [...options.keys, if (!options.containsKey(current)) current];
    return [
      for (final key in keys) DropdownMenuItem(value: key, child: Text(label(key))),
    ];
  }

  List<DropdownMenuItem<int>> get _dayItems => [
        for (var d = 1; d <= 31; d++) DropdownMenuItem(value: d, child: Text('Dia $d')),
      ];

  @override
  Widget build(BuildContext context) {
    return LemeSheet(
      title: _isEdit ? 'Editar cartão' : 'Novo cartão',
      footer: LemePrimaryButton(
        label: _isEdit ? 'Salvar alterações' : 'Adicionar cartão',
        loading: _saving,
        onPressed: _submit,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LemeTextField(
              label: 'Nome do cartão',
              controller: _nameController,
              hint: 'Ex.: Nubank Ultravioleta',
              textCapitalization: TextCapitalization.words,
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Nome é obrigatório';
                return null;
              },
            ),
            const SizedBox(height: 18),
            LemeDropdownField<String>(
              label: 'Emissora',
              value: _issuer,
              items: _labelItems(cardIssuers, _issuer, issuerLabel),
              onChanged: (value) {
                if (value != null) setState(() => _issuer = value);
              },
            ),
            const SizedBox(height: 18),
            LemeDropdownField<String>(
              label: 'Bandeira',
              value: _brand,
              items: _labelItems(cardBrands, _brand, brandLabel),
              onChanged: (value) {
                if (value != null) setState(() => _brand = value);
              },
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: LemeTextField(
                    label: 'Final',
                    controller: _lastDigitsController,
                    hint: '0000',
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Obrigatório';
                      if (value.length != 4) return '4 dígitos';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: LemeTextField.money(
                    label: 'Limite disponível',
                    controller: _limitController,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Obrigatório';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LemeTextField(
              label: 'Nome do titular',
              controller: _holderController,
              hint: 'Como aparece no cartão',
              textCapitalization: TextCapitalization.words,
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Obrigatório';
                return null;
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: LemeDropdownField<int>(
                    label: 'Fechamento',
                    value: _closingDay,
                    items: _dayItems,
                    onChanged: (value) {
                      if (value != null) setState(() => _closingDay = value);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LemeDropdownField<int>(
                    label: 'Vencimento',
                    value: _dueDay,
                    items: _dayItems,
                    onChanged: (value) {
                      if (value != null) setState(() => _dueDay = value);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildColorPicker(),
            const SizedBox(height: 18),
            _buildIconPicker(),
          ],
        ),
      ),
    );
  }

  Widget _buildColorPicker() {
    final choices = {
      ...cardColorChoices,
      if (!cardColorChoices.containsKey(_color)) _color: 'Cor atual',
    };
    return Semantics(
      container: true,
      label: 'Cor do cartão',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Text('Cor', style: AppTextStyles.label)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final entry in choices.entries)
                Semantics(
                  button: true,
                  selected: entry.key == _color,
                  label: entry.value,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => setState(() => _color = entry.key),
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colorFromHex(entry.key),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: entry.key == _color
                                ? AppColors.marfim
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: entry.key == _color
                            ? const Icon(Icons.check_rounded,
                                color: AppColors.marfim, size: 18)
                            : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIconPicker() {
    return Semantics(
      container: true,
      label: 'Ícone do cartão',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Text('Ícone', style: AppTextStyles.label)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in cardIconChoices.entries)
                Semantics(
                  button: true,
                  selected: entry.key == _icon,
                  label: entry.value.$2,
                  excludeSemantics: true,
                  child: Material(
                    color: entry.key == _icon ? AppColors.marfim : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: entry.key == _icon
                          ? BorderSide.none
                          : BorderSide(color: LiquidGlass.adapt(AppColors.linha)),
                    ),
                    child: InkWell(
                      onTap: () => setState(() => _icon = entry.key),
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          entry.value.$1,
                          size: 20,
                          color: entry.key == _icon
                              ? AppColors.background
                              : AppColors.textoSuave,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
