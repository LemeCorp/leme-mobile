import 'package:flutter/material.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/open_finance_credentials.dart';
import '../controllers/open_finance_accounts_controller.dart';
import '../widgets/add_open_finance_account_sheet.dart';
import '../widgets/open_finance_account_card.dart';

class OpenFinanceAccountsPage extends StatefulWidget {
  /// Login usado para entrar; vem preenchido ao editar o login.
  final OpenFinanceCredentials credentials;

  const OpenFinanceAccountsPage({super.key, required this.credentials});

  @override
  State<OpenFinanceAccountsPage> createState() =>
      _OpenFinanceAccountsPageState();
}

class _OpenFinanceAccountsPageState extends State<OpenFinanceAccountsPage> {
  final _controller = OpenFinanceAccountsController();
  late OpenFinanceCredentials _credentials = widget.credentials;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Abre o login preenchido por cima desta tela, então as contas já
  /// adicionadas continuam aqui quando ele fecha.
  ///
  /// As rotas de `MaterialApp.routes` são `MaterialPageRoute<dynamic>`, então
  /// tipar o `pushNamed` quebra no cast; o tipo é conferido no resultado.
  Future<void> _editLogin() async {
    final result = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.openFinance,
      arguments: _credentials,
    );
    if (result is! OpenFinanceCredentials || !mounted) return;

    _credentials = result;
    showLemeSnackBar(context, 'Login atualizado');
  }

  void _openAddSheet() {
    showLemeSheet<bool>(
      context,
      builder: (_) => AddOpenFinanceAccountSheet(controller: _controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contas'),
        actions: [
          IconButton(
            tooltip: 'Editar login',
            onPressed: _editLogin,
            icon: const Icon(Icons.manage_accounts_outlined),
          ),
          IconButton(
            tooltip: 'Adicionar conta',
            onPressed: _openAddSheet,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final accounts = _controller.accounts;

    if (accounts.isEmpty) {
      return const Center(
        child: SingleChildScrollView(
          child: LemeEmptyState(
            icon: Icons.account_balance_outlined,
            title: 'Nenhuma conta por aqui',
            message:
                'Toque em + e informe o ID de uma conta para ver o saldo e os dados dela.',
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      itemCount: accounts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, index) => OpenFinanceAccountCard(
        key: ValueKey(accounts[index].id),
        account: accounts[index],
      ),
    );
  }
}
