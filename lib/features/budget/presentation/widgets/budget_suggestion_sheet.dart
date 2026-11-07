import 'package:flutter/material.dart';

import '../../../../core/constants/expense_options.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../controllers/budget_editor_controller.dart';

/// Pede à IA uma divisão do valor livre. Fecha com a sugestão, sem aplicá-la:
/// quem decide é a tela, e fechar a sheet antes da resposta descarta o pedido.
class BudgetSuggestionSheet extends StatefulWidget {
  final BudgetEditorController controller;

  const BudgetSuggestionSheet({super.key, required this.controller});

  @override
  State<BudgetSuggestionSheet> createState() => _BudgetSuggestionSheetState();
}

class _BudgetSuggestionSheetState extends State<BudgetSuggestionSheet> {
  static const _maxPriorityLength = 200;

  late final Set<String> _categories;
  final _priorityController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final filled = widget.controller.filledCategories;
    _categories = filled.isEmpty
        ? expenseCategories.map((c) => c.value).toSet()
        : filled.toSet();
    widget.controller.clearError();
  }

  @override
  void dispose() {
    _priorityController.dispose();
    super.dispose();
  }

  void _toggle(String category) {
    setState(() {
      if (!_categories.remove(category)) _categories.add(category);
    });
  }

  Future<void> _submit() async {
    final priority = _priorityController.text.trim();
    final suggestion = await widget.controller.requestSuggestion(
      categories: _categories.toList(),
      priority: priority.isEmpty ? null : priority,
    );
    if (suggestion != null && mounted) Navigator.pop(context, suggestion);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return LemeSheet(
          title: 'Sugerir com IA',
          footer: LemePrimaryButton(
            label: 'Gerar sugestão',
            icon: Icons.auto_awesome_outlined,
            loading: controller.isSuggesting,
            onPressed: _categories.isEmpty ? null : _submit,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'A IA reparte todo o valor livre entre as categorias '
                'escolhidas, com base nos seus gastos. A sugestão substitui '
                'os valores preenchidos e nada é salvo até você confirmar.',
                style: AppTextStyles.body,
              ),
              const SizedBox(height: 16),
              LemeChipGroup(
                label: 'Categorias',
                chips: [
                  for (final category in expenseCategories)
                    LemeChoiceChip(
                      label: category.label,
                      icon: category.icon,
                      selected: _categories.contains(category.value),
                      onTap: () => _toggle(category.value),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              LemeTextField(
                label: 'Prioridade do mês (opcional)',
                controller: _priorityController,
                hint: 'Ex.: quero focar em saúde',
                maxLength: _maxPriorityLength,
                textCapitalization: TextCapitalization.sentences,
              ),
              if (controller.errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  controller.errorMessage!,
                  style: const TextStyle(color: AppColors.error, fontSize: 14),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
