import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/formatters/currency_input_formatter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../ai_consent/presentation/ai_consent.dart';
import '../../../plans/domain/entities/plan_gate.dart';
import '../../../plans/presentation/plan_access.dart';
import '../../../plans/presentation/widgets/plan_lock_pill.dart';
import '../../domain/entities/budget_overview.dart';
import '../../domain/entities/budget_suggestion.dart';
import '../controllers/budget_editor_controller.dart';
import '../widgets/budget_amount_row.dart';
import '../widgets/budget_distribution_header.dart';
import '../widgets/budget_division_card.dart';
import '../widgets/budget_suggestion_sheet.dart';

/// Divide o valor livre entre as categorias. Fecha com o resumo salvo.
class BudgetEditorPage extends StatefulWidget {
  final BudgetOverview overview;

  const BudgetEditorPage({super.key, required this.overview});

  @override
  State<BudgetEditorPage> createState() => _BudgetEditorPageState();
}

class _BudgetEditorPageState extends State<BudgetEditorPage> {
  final _controller = injector<BudgetEditorController>();
  final _fields = <String, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    _controller.start(widget.overview);
    _controller.addListener(_onStateChanged);
    for (final category in expenseCategories) {
      _fields[category.value] = TextEditingController(
        text: _textOf(category.value),
      );
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    _controller.dispose();
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  String _textOf(String category) {
    final amount = _controller.amountOf(category);
    return amount > 0 ? CurrencyInputFormatter.format(amount) : '';
  }

  Future<void> _onSuggest() async {
    if (!await ensurePlanAccess(context, PlanGate.aiInsights)) return;
    if (!mounted) return;
    if (!await ensureAiConsent(context)) return;
    if (!mounted) return;

    final suggestion = await showLemeSheet<BudgetSuggestion>(
      context,
      builder: (_) => BudgetSuggestionSheet(controller: _controller),
    );
    if (suggestion == null) return;

    _controller.applySuggestion(suggestion);
    _fields.forEach((category, field) => field.text = _textOf(category));
  }

  Future<void> _onSave() async {
    FocusScope.of(context).unfocus();
    final saved = await _controller.save();
    if (!mounted) return;
    if (saved != null) {
      Navigator.pop(context, saved);
    } else {
      showLemeSnackBar(context, _controller.errorMessage!, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Distribuir valor livre')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: BudgetDistributionHeader(
                    distributable: _controller.distributable,
                    distributed: _controller.distributed,
                    left: _controller.left,
                  ),
                ),
                Expanded(child: _buildForm()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: LemePrimaryButton(
                    label: 'Salvar planejamento',
                    loading: _controller.isSaving,
                    onPressed: _controller.canSave ? _onSave : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    final suggestion = _controller.suggestion;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      children: [
        _buildSuggestionEntry(),
        if (suggestion != null) ...[
          const SizedBox(height: 10),
          _SuggestionSummary(
            suggestion: suggestion,
            suggestionsLeft: _controller.suggestionsLeft,
          ),
        ],
        const SizedBox(height: 12),
        BudgetDivisionCard(
          title: 'Como o plano vai ficar',
          shares: budgetShares(
            _controller.plannedByCategory,
            unallocated: _controller.left,
          ),
        ),
        const SizedBox(height: 14),
        for (final category in expenseCategories)
          BudgetAmountRow(
            category: category,
            controller: _fields[category.value]!,
            committed: widget.overview.committedIn(category.value),
            reason: suggestion?.reasonFor(category.value),
            onChanged: (text) => _controller.setAmount(
              category.value,
              CurrencyInputFormatter.parse(text),
            ),
          ),
      ],
    );
  }

  Widget _buildSuggestionEntry() {
    final available = _controller.canSuggest;
    return LemeGroup(
      children: [
        LemeListTile(
          icon: Icons.auto_awesome_outlined,
          iconColor: available ? AppColors.lataoClaro : AppColors.nevoa,
          title: 'Sugerir com IA',
          subtitle: available
              ? 'Uma divisão com base nos seus gastos'
              : 'Você usou todas as sugestões deste ciclo',
          trailing: const PlanLockPill(gate: PlanGate.aiInsights),
          onTap: available ? _onSuggest : null,
        ),
      ],
    );
  }
}

class _SuggestionSummary extends StatelessWidget {
  final BudgetSuggestion suggestion;
  final int? suggestionsLeft;

  const _SuggestionSummary({
    required this.suggestion,
    required this.suggestionsLeft,
  });

  String? get _leftText => switch (suggestionsLeft) {
    null || 0 => null,
    1 => 'Resta 1 sugestão neste ciclo.',
    final left => 'Restam $left sugestões neste ciclo.',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            suggestion.summary,
            style: const TextStyle(color: AppColors.textoSuave, fontSize: 14),
          ),
          if (_leftText != null) ...[
            const SizedBox(height: 4),
            Text(_leftText!, style: AppTextStyles.caption),
          ],
        ],
      ),
    );
  }
}
