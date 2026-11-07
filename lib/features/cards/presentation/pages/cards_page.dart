import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../domain/entities/card.dart';
import '../../../plans/domain/entities/plan_feature.dart';
import '../../../plans/presentation/plan_access.dart';
import '../controllers/cards_controller.dart';
import '../widgets/card_form_sheet.dart';
import '../widgets/card_options.dart';

/// Aba "Cartões": limite disponível e cartões de crédito cadastrados.
class CardsPage extends StatefulWidget {
  const CardsPage({super.key});

  @override
  State<CardsPage> createState() => _CardsPageState();
}

class _CardsPageState extends State<CardsPage> {
  final _controller = GetIt.instance<CardsController>();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onStateChanged);
    _controller.loadCards();
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _openForm([CreditCard? card]) async {
    if (card == null) {
      final allowed = await ensurePlanLimit(
        context,
        PlanFeatureCode.maxCards,
        used: _controller.cards.length,
        message: (plan, limit) => 'No plano ${plan.name} você cadastra até '
            '$limit ${limit == 1 ? 'cartão' : 'cartões'}. Assine um plano '
            'para adicionar mais e liberar outros recursos.',
      );
      if (!allowed || !mounted) return;
    }
    await showLemeSheet<bool>(
      context,
      builder: (_) => CardFormSheet(card: card),
    );
  }

  Future<void> _onDeleteCard(CreditCard card) async {
    final confirmed = await showLemeConfirmDialog(
      context,
      title: 'Excluir cartão?',
      message: '"${card.nome}" será removido. As despesas já lançadas continuam no histórico.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.deleteCard(id: card.id);
    showLemeSnackBarOn(
      messenger,
      success ? 'Cartão excluído' : 'Erro ao excluir cartão',
      error: !success,
    );
  }

  void _showActions(CreditCard card) {
    showLemeActions(
      context,
      title: card.nome,
      subtitle: '${issuerLabel(card.emissora)} · final ${card.finalNumero}',
      actions: [
        LemeSheetAction(
          icon: Icons.edit_outlined,
          label: 'Editar cartão',
          onTap: () => _openForm(card),
        ),
        LemeSheetAction(
          icon: Icons.delete_outline_rounded,
          label: 'Excluir cartão',
          destructive: true,
          onTap: () => _onDeleteCard(card),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: LemePageHeader(
                title: 'Cartões',
                actions: [
                  LemeOutlineIconButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Adicionar cartão',
                    onPressed: () => _openForm(),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final cards = _controller.cards;

    if (_controller.status == CardsStatus.loading && cards.isEmpty) {
      return const ShimmerLoading(
        child: SkeletonCardList(headerHeight: 110, itemHeight: 132, count: 2),
      );
    }

    if (_controller.status == CardsStatus.error && cards.isEmpty) {
      return Center(
        child: LemeErrorState(
          message: _controller.errorMessage ?? 'Erro ao carregar cartões',
          onRetry: _controller.loadCards,
        ),
      );
    }

    if (cards.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: LemeEmptyState(
            icon: Icons.credit_card_outlined,
            title: 'Nenhum cartão por aqui',
            message:
                'Cadastre seus cartões de crédito para acompanhar limite, fechamento e vencimento das faturas.',
            actionLabel: 'Adicionar cartão',
            onAction: () => _openForm(),
          ),
        ),
      );
    }

    final active = cards.where((c) => c.ativo).toList();
    final totalLimit = active.fold<double>(0, (sum, c) => sum + c.limiteDisponivel);

    return LemeRefreshIndicator(
      onRefresh: _controller.loadCards,
      child: ListView(
        // Inclui a navegação flutuante de vidro (iOS).
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          LemeCard(
            radius: 24,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Limite disponível',
                          style: TextStyle(color: AppColors.textoSuave, fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatMoney(totalLimit),
                            style: AppTextStyles.amount,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    active.length == 1 ? '1 cartão ativo' : '${active.length} cartões ativos',
                    style: const TextStyle(color: AppColors.cinza, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const LemeSectionHeader(title: 'Meus cartões'),
          const SizedBox(height: 10),
          for (final card in cards) ...[
            _CardTile(card: card, onOptions: () => _showActions(card)),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  final CreditCard card;
  final VoidCallback onOptions;

  const _CardTile({required this.card, required this.onOptions});

  @override
  Widget build(BuildContext context) {
    final color = colorFromHex(card.cor);

    return LemeCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 6, 16),
      onTap: onOptions,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 44,
                  height: 30,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.bottomRight,
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    cardIcon(card.icone),
                    size: 14,
                    color: AppColors.marfim.withValues(alpha: 0.9),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            card.nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.rowTitle,
                          ),
                        ),
                        if (!card.ativo) ...[
                          const SizedBox(width: 8),
                          const LemePill(label: 'Inativo', tone: LemeTone.neutral),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${issuerLabel(card.emissora)} · ${brandLabel(card.bandeira)} · •••• ${card.finalNumero}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Opções do cartão',
                onPressed: onOptions,
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.cinza, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Row(
              children: [
                Expanded(
                  child: LemeStat(
                    label: 'Limite disponível',
                    value: formatMoney(card.limiteDisponivel),
                    valueSize: 14,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LemeStat(
                    label: 'Fechamento',
                    value: 'Dia ${card.diaFechamento}',
                    valueSize: 14,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LemeStat(
                    label: 'Vencimento',
                    value: 'Dia ${card.diaVencimento}',
                    valueSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
