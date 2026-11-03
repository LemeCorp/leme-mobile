import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/currency_input_formatter.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/asset.dart';
import '../../domain/entities/asset_type.dart';
import '../../domain/entities/rate_type.dart';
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
  RateType _rateType = RateType.poupanca;
  String _product = _fixedIncomeProducts.first;
  DateTime? _dueDate;
  bool _saving = false;

  static const _fixedIncomeProducts = [
    'CDB',
    'LCI',
    'LCA',
    'Tesouro Direto',
    'LC',
    'Debênture',
    'CRI',
    'CRA',
    'Outro',
  ];

  bool get _isEdit => widget.asset != null;

  /// Indexadores que fazem sentido para cada tipo. Renda variável não tem taxa.
  static List<RateType> _rateTypesFor(AssetType type) {
    switch (type) {
      case AssetType.piggyBank:
        return const [RateType.poupanca, RateType.cdi];
      case AssetType.fixedIncome:
        return const [
          RateType.cdi,
          RateType.prefixado,
          RateType.ipca,
          RateType.selic,
          RateType.igpm,
          RateType.monthly,
        ];
      case AssetType.variableIncome:
        return const [];
    }
  }

  bool get _hasRate => _rateTypesFor(_type).isNotEmpty;
  bool get _needsRateValue => _hasRate && _rateType.requiresRate;
  bool get _isFixedIncome => _type == AssetType.fixedIncome;
  bool get _isVariableIncome => _type == AssetType.variableIncome;

  void _onTypeChanged(AssetType type) {
    setState(() {
      _type = type;
      final allowed = _rateTypesFor(type);
      if (allowed.isNotEmpty && !allowed.contains(_rateType)) _rateType = allowed.first;
    });
  }

  Future<void> _selectDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 50),
      helpText: 'Vencimento',
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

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
      final allowed = _rateTypesFor(a.type);
      final index = a.rateIndex;
      if (allowed.isNotEmpty) {
        _rateType = index != null && allowed.contains(index) ? index : allowed.first;
      }
      if (a.type == AssetType.fixedIncome && _fixedIncomeProducts.contains(a.category)) {
        _product = a.category;
      }
      _dueDate = a.dueDate != null ? DateTime.tryParse(a.dueDate!)?.toLocal() : null;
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
    final rate = _needsRateValue && rateText.isNotEmpty
        ? double.tryParse(rateText.replaceAll(',', '.'))
        : null;
    final rateType = _hasRate ? _rateType.jsonValue : null;
    final category = _isFixedIncome ? _product : _categoryController.text.trim();
    // Meio-dia UTC para o dia não mudar com o fuso.
    final dueDate = _isFixedIncome && _dueDate != null
        ? DateTime.utc(_dueDate!.year, _dueDate!.month, _dueDate!.day, 12).toIso8601String()
        : null;
    final ticker = _isVariableIncome ? _optional(_tickerController) : null;
    final messenger = ScaffoldMessenger.of(context);

    final bool success;
    if (_isEdit) {
      success = await controller.updateAsset(
        id: widget.asset!.id,
        name: _nameController.text.trim(),
        type: _type.jsonValue,
        category: category,
        value: value,
        investedValue: invested,
        rate: rate,
        rateType: rateType,
        institution: _optional(_institutionController),
        dueDate: dueDate,
        ticker: ticker,
        notes: _optional(_notesController),
      );
    } else {
      success = await controller.createAsset(
        name: _nameController.text.trim(),
        type: _type.jsonValue,
        category: category,
        value: value,
        investedValue: invested,
        rate: rate,
        rateType: rateType,
        institution: _optional(_institutionController),
        dueDate: dueDate,
        ticker: ticker,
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

  String? _validateRate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Informe a taxa';
    final rate = double.tryParse(text.replaceAll(',', '.'));
    if (rate == null || rate <= 0) return 'Taxa inválida';
    return null;
  }

  String? get _rateHelper {
    switch (_rateType) {
      case RateType.cdi:
        return 'Ex.: 110 para um CDB que paga 110% do CDI';
      case RateType.ipca:
        return 'Ex.: 6 para IPCA + 6% ao ano';
      case RateType.igpm:
        return 'Ex.: 5 para IGP-M + 5% ao ano';
      case RateType.selic:
        return 'Tesouro Selic costuma ser 100';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rateTypes = _rateTypesFor(_type);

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
                onChanged: _onTypeChanged,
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
            if (_isFixedIncome)
              LemeDropdownField<String>(
                label: 'Produto',
                value: _product,
                items: [
                  for (final p in _fixedIncomeProducts) DropdownMenuItem(value: p, child: Text(p)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _product = value);
                },
              )
            else
              LemeTextField(
                label: 'Categoria',
                controller: _categoryController,
                hint: _isVariableIncome ? 'Ex.: Ações, FIIs' : 'Ex.: Caixinha, Poupança',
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
                if (_isVariableIncome) ...[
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
              ],
            ),
            const SizedBox(height: 18),
            if (rateTypes.isNotEmpty) ...[
              LemeDropdownField<RateType>(
                key: ValueKey(_type),
                label: 'Rentabilidade',
                value: _rateType,
                items: [
                  for (final t in rateTypes) DropdownMenuItem(value: t, child: Text(t.displayName)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _rateType = value);
                },
              ),
              const SizedBox(height: 18),
            ],
            if (_needsRateValue) ...[
              LemeTextField(
                key: ValueKey(_rateType),
                label: _rateType.rateLabel,
                controller: _rateController,
                hint: _rateType.rateHint,
                suffixText: _rateType.rateSuffix,
                helper: _rateHelper,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: _validateRate,
              ),
              const SizedBox(height: 18),
            ],
            if (_rateType == RateType.poupanca && _hasRate) ...[
              const Text(
                'Rende 0,5% ao mês quando a Selic está acima de 8,5% ao ano; '
                'abaixo disso, 70% da Selic.',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 18),
            ],
            if (_isFixedIncome) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: LemeDateField(
                      label: 'Vencimento',
                      text: _dueDate != null ? formatDate(_dueDate!) : 'Sem vencimento',
                      helper: 'A projeção para no vencimento',
                      onTap: _selectDueDate,
                    ),
                  ),
                  if (_dueDate != null)
                    IconButton(
                      tooltip: 'Remover vencimento',
                      onPressed: () => setState(() => _dueDate = null),
                      icon: const Icon(Icons.close_rounded, color: AppColors.cinza, size: 20),
                    ),
                ],
              ),
              const SizedBox(height: 18),
            ],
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
