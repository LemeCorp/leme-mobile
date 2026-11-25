import 'package:flutter/material.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/open_finance_bank.dart';
import '../controllers/open_finance_accounts_controller.dart';

/// Pede o ID de um banco vinculado (item do Pluggy) e o adiciona à lista,
/// com as contas dele. Fecha com `true` quando o banco entra na lista; num erro,
/// fica aberta com o motivo embaixo do campo.
class AddOpenFinanceAccountSheet extends StatefulWidget {
  final OpenFinanceAccountsController controller;

  const AddOpenFinanceAccountSheet({super.key, required this.controller});

  @override
  State<AddOpenFinanceAccountSheet> createState() =>
      _AddOpenFinanceAccountSheetState();
}

class _AddOpenFinanceAccountSheetState
    extends State<AddOpenFinanceAccountSheet> {
  final _formKey = GlobalKey<FormState>();
  final _itemIdController = TextEditingController();
  bool _saving = false;
  String? _requestError;

  @override
  void dispose() {
    _itemIdController.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    if (_requestError != null) return _requestError;
    final input = value ?? '';
    if (OpenFinanceAccountsController.normalizeItemId(input).isEmpty) {
      return 'Informe o ID do banco vinculado';
    }
    if (widget.controller.hasItem(input)) return 'Esse banco já está na lista';
    return null;
  }

  static String _addedMessage(OpenFinanceBank bank) => bank.accounts.length == 1
      ? '${bank.name} adicionado com 1 conta'
      : '${bank.name} adicionado com ${bank.accounts.length} contas';

  Future<void> _submit() async {
    if (_saving) return;
    _requestError = null;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);

    final result = await widget.controller.addItem(_itemIdController.text);
    if (!mounted) return;

    result.fold(
      (message) {
        setState(() {
          _saving = false;
          _requestError = message;
        });
        _formKey.currentState?.validate();
      },
      (bank) {
        Navigator.pop(context, true);
        showLemeSnackBarOn(messenger, _addedMessage(bank));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LemeSheet(
      title: 'Adicionar banco vinculado',
      footer: LemePrimaryButton(
        label: 'Adicionar banco',
        loading: _saving,
        onPressed: _submit,
      ),
      child: Form(
        key: _formKey,
        child: LemeTextField(
          label: 'ID do banco vinculado',
          controller: _itemIdController,
          hint: 'Cole o itemId do Pluggy',
          helper: 'Fica no Pluggy, em cada banco conectado.',
          prefixIcon: Icons.account_balance_outlined,
          autofocus: true,
          readOnly: _saving,
          textInputAction: TextInputAction.done,
          onChanged: (_) => _requestError = null,
          onSubmitted: (_) => _submit(),
          validator: _validate,
        ),
      ),
    );
  }
}
