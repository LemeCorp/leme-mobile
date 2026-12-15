import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../../expenses/presentation/widgets/expense_form_sheet.dart';
import '../../../plans/presentation/plan_access.dart';
import '../../../telemetry/presentation/telemetry.dart';
import '../../domain/entities/assistant_draft.dart';
import '../controllers/assistant_controller.dart';
import 'assistant_widgets.dart';

/// Conversa com o Timão Agente: liga o [AssistantController] ao visual
/// ([AssistantChatSheet]). Vive dentro do [AssistantAddSheet], na tela do Timão.
class AssistantChatHost extends StatefulWidget {
  /// O Timão registrou uma despesa: quem abriu recarrega a lista.
  final VoidCallback onExpenseCreated;

  /// "Usar formulário": quem abriu volta à tela do formulário (a conversa fica
  /// guardada enquanto a sheet estiver aberta).
  final VoidCallback onSwitchToForm;

  const AssistantChatHost({
    super.key,
    required this.onExpenseCreated,
    required this.onSwitchToForm,
  });

  @override
  State<AssistantChatHost> createState() => _AssistantChatHostState();
}

class _AssistantChatHostState extends State<AssistantChatHost> {
  final _controller = GetIt.instance<AssistantController>();
  int _reportedCreated = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    Telemetry.assistantOpened();
    _controller.loadQuota();
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (_controller.createdExpenses > _reportedCreated) {
      _reportedCreated = _controller.createdExpenses;
      widget.onExpenseCreated();
    }
    if (mounted) setState(() {});
  }

  Future<void> _seePlans() async {
    await openPlansPage(context);
    if (mounted) await _controller.reloadAccess();
  }

  /// Corrige a proposta no formulário (que só devolve os dados, não grava);
  /// o card mostra os novos valores e o "Confirmar" os leva ao servidor.
  Future<void> _edit(String actionId) async {
    final draft = _controller.draftFor(actionId);
    if (draft == null) return;
    final edited = await showLemeSheet<AssistantDraft>(
      context,
      builder: (_) => ExpenseFormSheet(draft: draft),
    );
    if (edited != null) await _controller.applyEdit(actionId, edited);
  }

  @override
  Widget build(BuildContext context) {
    return AssistantChatSheet(
      items: _controller.items,
      isThinking: _controller.isThinking,
      quota: _controller.quota,
      error: _controller.error,
      onSend: _controller.send,
      onSwitchToForm: widget.onSwitchToForm,
      onSeePlans: _seePlans,
      onRetry: _controller.retry,
      onConfirm: _controller.confirm,
      onEdit: _edit,
      onCancel: _controller.cancel,
    );
  }
}
