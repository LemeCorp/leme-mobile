import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../domain/entities/asset.dart';
import '../../domain/entities/asset_projection.dart';
import '../../domain/entities/portfolio_summary.dart';
import '../../domain/entities/rate_type.dart';
import '../controllers/asset_controller.dart';
import '../widgets/asset_card.dart';
import '../widgets/asset_form_sheet.dart';

class PatrimonyPage extends StatefulWidget {
  const PatrimonyPage({super.key});

  @override
  State<PatrimonyPage> createState() => _PatrimonyPageState();
}

class _PatrimonyPageState extends State<PatrimonyPage> {
  final _controller = GetIt.instance<AssetController>();
  bool _isLoadingProjection = false;
  bool _isUpdatingPrices = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onStateChanged);
    _reload();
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

  Future<void> _reload() async {
    await Future.wait([_controller.loadAssets(), _controller.loadSummary()]);
  }

  void _openForm([Asset? asset]) {
    showLemeSheet<bool>(context, builder: (_) => AssetFormSheet(asset: asset));
  }

  Future<void> _onUpdatePrices() async {
    setState(() => _isUpdatingPrices = true);
    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.updatePrices();
    if (!mounted) return;
    setState(() => _isUpdatingPrices = false);
    showLemeSnackBarOn(
      messenger,
      success
          ? 'Cotações atualizadas'
          : _controller.errorMessage ?? 'Erro ao atualizar cotações',
      error: !success,
    );
  }

  Future<void> _onShowProjection(Asset asset) async {
    if (_isLoadingProjection) return;
    setState(() => _isLoadingProjection = true);

    await _controller.loadProjection(id: asset.id);

    if (!mounted) return;
    setState(() => _isLoadingProjection = false);

    showLemeSheet<void>(context, builder: (_) => _ProjectionSheet(asset: asset));
  }

  Future<void> _onDeleteAsset(Asset asset) async {
    final confirmed = await showLemeConfirmDialog(
      context,
      title: 'Excluir ativo?',
      message: '"${asset.name}" sairá do seu patrimônio.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.deleteAsset(id: asset.id);
    showLemeSnackBarOn(
      messenger,
      success ? 'Ativo excluído' : 'Erro ao excluir ativo',
      error: !success,
    );
  }

  void _showActions(Asset asset) {
    showLemeActions(
      context,
      title: asset.name,
      subtitle: '${formatMoney(asset.value)} · ${asset.type.displayName}',
      actions: [
        if (asset.hasProjection)
          LemeSheetAction(
            icon: Icons.insights_rounded,
            label: 'Ver projeção de 12 meses',
            onTap: () => _onShowProjection(asset),
          ),
        LemeSheetAction(
          icon: Icons.edit_outlined,
          label: 'Editar ativo',
          onTap: () => _openForm(asset),
        ),
        LemeSheetAction(
          icon: Icons.delete_outline_rounded,
          label: 'Excluir ativo',
          destructive: true,
          onTap: () => _onDeleteAsset(asset),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Patrimônio'),
        actions: [
          IconButton(
            tooltip: 'Atualizar cotações',
            onPressed: _isUpdatingPrices ? null : _onUpdatePrices,
            icon: _isUpdatingPrices
                ? const LemeLoader(size: 20)
                : const Icon(Icons.sync_rounded),
          ),
          IconButton(
            tooltip: 'Adicionar ativo',
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _buildBody(),
            ),
          ),
          if (_isLoadingProjection)
            const Positioned.fill(
              child: ColoredBox(
                color: AppColors.scrim,
                child: Center(child: LemeLoader(size: 48)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final assets = _controller.assets;

    if (_controller.status == AssetStatus.loading && assets.isEmpty) {
      return const ShimmerLoading(child: SkeletonCardList(headerHeight: 150));
    }

    if (_controller.status == AssetStatus.error && assets.isEmpty) {
      return Center(
        child: LemeErrorState(
          message: _controller.errorMessage ?? 'Erro ao carregar ativos',
          onRetry: _reload,
        ),
      );
    }

    if (assets.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: LemeEmptyState(
            icon: Icons.trending_up_rounded,
            title: 'Comece seu patrimônio',
            message:
                'Registre reservas, investimentos e ações para acompanhar quanto rendem e para onde vão.',
            actionLabel: 'Adicionar ativo',
            onAction: () => _openForm(),
          ),
        ),
      );
    }

    final summary = _controller.summary;

    return LemeRefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (summary != null) ...[
            _SummaryHeader(summary: summary),
            if (summary.byType.isNotEmpty) ...[
              const SizedBox(height: 20),
              _AllocationBar(summary: summary),
            ],
            const SizedBox(height: 28),
          ],
          const LemeSectionHeader(title: 'Meus ativos'),
          const SizedBox(height: 10),
          for (final asset in assets) ...[
            AssetCard(
              asset: asset,
              onTap: _isLoadingProjection || !asset.hasProjection
                  ? null
                  : () => _onShowProjection(asset),
              onOptions: () => _showActions(asset),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  final PortfolioSummary summary;

  const _SummaryHeader({required this.summary});

  @override
  Widget build(BuildContext context) {
    final isProfit = summary.totalProfit >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Valor atual',
                style: TextStyle(color: AppColors.textoSuave, fontSize: 14),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatMoney(summary.totalCurrentValue),
                  style: AppTextStyles.display.copyWith(fontSize: 40),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            LemePill(
              height: 28,
              icon: isProfit ? Icons.trending_up_rounded : Icons.trending_down_rounded,
              tone: isProfit ? LemeTone.success : LemeTone.error,
              label: '${formatSignedMoney(summary.totalProfit)} · '
                  '${formatPercent(summary.profitPercentage, decimals: 2)}',
            ),
            Text(
              'Investido ${formatMoney(summary.totalInvested)}',
              style: const TextStyle(color: AppColors.cinza, fontSize: 13),
            ),
          ],
        ),
      ],
    );
  }
}

class _AllocationBar extends StatelessWidget {
  final PortfolioSummary summary;

  const _AllocationBar({required this.summary});

  @override
  Widget build(BuildContext context) {
    final byType = [...summary.byType]
      ..sort((a, b) => b.currentValue.compareTo(a.currentValue));
    final total = byType.fold<double>(0, (sum, t) => sum + t.currentValue);
    String share(double v) => total <= 0 ? '0%' : formatPercent(v / total * 100);

    return Semantics(
      label: 'Alocação: ${byType.map((t) => '${t.type.displayName} ${share(t.currentValue)}').join(', ')}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LemeSegmentBar(
            segments: [
              for (final t in byType)
                LemeBarSegment(t.currentValue, assetTypeColor(t.type)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              for (final t in byType)
                LemeLegendItem(
                  color: assetTypeColor(t.type),
                  label: '${t.type.displayName} ${share(t.currentValue)}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProjectionSheet extends StatelessWidget {
  final Asset asset;

  const _ProjectionSheet({required this.asset});

  /// "110% do CDI · CDI hoje em 14,90% a.a. · Vence em 10/05/2028".
  String _rateSummary(AssetProjection projection) {
    final rateType = projection.rateType;
    final index = projection.indexRate;
    final indexName = switch (rateType) {
      RateType.cdi => 'CDI',
      RateType.selic || RateType.poupanca => 'Selic',
      RateType.ipca => 'IPCA 12 meses',
      RateType.igpm => 'IGP-M 12 meses',
      _ => null,
    };
    return [
      if (rateType != null) rateType.describe(projection.rate),
      if (indexName != null && index != null)
        '$indexName hoje em ${formatPercent(index, decimals: 2)} a.a.',
      if (projection.maturityDate != null) 'Vence em ${formatDate(projection.maturityDate!)}',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final projection = GetIt.instance<AssetController>().projection;
    final values = projection?.projectedValues ?? const <ProjectedValue>[];
    final minValue = values.isEmpty ? 0.0 : values.map((e) => e.value).reduce(min);
    final maxValue = values.isEmpty ? 0.0 : values.map((e) => e.value).reduce(max);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
      child: LemeSheet(
        title: 'Projeção',
        child: projection == null
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'Projeção indisponível para este ativo.',
                    style: AppTextStyles.body,
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(asset.name, style: AppTextStyles.sectionTitle),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: LemeStat(
                          label: 'Valor atual',
                          value: formatMoney(projection.currentValue),
                        ),
                      ),
                      if (values.isNotEmpty)
                        Expanded(
                          child: LemeStat(
                            label: projection.endsAtMaturity
                                ? 'No vencimento'
                                : 'Em ${values.length} meses',
                            value: formatMoney(values.last.value),
                            valueColor: AppColors.success,
                          ),
                        ),
                      if (projection.effectiveAnnualRate != null)
                        Expanded(
                          child: LemeStat(
                            label: 'Taxa efetiva',
                            value: '${formatPercent(projection.effectiveAnnualRate!, decimals: 2)} a.a.',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(_rateSummary(projection), style: AppTextStyles.caption),
                  if (values.isEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'O ativo já venceu, não há meses para projetar.',
                      style: AppTextStyles.body,
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (values.isNotEmpty)
                    LemeGroup(
                      children: [
                        for (final pv in values)
                          _ProjectionRow(
                            date: pv.date,
                            value: pv.value,
                            minValue: minValue,
                            maxValue: maxValue,
                          ),
                      ],
                    ),
                ],
              ),
      ),
    );
  }
}

class _ProjectionRow extends StatelessWidget {
  final DateTime date;
  final double value;
  final double minValue;
  final double maxValue;

  const _ProjectionRow({
    required this.date,
    required this.value,
    required this.minValue,
    required this.maxValue,
  });

  @override
  Widget build(BuildContext context) {
    final range = maxValue - minValue;
    final factor = range <= 0 ? 1.0 : 0.12 + ((value - minValue) / range) * 0.88;
    final name = monthShortNames[date.month - 1];
    final year = (date.year % 100).toString().padLeft(2, '0');

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 52,
              child: Text(
                '${name[0].toUpperCase()}${name.substring(1)}/$year',
                style: const TextStyle(color: AppColors.cinza, fontSize: 13),
              ),
            ),
            Expanded(child: LemeProgressBar(value: factor, height: 6)),
            const SizedBox(width: 12),
            SizedBox(
              width: 104,
              child: Text(
                formatMoney(value),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: AppColors.marfim,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
