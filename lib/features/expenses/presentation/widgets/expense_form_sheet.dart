import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/formatters/currency_input_formatter.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../assistant/domain/entities/assistant_draft.dart';
import '../../../cards/domain/entities/card.dart';
import '../../../cards/domain/usecases/get_cards_usecase.dart';
import '../../../fixed_expenses/domain/entities/fixed_expense.dart';
import '../../../fixed_expenses/presentation/controllers/fixed_expenses_controller.dart';
import '../../../home/domain/entities/expense.dart';
import '../../../home/presentation/controllers/home_controller.dart';
import '../controllers/expense_controller.dart';

/// Formulário de despesa: cria uma despesa avulsa, cria uma despesa fixa
/// (interruptor "Despesa fixa") ou edita uma despesa avulsa ([expense]) ou
/// fixa ([fixedExpense]) existente. Fecha com `true` quando salva.
///
/// Com [draft] (a proposta do Timão Agente) o formulário só revisa: abre
/// preenchido e, em vez de gravar, fecha devolvendo o [AssistantDraft] com as
/// correções; quem grava é a confirmação do Timão.
class ExpenseFormSheet extends StatefulWidget {
  final Expense? expense;
  final FixedExpense? fixedExpense;
  final bool initialFixed;
  final AssistantDraft? draft;

  const ExpenseFormSheet({
    super.key,
    this.expense,
    this.fixedExpense,
    this.initialFixed = false,
    this.draft,
  });

  @override
  State<ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends State<ExpenseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _valueController = TextEditingController();
  final _installmentsController = TextEditingController(text: '1');
  String _category = 'FOOD';
  String _paymentMethod = 'PIX';
  DateTime _date = DateTime.now();
  late bool _fixed;
  bool _saving = false;
  late bool _loadingExpense;

  List<CreditCard> _cards = [];
  String? _cardId;
  bool _cardsLoading = false;

  bool get _isDraft => widget.draft != null;
  bool get _isEditFixed => widget.fixedExpense != null;
  bool get _isEdit => widget.expense != null || _isEditFixed;
  bool get _isCredit => _paymentMethod == 'CREDIT_CARD';

  @override
  void initState() {
    super.initState();
    _fixed = widget.initialFixed || _isEditFixed;
    _loadingExpense = widget.expense != null;
    if (widget.expense != null) {
      _loadExpense();
    } else {
      if (_isEditFixed) _fillFixedExpense(widget.fixedExpense!);
      if (_isDraft) _fillDraft(widget.draft!);
      _loadCards();
    }
  }

  void _fillDraft(AssistantDraft draft) {
    _descriptionController.text = draft.description ?? '';
    final value = draft.value;
    if (value != null && value > 0) {
      _valueController.text = CurrencyInputFormatter.format(value);
    }
    _category = draft.category ?? _category;
    _paymentMethod = draft.paymentMethod ?? _paymentMethod;
    _cardId = draft.cardId;
    _installmentsController.text = (draft.installments ?? 1).toString();
    final date = draft.date;
    _date = (date == null ? null : parseApiDate(date)) ?? _date;
  }

  void _fillFixedExpense(FixedExpense expense) {
    _descriptionController.text = expense.description;
    _valueController.text = CurrencyInputFormatter.format(expense.value);
    _category = expense.category;
    _paymentMethod = expense.paymentMethod;
    _cardId = expense.cardId;
    _date = _nextDateWithDay(expense.dueDay);
  }

  /// Próxima data (a partir deste mês) que tem o dia [day], para o vencimento
  /// 31 não virar 30 ao salvar sem mexer na data.
  static DateTime _nextDateWithDay(int day) {
    final now = DateTime.now();
    for (var i = 0; i < 12; i++) {
      final date = DateTime(now.year, now.month + i, day);
      if (date.day == day) return date;
    }
    return now;
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _valueController.dispose();
    _installmentsController.dispose();
    super.dispose();
  }

  // A listagem do mês devolve compras parceladas com o valor da parcela e a
  // descrição "X - parcela N/M", então o formulário é preenchido com o
  // registro original para não sobrescrever o valor total.
  Future<void> _loadExpense() async {
    final controller = GetIt.instance<HomeController>();
    final expense = await controller.getExpenseById(widget.expense!.id);

    if (!mounted) return;

    if (expense == null) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      showLemeSnackBarOn(messenger, 'Erro ao carregar despesa', error: true);
      return;
    }

