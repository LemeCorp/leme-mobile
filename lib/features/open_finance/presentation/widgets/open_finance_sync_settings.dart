import 'package:flutter/material.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../domain/entities/open_finance_account.dart';
import '../../domain/entities/open_finance_sync.dart';
import '../controllers/open_finance_sync_controller.dart';
import 'open_finance_style.dart';

/// "Configurações" de uma conta: sincronizar os gastos do mês com a lista
/// de despesas do Leme. A escolha fica guardada no aparelho.
class OpenFinanceSyncSettingsSection extends StatefulWidget {
  final OpenFinanceAccount account;

  const OpenFinanceSyncSettingsSection({super.key, required this.account});

  @override
  State<OpenFinanceSyncSettingsSection> createState() =>
      _OpenFinanceSyncSettingsSectionState();
}

class _OpenFinanceSyncSettingsSectionState
    extends State<OpenFinanceSyncSettingsSection> {
  final _controller = injector<OpenFinanceSyncController>();

  @override
  void initState() {
    super.initState();
    _controller.load(widget.account.id);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggle(bool enabled) async {
    final outcome = await _controller.setEnabled(enabled);
    if (!mounted) return;
    if (outcome == null) {
      showLemeSnackBar(
        context,
        'Sincronização desligada. Os gastos que já entraram continuam.',
      );
      return;
    }
    _report(outcome);
  }

  Future<void> _syncNow() async {
    final outcome = await _controller.syncNow();
    if (mounted) _report(outcome);
  }

  void _report(OpenFinanceAccountSync outcome) {
    if (outcome.failed) {
      showLemeSnackBar(context, outcome.error!, error: true);
      return;
    }
    if (outcome.synced == 0) {
      showLemeSnackBar(context, _nothingNew(outcome));
      return;
    }
    final synced = outcome.synced == 1
        ? '1 gasto sincronizado'
        : '${outcome.synced} gastos sincronizados';
    final changed = switch (outcome.imported) {
      0 => 'nenhum novo',
      1 => '1 novo ou atualizado',
      final count => '$count novos ou atualizados',
    };
    showLemeSnackBar(context, '$synced · $changed');
  }

  /// Diz o período buscado e o que o Pluggy devolveu, para dar para
  /// conferir por que nada entrou.
  static String _nothingNew(OpenFinanceAccountSync outcome) {
    final from = outcome.from;
    final to = outcome.to;
    if (from == null || to == null) return 'Nenhum gasto novo';
    final found = switch (outcome.found) {
      0 => 'nenhuma transação no Pluggy',
      1 => '1 transação no Pluggy',
      final count => '$count transações no Pluggy',
    };
    return 'Nenhum gasto novo de ${formatDayMonth(from)} a '
        '${formatDayMonth(to)} · $found';
  }

  String get _description => widget.account.isCreditCard
      ? 'A fatura do mês do cartão (a que fecha neste mês) vira despesas '
            'no Leme: cada compra e cada parcela cobrada nela, no cartão em '
            'que foi feita (o físico, os virtuais e os adicionais entram na '
            'página de cartões). O que é do fim do mês anterior entra no '
            'dia 1.'
      : 'Pix, boleto e débito, do fechamento deste mês ao do próximo, viram '
            'despesas no Leme. Pagamento de fatura e transferências entre '
            'suas contas ficam de fora.';

  static String _lastSync(OpenFinanceSyncSettings settings) {
    final at = settings.lastSyncAt;
    if (at == null) return 'Ainda não sincronizou';
    final imported = switch (settings.lastImported ?? 0) {
      0 => 'nenhum novo',
      1 => '1 novo',
      final count => '$count novos',
    };
    return '${formatOpenFinanceDateTime(at)} · $imported';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final settings = _controller.settings;
        final busy = _controller.status != OpenFinanceSyncStatus.idle;
        final cardName = settings.cardName;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            const LemeSectionHeader(title: 'Configurações'),
            const SizedBox(height: 10),
            LemeGroup(
              children: [
                LemeSwitchRow(
                  title: 'Sincronizar gastos do mês',
                  subtitle: _description,
                  icon: Icons.sync_rounded,
                  value: settings.enabled,
                  onChanged: busy ? null : _toggle,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                if (settings.enabled) ...[
                  _SettingRow(
                    label: 'Última sincronização',
                    value: _lastSync(settings),
                  ),
                  if (settings.periodFrom case final from?)
                    if (settings.periodTo case final to?)
                      _SettingRow(
                        label: 'Período',
                        value:
                            '${formatDayMonth(from)} a ${formatDayMonth(to)}',
                      ),
                  if (widget.account.isCreditCard &&
                      settings.linkedCards.isNotEmpty)
                    _SettingRow(
                      label: settings.linkedCards.length == 1
                          ? 'Cartão no Leme'
                          : 'Cartões no Leme',
                      value: settings.linkedCards.join('\n'),
                    )
                  else if (widget.account.isCreditCard && cardName != null)
                    _SettingRow(
                      label: 'Cartão no Leme',
                      value: widget.account.lastDigits.isEmpty
                          ? cardName
                          : '$cardName •••• ${widget.account.lastDigits}',
                    ),
                  LemeListTile(
                    icon: Icons.refresh_rounded,
                    title: _controller.isSyncing
                        ? 'Sincronizando…'
                        : 'Sincronizar agora',
                    showChevron: false,
                    trailing: _controller.isSyncing
                        ? const LemeLoader(size: 20)
                        : null,
                    onTap: busy ? null : _syncNow,
                  ),
                ],
              ],
            ),
            if (_controller.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _controller.errorMessage!,
                style: AppTextStyles.caption.copyWith(color: AppColors.error),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _SettingRow extends StatelessWidget {
  final String label;
  final String value;

  const _SettingRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text(label, style: AppTextStyles.label)),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTextStyles.rowValue.copyWith(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
