import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/currency_input_formatter.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/asset.dart';
import '../../domain/entities/asset_type.dart';
import '../controllers/asset_controller.dart';

/// Cadastro ou edição de ativo. Fecha com `true` quando salva.
class AssetFormSheet extends StatefulWidget {
  final Asset? asset;

  const AssetFormSheet({super.key, this.asset});

  @override
  State<AssetFormSheet> createState() => _AssetFormSheetState();
}

class _AssetFormSheetState extends State<AssetFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _valueController = TextEditingController();
  final _investedController = TextEditingController();
  final _categoryController = TextEditingController();
  final _institutionController = TextEditingController();
  final _tickerController = TextEditingController();
  final _rateController = TextEditingController();
  final _notesController = TextEditingController();
  AssetType _type = AssetType.piggyBank;
  String _rateType = 'CDI';
  bool _saving = false;

  static const _rateTypes = [
    'CDI',
    'CDB',
    'PRÉ-FIXADO',
    'IPCA+',
    'POUPANÇA',
    'SELIC',
    'IGPM+',
    'OUTRO',
  ];

  bool get _isEdit => widget.asset != null;

  @override
  void initState() {
    super.initState();
    final a = widget.asset;
    if (a != null) {
      _nameController.text = a.name;
      _valueController.text = CurrencyInputFormatter.format(a.value);
      _investedController.text = CurrencyInputFormatter.format(a.investedValue);
      _categoryController.text = a.category;
      _institutionController.text = a.institution ?? '';
      _tickerController.text = a.ticker ?? '';
      _rateController.text =
          a.rate != null ? a.rate!.toStringAsFixed(2).replaceAll('.', ',') : '';
      _notesController.text = a.notes ?? '';
      _type = a.type;
      _rateType = a.rateType ?? 'CDI';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _valueController.dispose();
    _investedController.dispose();
    _categoryController.dispose();
    _institutionController.dispose();
    _tickerController.dispose();
    _rateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _optional(TextEditingController c) {
    final text = c.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);

    final controller = GetIt.instance<AssetController>();
    final value = CurrencyInputFormatter.parse(_valueController.text);
    final invested = CurrencyInputFormatter.parse(_investedController.text);
    final rateText = _rateController.text.trim();
    final rate = rateText.isNotEmpty
        ? double.tryParse(rateText.replaceAll(',', '.'))
        : null;
    final messenger = ScaffoldMessenger.of(context);

    final bool success;
    if (_isEdit) {
      success = await controller.updateAsset(
        id: widget.asset!.id,
        name: _nameController.text.trim(),
        type: _type.jsonValue,
        category: _categoryController.text.trim(),
        value: value,
        investedValue: invested,
        rate: rate,
        rateType: rate != null ? _rateType : null,
        institution: _optional(_institutionController),
        ticker: _optional(_tickerController),
        notes: _optional(_notesController),
      );
    } else {
      success = await controller.createAsset(
        name: _nameController.text.trim(),
        type: _type.jsonValue,
        category: _categoryController.text.trim(),
        value: value,
        investedValue: invested,
        rate: rate,
        rateType: rate != null ? _rateType : null,
        institution: _optional(_institutionController),
        ticker: _optional(_tickerController),
        notes: _optional(_notesController),
      );
    }

    if (!mounted) return;

    if (success) {
      Navigator.pop(context, true);
      showLemeSnackBarOn(messenger, _isEdit ? 'Ativo atualizado' : 'Ativo cadastrado');
    } else {
      setState(() => _saving = false);
      showLemeSnackBarOn(
        messenger,
        controller.errorMessage ??
            (_isEdit ? 'Erro ao atualizar ativo' : 'Erro ao cadastrar ativo'),
        error: true,
      );
    }
  }

  String? _required(String? value, String message) =>
      (value == null || value.trim().isEmpty) ? message : null;

  @override
  Widget build(BuildContext context) {
    final rateItems = [..._rateTypes, if (!_rateTypes.contains(_rateType)) _rateType];

    return LemeSheet(
      title: _isEdit ? 'Editar ativo' : 'Novo ativo',
      footer: LemePrimaryButton(
        label: _isEdit ? 'Salvar alterações' : 'Adicionar ativo',
        loading: _saving,
        onPressed: _submit,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LemeLabeledField(
              label: 'Tipo',
              child: LemeSegmented<AssetType>(
                selected: _type,
                onChanged: (value) => setState(() => _type = value),
                segments: [
                  for (final t in AssetType.values) LemeSegment(t, t.displayName),
                ],
              ),
            ),
            const SizedBox(height: 18),
            LemeTextField(
              label: 'Nome do ativo',
              controller: _nameController,
              hint: 'Ex.: Tesouro Selic 2029',
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => _required(v, 'Nome é obrigatório'),
            ),
            const SizedBox(height: 18),
            LemeTextField(
              label: 'Categoria',
              controller: _categoryController,
              hint: 'Ex.: Tesouro Direto',
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => _required(v, 'Categoria é obrigatória'),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: LemeTextField.money(
                    label: 'Valor atual',
                    controller: _valueController,
                    validator: (v) => _required(v, 'Obrigatório'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LemeTextField.money(
                    label: 'Investido',
                    controller: _investedController,
                    validator: (v) => _required(v, 'Obrigatório'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: LemeTextField(
                    label: 'Instituição',
                    controller: _institutionController,
                    hint: 'Opcional',
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: LemeTextField(
                    label: 'Ticker',
                    controller: _tickerController,
                    hint: 'Ex.: ITSA4',
                    textCapitalization: TextCapitalization.characters,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: LemeTextField(
                    label: 'Taxa',
                    controller: _rateController,
                    hint: '0,00',
                    suffixText: '%',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: LemeDropdownField<String>(
                    label: 'Indexador',
                    value: _rateType,
                    items: [
                      for (final t in rateItems) DropdownMenuItem(value: t, child: Text(t)),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _rateType = value);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LemeTextField(
              label: 'Notas',
              controller: _notesController,
              hint: 'Observações sobre o ativo',
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
          ],
        ),
      ),
    );
  }
}
