import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/currency_input_formatter.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/loan.dart';
import '../controllers/loans_controller.dart';

/// Cadastro ou edição de empréstimo. Fecha com `true` quando salva.
class LoanFormSheet extends StatefulWidget {
  final Loan? loan;

  const LoanFormSheet({super.key, this.loan});

  @override
  State<LoanFormSheet> createState() => _LoanFormSheetState();
}

class _LoanFormSheetState extends State<LoanFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descriptionController;
  late final TextEditingController _totalValueController;
  late final TextEditingController _installmentsController;
  late final TextEditingController _interestRateController;
  late DateTime _startDate;
  bool _saving = false;

  bool get _isEdit => widget.loan != null;

  @override
  void initState() {
    super.initState();
    final loan = widget.loan;
    _descriptionController = TextEditingController(text: loan?.description ?? '');
    _totalValueController = TextEditingController(
      text: loan == null ? '' : CurrencyInputFormatter.format(loan.totalValue),
    );
    _installmentsController = TextEditingController(
      text: loan == null ? '' : loan.totalInstallments.toString(),
    );
    _interestRateController = TextEditingController(
      text: loan == null ? '0' : loan.monthlyInterestRate.toStringAsFixed(2),
    );
    _startDate = loan?.startDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _totalValueController.dispose();
    _installmentsController.dispose();
    _interestRateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Data de início',
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final controller = GetIt.instance<LoansController>();
    final totalValue = CurrencyInputFormatter.parse(_totalValueController.text);
    final totalInstallments = int.parse(_installmentsController.text);
    final interestRate = double.tryParse(_interestRateController.text) ?? 0;
    final messenger = ScaffoldMessenger.of(context);

    final String? error;
    if (_isEdit) {
      error = await controller.updateLoan(
        id: widget.loan!.id,
        description: _descriptionController.text.trim(),
        totalValue: totalValue,
        totalInstallments: totalInstallments,
        monthlyInterestRate: interestRate,
        startDate: _startDate,
      );
    } else {
      error = await controller.createLoan(
        description: _descriptionController.text.trim(),
        totalValue: totalValue,
        totalInstallments: totalInstallments,
        startDate: _startDate,
        monthlyInterestRate: interestRate,
      );
    }

    if (!mounted) return;

    if (error != null) {
      setState(() => _saving = false);
      showLemeSnackBarOn(messenger, error, error: true);
    } else {
      Navigator.pop(context, true);
      showLemeSnackBarOn(
        messenger,
        _isEdit ? 'Empréstimo atualizado' : 'Empréstimo cadastrado',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LemeSheet(
      title: _isEdit ? 'Editar empréstimo' : 'Novo empréstimo',
      footer: LemePrimaryButton(
        label: _isEdit ? 'Salvar alterações' : 'Adicionar empréstimo',
        loading: _saving,
        onPressed: _submit,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LemeAmountField(
              label: 'Valor total',
              controller: _totalValueController,
              autofocus: !_isEdit,
              validator: (v) =>
                  CurrencyInputFormatter.parse(v ?? '') <= 0 ? 'Informe o valor' : null,
            ),
            const SizedBox(height: 18),
            LemeTextField(
              label: 'Descrição',
              controller: _descriptionController,
              hint: 'Ex.: Empréstimo pessoal',
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Descrição é obrigatória' : null,
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: LemeTextField(
                    label: 'Parcelas',
                    controller: _installmentsController,
                    hint: '12',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Obrigatório';
                      final n = int.tryParse(v);
                      return (n == null || n < 1) ? 'Inválido' : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LemeTextField(
                    label: 'Juros ao mês',
                    controller: _interestRateController,
                    hint: '0',
                    suffixText: '%',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LemeDateField(
              label: 'Data de início',
              text: formatRelativeDate(_startDate),
              onTap: _selectDate,
            ),
          ],
        ),
      ),
    );
  }
}
