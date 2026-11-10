import 'package:flutter/material.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../controllers/open_finance_accounts_controller.dart';

/// Pede o ID da conta e a adiciona à lista. Fecha com `true` quando a conta
/// entra na lista.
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
  final _accountIdController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _accountIdController.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final id = value?.trim() ?? '';
    if (id.isEmpty) return 'Informe o ID da conta';
    if (widget.controller.hasAccount(id)) return 'Essa conta já foi adicionada';
    return null;
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);

    await widget.controller.addAccount(_accountIdController.text);
    if (!mounted) return;

    final account = widget.controller.accounts.last;
    Navigator.pop(context, true);
    showLemeSnackBarOn(
      messenger,
      'Conta ${account.institutionName} adicionada',
    );
  }

  @override
  Widget build(BuildContext context) {
    return LemeSheet(
      title: 'Adicionar conta',
      footer: LemePrimaryButton(
        label: 'Adicionar conta',
        loading: _saving,
        onPressed: _submit,
      ),
      child: Form(
        key: _formKey,
        child: LemeTextField(
          label: 'ID da conta',
          controller: _accountIdController,
          hint: 'Digite o ID da conta',
          prefixIcon: Icons.account_balance_outlined,
          autofocus: true,
          readOnly: _saving,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          validator: _validate,
        ),
      ),
    );
  }
}
