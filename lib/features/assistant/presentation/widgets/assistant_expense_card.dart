import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import 'assistant_view_models.dart';

/// Cartão de confirmação de uma despesa proposta pelo Timão.
///
/// Nada é salvo sem o toque em **Confirmar**. Estados: pendente (com os botões),
/// registrada, cancelada e expirada (resumo compacto, sem botões). Com
/// `missingFields` não vazio não há Confirmar: só Editar e Cancelar.
///
/// Os botões respondem pelos callbacks; um callback nulo esconde o botão
/// (Editar e Cancelar) ou desliga o Confirmar.
class AssistantExpenseCard extends StatelessWidget {
  final AssistantProposalView proposal;
  final VoidCallback? onConfirm;
  final VoidCallback? onEdit;
  final VoidCallback? onCancel;

  const AssistantExpenseCard({
    super.key,
    required this.proposal,
    this.onConfirm,
    this.onEdit,
    this.onCancel,
  });

  bool _missing(String field) => proposal.missingFields.contains(field);

  @override
  Widget build(BuildContext context) {
    final header = _headerOf(proposal);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LemeCard(
        color: AppColors.elevado,
        radius: 18,
        padding: const EdgeInsets.all(16),
        border: BorderSide(color: header.accent.withValues(alpha: 0.35)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(data: header),
            const SizedBox(height: 14),
            if (proposal.isPending) ..._pendingBody() else _finishedBody(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- pendente

  List<Widget> _pendingBody() {
    final draft = proposal.draft;
    final isCredit = draft.paymentMethod == 'CREDIT_CARD';

    return [
      _AmountBlock(
        value: draft.value,
        description: draft.description,
        valueMissing: _missing('value'),
        descriptionMissing: _missing('description'),
      ),
      const SizedBox(height: 12),
      const Divider(height: 1),
      _DetailRow(
        icon: draft.category == null
            ? Icons.category_outlined
            : categoryOption(draft.category!).icon,
        label: 'Categoria',
        value: draft.category == null
            ? null
            : categoryOption(draft.category!).label,
        missing: _missing('category'),
      ),
      _DetailRow(
        icon: Icons.event_outlined,
        label: 'Data',
        value: _dateLabel(draft.date),
        missing: _missing('date'),
      ),
      _DetailRow(
        icon: draft.paymentMethod == null
            ? Icons.account_balance_wallet_outlined
            : paymentOption(draft.paymentMethod!).icon,
        label: 'Pagamento',
        value: draft.paymentMethod == null
            ? null
            : paymentOption(draft.paymentMethod!).label,
        missing: _missing('paymentMethod'),
      ),
      if (isCredit || draft.cardLabel != null || _missing('cardId'))
        _DetailRow(
          icon: Icons.credit_card_outlined,
          label: 'Cartão',
          value: draft.cardLabel,
          missing: _missing('cardId'),
        ),
      if (isCredit || _missing('installments'))
        _DetailRow(
          icon: Icons.layers_outlined,
          label: 'Parcelas',
          value: _installmentsLabel(draft.installments),
          missing: _missing('installments'),
        ),
      const SizedBox(height: 4),
      if (proposal.duplicate != null) ...[
        const SizedBox(height: 8),
        _DuplicateWarning(duplicate: proposal.duplicate!),
      ],
      if (proposal.invalidFields.isNotEmpty) ...[
        const SizedBox(height: 8),
        _InvalidNotice(fields: proposal.invalidFields),
      ],
      const SizedBox(height: 14),
      ..._actions(),
    ];
  }

  List<Widget> _actions() {
    final busy = proposal.busy;
    final showConfirm = proposal.canConfirm && onConfirm != null;

    return [
      if (showConfirm) ...[
        LemePrimaryButton(
          label: 'Confirmar',
          icon: Icons.check_rounded,
          loading: busy,
          onPressed: onConfirm,
        ),
        const SizedBox(height: 8),
      ],
      Row(
        children: [
          if (onEdit != null)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: busy ? null : onEdit,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar'),
              ),
            ),
          if (onEdit != null && onCancel != null) const SizedBox(width: 8),
          if (onCancel != null)
            Expanded(
              child: TextButton(
                onPressed: busy ? null : onCancel,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  foregroundColor: AppColors.textoSuave,
                ),
                child: const Text('Cancelar'),
              ),
            ),
        ],
      ),
    ];
  }

  // ------------------------------------------------------------ já decidida

  Widget _finishedBody() {
    final draft = proposal.draft;
    final muted = proposal.status != AssistantProposalStatus.confirmed;
    final title = draft.description ?? 'Despesa';
    final money = draft.value == null ? null : formatMoney(draft.value!);
    final extras = <String>[
      if (draft.category != null) categoryOption(draft.category!).label,
      if (_dateLabel(draft.date) != null) _dateLabel(draft.date)!,
    ];

    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.rowTitle.copyWith(
                    color: muted ? AppColors.cinza : AppColors.marfim,
                  ),
                ),
                if (extras.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(extras.join(' · '), style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
          if (money != null) ...[
            const SizedBox(width: 12),
            Text(
              money,
              style: AppTextStyles.rowValue.copyWith(
                color: muted ? AppColors.cinza : AppColors.marfim,
                decoration: muted ? TextDecoration.lineThrough : null,
                decorationColor: AppColors.cinza,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --------------------------------------------------------------- textos

  static String? _dateLabel(String? date) {
    if (date == null) return null;
    final parsed = parseApiDate(date);
    return parsed == null ? null : formatRelativeDate(parsed);
  }

  static String? _installmentsLabel(int? installments) {
    if (installments == null) return null;
    return installments <= 1 ? 'À vista' : '${installments}x';
  }

  static _HeaderData _headerOf(AssistantProposalView proposal) {
    switch (proposal.status) {
      case AssistantProposalStatus.confirmed:
        return const _HeaderData(
          icon: Icons.check_circle_rounded,
          accent: AppColors.success,
          title: 'Despesa registrada',
        );
      case AssistantProposalStatus.cancelled:
        return const _HeaderData(
          icon: Icons.block_rounded,
          accent: AppColors.cinza,
          title: 'Despesa cancelada',
          subtitle: 'Nada foi salvo.',
        );
      case AssistantProposalStatus.expired:
        return const _HeaderData(
          icon: Icons.schedule_rounded,
          accent: AppColors.warning,
          title: 'Confirmação expirada',
          subtitle: 'Peça de novo ao Timão para registrar.',
        );
      case AssistantProposalStatus.pending:
        if (proposal.missingFields.isNotEmpty) {
          return _HeaderData(
            icon: Icons.help_outline_rounded,
            accent: AppColors.warning,
            title: 'Falta informação',
            subtitle:
                'Falta informar: ${assistantFieldList(proposal.missingFields)}',
          );
        }
        return const _HeaderData(
          icon: Icons.receipt_long_outlined,
          accent: AppColors.lataoClaro,
          title: 'Confira antes de salvar',
          subtitle: 'Nada é salvo sem a sua confirmação.',
        );
    }
  }
}

class _HeaderData {
  final IconData icon;
  final Color accent;
  final String title;
  final String? subtitle;

  const _HeaderData({
    required this.icon,
    required this.accent,
    required this.title,
    this.subtitle,
  });
}

class _Header extends StatelessWidget {
  final _HeaderData data;

  const _Header({required this.data});

  @override
  Widget build(BuildContext context) {
    // Região viva: o leitor de tela anuncia a mudança de estado (registrada,
    // cancelada, expirada).
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LemeIconBox(
            icon: data.icon,
            size: 36,
            iconSize: 20,
            color: data.accent,
            background: data.accent.withValues(alpha: 0.14),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(data.title, style: AppTextStyles.cardTitle),
                ),
                if (data.subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    data.subtitle!,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textoSuave,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountBlock extends StatelessWidget {
  final double? value;
  final String? description;
  final bool valueMissing;
  final bool descriptionMissing;

  const _AmountBlock({
    required this.value,
    required this.description,
    required this.valueMissing,
    required this.descriptionMissing,
  });

  @override
  Widget build(BuildContext context) {
    final money = value == null ? null : formatMoney(value!);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (money != null)
            Text(money, style: AppTextStyles.amount.copyWith(fontSize: 28))
          else
            Text(
              valueMissing ? 'Valor: falta informar' : 'Valor não informado',
              style: AppTextStyles.rowTitle.copyWith(color: AppColors.warning),
            ),
          const SizedBox(height: 4),
          if (description != null && description!.isNotEmpty)
            Text(
              description!,
              style: AppTextStyles.body.copyWith(color: AppColors.marfim),
            )
          else if (descriptionMissing)
            Text(
              'Descrição: falta informar',
              style: AppTextStyles.body.copyWith(color: AppColors.warning),
            ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final bool missing;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.missing,
  });

  @override
  Widget build(BuildContext context) {
    final text = missing || value == null ? 'Falta informar' : value!;
    final isMissing = missing || value == null;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isMissing ? AppColors.warning : AppColors.cinza,
            ),
            const SizedBox(width: 10),
            Text(label, style: AppTextStyles.label),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.rowTitle.copyWith(
                  color: isMissing ? AppColors.warning : AppColors.marfim,
                  fontWeight: isMissing ? FontWeight.w500 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DuplicateWarning extends StatelessWidget {
  final AssistantDuplicateView duplicate;

  const _DuplicateWarning({required this.duplicate});

  String _matchLine(AssistantDuplicateMatchView match) {
    final date = parseApiDate(match.date);
    return [
      match.description,
      formatMoney(match.value),
      if (date != null) formatDayMonth(date),
      match.isOpenFinance ? 'Open Finance' : 'Lançamento manual',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 20,
              color: AppColors.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    duplicate.message,
                    style: const TextStyle(
                      color: AppColors.marfim,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                  for (final match in duplicate.matches) ...[
                    const SizedBox(height: 4),
                    Text(
                      _matchLine(match),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textoSuave,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvalidNotice extends StatelessWidget {
  final List<String> fields;

  const _InvalidNotice({required this.fields});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppColors.error,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Revise: ${assistantFieldList(fields)}. '
              'Toque em Editar para corrigir.',
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