    setState(() {
      _descriptionController.text = expense.description;
      _valueController.text = CurrencyInputFormatter.format(expense.value);
      _category = expense.category;
      _paymentMethod = expense.paymentMethod;
      _cardId = expense.cardId;
      _installmentsController.text = (expense.installments ?? 1).toString();
      _date = parseApiDate(expense.date) ?? DateTime.now();
      _loadingExpense = false;
    });
    await _loadCards();
  }

  Future<void> _loadCards() async {
    setState(() => _cardsLoading = true);
    try {
      final result = await GetIt.instance<GetCardsUseCase>().execute();
      result.fold((_) {}, (cards) {
        if (!mounted) return;
        setState(() {
          _cards = cards.where((c) => c.ativo || c.id == _cardId).toList();
          if (!_cards.any((c) => c.id == _cardId)) {
            _cardId = _isEdit || _cards.isEmpty ? null : _cards.first.id;
          }
        });
      });
    } catch (_) {}
    if (mounted) setState(() => _cardsLoading = false);
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    // A API aceita lançar até 366 dias à frente; o formulário só chega a hoje,
    // mas a proposta do Timão pode vir com uma data futura.
    final lastDate = _fixed
        ? DateTime(now.year + 1, 12, 31)
        : _isDraft
        ? now.add(const Duration(days: 366))
        : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(lastDate) ? lastDate : _date,
      firstDate: DateTime(2020),
      lastDate: lastDate,
      helpText: _fixed ? 'Dia do vencimento' : 'Data da despesa',
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _onFixedChanged(bool value) {
    setState(() {
      _fixed = value;
      final now = DateTime.now();
      if (!value && _date.isAfter(now)) _date = now;
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_isCredit && _cardId == null) {
      showLemeSnackBar(context, 'Selecione um cartão de crédito', error: true);
      return;
    }

    final value = CurrencyInputFormatter.parse(_valueController.text);
    final description = _descriptionController.text.trim();
    final cardId = _isCredit ? _cardId : null;

    if (_isDraft) {
      Navigator.pop(
        context,
        AssistantDraft(
          description: description,
          value: value,
          category: _category,
          paymentMethod: _paymentMethod,
          cardId: cardId,
          installments: _isCredit
              ? int.tryParse(_installmentsController.text) ?? 1
              : null,
          date: _date.toIso8601String().split('T').first,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);

    String? error;
    String success;

    if (_isEditFixed) {
      final controller = GetIt.instance<FixedExpensesController>();
      final ok = await controller.updateFixedExpense(
        id: widget.fixedExpense!.id,
        description: description,
        value: value,
        category: _category,
        paymentMethod: _paymentMethod,
        dueDay: _date.day,
        cardId: cardId,
      );
      error = ok
          ? null
          : controller.errorMessage ?? 'Erro ao atualizar despesa fixa';
      success = 'Despesa fixa atualizada';
    } else if (_isEdit) {
      final ok = await GetIt.instance<HomeController>().updateExpense(
        id: widget.expense!.id,
        description: description,
        value: value,
        category: _category,
        paymentMethod: _paymentMethod,
        date: _date,
        cardId: cardId,
        // A API ignora `installments: null` no update; enviar 1 garante que uma
        // compra que deixou de ser no crédito não continue parcelada.
        installments: _isCredit
            ? int.tryParse(_installmentsController.text)
            : 1,
      );
      error = ok ? null : 'Erro ao atualizar despesa';
      success = 'Despesa atualizada';
    } else if (_fixed) {
      final controller = GetIt.instance<FixedExpensesController>();
      await controller.createFixedExpense(
        description: description,
        value: value,
        category: _category,
        paymentMethod: _paymentMethod,
        dueDay: _date.day,
        cardId: cardId,
      );
      error = controller.status == FixedExpensesStatus.error
          ? controller.errorMessage ?? 'Erro ao cadastrar despesa fixa'
          : null;
      success = 'Despesa fixa cadastrada';
    } else {
      final controller = GetIt.instance<ExpenseController>();
      await controller.createExpense(
        description: description,
        value: value,
        category: _category,
        paymentMethod: _paymentMethod,
        date: _date,
        cardId: cardId,
        installments: _isCredit
            ? int.tryParse(_installmentsController.text)
            : null,
      );
      error = controller.status == ExpenseStatus.error
          ? controller.errorMessage ?? 'Erro ao cadastrar despesa'
          : null;
      success = 'Despesa cadastrada';
    }

    if (!mounted) return;

    if (error == null) {
      Navigator.pop(context, true);
      showLemeSnackBarOn(messenger, success);
    } else {
      setState(() => _saving = false);
      showLemeSnackBarOn(messenger, error, error: true);
    }
  }

  String get _title {
    if (_isDraft) return 'Revisar despesa';
    if (_isEditFixed) return 'Editar despesa fixa';
    if (_isEdit) return 'Editar despesa';
    return _fixed ? 'Nova despesa fixa' : 'Nova despesa';
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingExpense) {
      return LemeSheet(
        title: _title,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: LemeLoader()),
        ),
      );
    }

    return LemeSheet(
      title: _title,
      footer: LemePrimaryButton(
        label: _isDraft
            ? 'Usar estes dados'
            : _isEdit
            ? 'Salvar alterações'
            : _fixed
            ? 'Adicionar despesa fixa'
            : 'Adicionar despesa',
        loading: _saving,
        onPressed: _submit,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LemeAmountField(
              label: 'Valor',
              controller: _valueController,
              autofocus: !_isEdit,
              validator: (value) {
                if (CurrencyInputFormatter.parse(value ?? '') <= 0) {
                  return 'Informe o valor';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            LemeTextField(
              label: 'Descrição',
              controller: _descriptionController,
              hint: _fixed ? 'Ex.: Aluguel' : 'Ex.: Padaria',
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Descrição é obrigatória';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            LemeChipGroup(
              label: 'Categoria',
              chips: [
                for (final category in expenseCategories)
                  LemeChoiceChip(
                    label: category.label,
                    selected: category.value == _category,
                    onTap: () => setState(() => _category = category.value),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            LemeLabeledField(
              label: 'Forma de pagamento',
              child: LemeSegmented<String>(
                scrollable: true,
                selected: _paymentMethod,
                onChanged: (value) => setState(() {
                  _paymentMethod = value;
                  if (value != 'CREDIT_CARD') {
                    _installmentsController.text = '1';
                  }
                }),
                segments: [
                  for (final method in paymentMethods)
                    LemeSegment(method.value, method.label),
                ],
              ),
            ),
            if (_isCredit) ...[
              const SizedBox(height: 18),
              _buildCardSelector(),
              if (!_fixed) ...[
                const SizedBox(height: 18),
                LemeTextField(
                  label: 'Parcelas',
                  controller: _installmentsController,
                  hint: '1',
                  helper: 'De 1 a 48 vezes',
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  validator: (value) {
                    final n = int.tryParse(value ?? '');
                    if (n == null || n < 1 || n > 48) {
                      return 'Parcelas deve ser entre 1 e 48';
                    }
                    return null;
                  },
                ),
              ],
            ],
            const SizedBox(height: 18),
            LemeDateField(
              label: _fixed ? 'Vencimento' : 'Data',
              text: _fixed
                  ? 'Todo dia ${_date.day}'
                  : formatRelativeDate(_date),
              onTap: _selectDate,
            ),
            if (!_isEdit && !_isDraft) ...[
              const SizedBox(height: 18),
              LemeSwitchRow(
                title: 'Despesa fixa',
                subtitle: 'Repetir todo mês nesta data',
                value: _fixed,
                onChanged: _onFixedChanged,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCardSelector() {
    if (_cardsLoading) {
      return const LemeLabeledField(
        label: 'Cartão de crédito',
        child: SizedBox(
          height: 52,
          child: Align(
            alignment: Alignment.centerLeft,
            child: LemeLoader(size: 22),
          ),
        ),
      );
    }

    if (_cards.isEmpty) {
      return LemeLabeledField(
        label: 'Cartão de crédito',
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: LiquidGlass.adapt(AppColors.background),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: LiquidGlass.adapt(AppColors.linha)),
          ),
          child: const Text(
            'Nenhum cartão ativo. Cadastre um na aba Cartões.',
            style: TextStyle(color: AppColors.cinza, fontSize: 14),
          ),
        ),
      );
    }

    return LemeDropdownField<String>(
      label: 'Cartão de crédito',
      value: _cardId,
      hint: 'Selecione um cartão',
      onChanged: (value) => setState(() => _cardId = value),
      items: [
        for (final card in _cards)
          DropdownMenuItem(
            value: card.id,
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 16,
                  decoration: BoxDecoration(
                    color: colorFromHex(card.cor),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${card.nome} •••• ${card.finalNumero}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
