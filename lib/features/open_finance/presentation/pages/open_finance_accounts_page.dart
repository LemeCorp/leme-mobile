import 'package:flutter/material.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/open_finance_bank.dart';
import '../../domain/entities/open_finance_session.dart';
import '../controllers/open_finance_accounts_controller.dart';
import '../controllers/open_finance_webhook_controller.dart';
import '../widgets/add_open_finance_account_sheet.dart';
import '../widgets/open_finance_bank_card.dart';
import '../widgets/open_finance_overview_card.dart';
import '../widgets/open_finance_webhook_sheet.dart';

/// Bancos vinculados no Pluggy, cada um com as suas contas. Os bancos
/// adicionados ficam guardados na API e voltam sozinhos na próxima vez.
class OpenFinanceAccountsPage extends StatefulWidget {
  /// Login usado para entrar; o Client ID vem preenchido ao editar o login.
  final OpenFinanceSession session;

  const OpenFinanceAccountsPage({super.key, required this.session});

  @override
  State<OpenFinanceAccountsPage> createState() =>
      _OpenFinanceAccountsPageState();
}

class _OpenFinanceAccountsPageState extends State<OpenFinanceAccountsPage> {
  final _controller = injector<OpenFinanceAccountsController>();
  late OpenFinanceSession _session = widget.session;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _controller
      ..addListener(_onStatusChanged)
      ..load();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onStatusChanged)
      ..dispose();
    super.dispose();
  }

  void _onStatusChanged() {
    if (_controller.status == OpenFinanceAccountsStatus.sessionExpired) {
      _backToLogin();
    }
  }

  /// O Pluggy recusou o login guardado: fecha o que estiver aberto por cima
  /// (a sheet de adicionar, por exemplo) e volta para o Client ID e o Client
  /// Secret. Os bancos vinculados voltam quando entrar de novo.
  void _backToLogin() {
    if (_leaving || !mounted) return;
    _leaving = true;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    navigator
      ..popUntil((other) => other == route || other.isFirst)
      ..pushReplacementNamed(AppRoutes.openFinance);
    showLemeSnackBarOn(
      messenger,
      _controller.errorMessage ?? 'Entre de novo no Open Finance.',
      error: true,
    );
  }

  /// Abre o login preenchido por cima desta tela e recarrega os bancos: com
  /// outro Client ID, os bancos vinculados são outros.
  ///
  /// As rotas de `MaterialApp.routes` são `MaterialPageRoute<dynamic>`, então
  /// tipar o `pushNamed` quebra no cast; o tipo é conferido no resultado.
  Future<void> _editLogin() async {
    final result = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.openFinance,
      arguments: _session,
    );
    if (result is! OpenFinanceSession || !mounted) return;

    _session = result;
    showLemeSnackBar(context, 'Login atualizado');
    await _controller.load();
  }

  /// Token e URL do webhook do Pluggy. O controller vive só enquanto a sheet
  /// está aberta, e o token some da memória junto.
  Future<void> _openWebhookCredentials() async {
    final controller = injector<OpenFinanceWebhookController>();
    try {
      await showOpenFinanceWebhookSheet(context, controller);
    } finally {
      controller.dispose();
    }
  }

  void _openAddSheet() {
    showLemeSheet<bool>(
      context,
      builder: (_) => AddOpenFinanceAccountSheet(controller: _controller),
    );
  }

  /// Abre a página do banco; ela volta com `true` quando o usuário pede
  /// para remover o banco.
  Future<void> _openBank(OpenFinanceBank bank) async {
    final remove = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.openFinanceBank,
      arguments: bank,
    );
    if (remove != true || !mounted) return;

    final result = await _controller.removeItem(bank.itemId);
    if (!mounted) return;
    result.fold(
      (message) => showLemeSnackBar(context, message, error: true),
      (_) => showLemeSnackBar(context, '${bank.name} removido'),
    );
  }

  Future<void> _refresh() async {
    await _controller.load();
    if (!mounted || _controller.status != OpenFinanceAccountsStatus.error) {
      return;
    }
    showLemeSnackBar(context, _controller.errorMessage!, error: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Open Finance'),
        actions: [
          IconButton(
            tooltip: 'Credenciais do webhook',
            onPressed: _openWebhookCredentials,
            icon: const Icon(Icons.vpn_key_outlined),
          ),
          IconButton(
            tooltip: 'Editar login',
            onPressed: _editLogin,
            icon: const Icon(Icons.manage_accounts_outlined),
          ),
          IconButton(
            tooltip: 'Adicionar banco vinculado',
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
    final banks = _controller.banks;
    if (banks.isNotEmpty) return _buildList(banks);

    return switch (_controller.status) {
      OpenFinanceAccountsStatus.error => Center(
        child: SingleChildScrollView(
          child: LemeErrorState(
            message: _controller.errorMessage!,
            onRetry: _controller.load,
          ),
        ),
      ),
      OpenFinanceAccountsStatus.success => Center(
        child: SingleChildScrollView(
          child: LemeEmptyState(
            icon: Icons.account_balance_outlined,
            title: 'Nenhum banco vinculado por aqui',
            message:
                'Toque em + e cole o ID de um banco vinculado no Pluggy '
                'para ver as contas dele.',
            actionLabel: 'Adicionar banco',
            onAction: _openAddSheet,
          ),
        ),
      ),
      _ => const ShimmerLoading(
        child: SkeletonCardList(headerHeight: 150, itemHeight: 190),
      ),
    };
  }

  Widget _buildList(List<OpenFinanceBank> banks) {
    return LemeRefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          OpenFinanceOverviewCard(banks: banks),
          const SizedBox(height: 24),
          const LemeSectionHeader(title: 'Bancos vinculados'),
          const SizedBox(height: 10),
          for (final bank in banks) ...[
            LemeEntrance(
              key: ValueKey(bank.itemId),
              beginScale: 0.97,
              child: OpenFinanceBankCard(
                bank: bank,
                onTap: () => _openBank(bank),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
