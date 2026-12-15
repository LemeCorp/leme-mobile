import 'package:flutter/material.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../../expenses/presentation/widgets/expense_form_sheet.dart';
import 'assistant_chat_host.dart';
import 'assistant_mode_switch.dart';
import 'assistant_view_models.dart';

/// Sheet do "+": o formulário manual e a conversa com o Timão numa moldura só.
/// A chave Manual | Timão fica no cabeçalho; ao virar, só o miolo troca (com
/// fade), sem fechar e abrir outra sheet. As duas telas continuam vivas: ir ao
/// Timão e voltar não perde o que já foi digitado nem a conversa.
///
/// Cada tela só é montada na primeira vez que o usuário a abre (a cota e a
/// telemetria do Timão só contam a partir daí, e o teclado do formulário não
/// abre por baixo da conversa).
class AssistantAddSheet extends StatefulWidget {
  /// Tela em que a sheet abre (a última escolha do usuário).
  final AssistantEntryMode initialMode;

  /// O plano não inclui o Timão: o lado dele na chave mostra um cadeado.
  final bool assistantLocked;

  /// Chamado antes de trocar de tela; `false` mantém a tela atual. É onde quem
  /// integra confere a trava do plano (e mostra o convite de assinatura).
  final Future<bool> Function(AssistantEntryMode mode)? ensureAccess;

  /// O usuário trocou de tela (para lembrar a última escolha).
  final ValueChanged<AssistantEntryMode>? onModeChanged;

  /// O Timão registrou uma despesa: quem abriu recarrega a lista.
  final VoidCallback onExpenseCreated;

  const AssistantAddSheet({
    super.key,
    required this.onExpenseCreated,
    this.initialMode = AssistantEntryMode.manual,
    this.assistantLocked = false,
    this.ensureAccess,
    this.onModeChanged,
  });

  @override
  State<AssistantAddSheet> createState() => _AssistantAddSheetState();
}

class _AssistantAddSheetState extends State<AssistantAddSheet>
    with SingleTickerProviderStateMixin {
  late AssistantEntryMode _mode = widget.initialMode;
  late bool _locked = widget.assistantLocked;
  late bool _formMounted = widget.initialMode == AssistantEntryMode.manual;
  late bool _assistantMounted =
      widget.initialMode == AssistantEntryMode.assistant;
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  bool _switching = false;

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  Future<void> _select(AssistantEntryMode mode) async {
    if (mode == _mode || _switching) return;
    _switching = true;
    try {
      final allowed =
          await (widget.ensureAccess?.call(mode) ?? Future.value(true));
      if (!mounted || !allowed) return;

      // O teclado de uma tela não pode ficar aberto na outra.
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _mode = mode;
        if (mode == AssistantEntryMode.assistant) {
          _locked = false;
          _assistantMounted = true;
        } else {
          _formMounted = true;
        }
      });
      if (MediaQuery.disableAnimationsOf(context)) {
        _fade.value = 1;
      } else {
        _fade.forward(from: 0);
      }
      widget.onModeChanged?.call(mode);
    } finally {
      _switching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final assistant = _mode == AssistantEntryMode.assistant;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return LemeSheet(
      title: assistant ? 'Timão' : 'Nova despesa',
      scrollable: false,
      contentPadding: EdgeInsets.zero,
      actions: [
        AssistantModeSwitch(
          selected: _mode,
          assistantLocked: _locked,
          onChanged: _select,
        ),
      ],
      child: LemeSheetEmbed(
        child: FadeTransition(
          opacity: _fade,
          child: AnimatedSize(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.bottomCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_formMounted)
                  Flexible(
                    key: const ValueKey('manual'),
                    child: Visibility(
                      visible: !assistant,
                      maintainState: true,
                      child: const ExpenseFormSheet(),
                    ),
                  ),
                if (_assistantMounted)
                  Flexible(
                    key: const ValueKey('assistant'),
                    child: Visibility(
                      visible: assistant,
                      maintainState: true,
                      child: AssistantChatHost(
                        onExpenseCreated: widget.onExpenseCreated,
                        onSwitchToForm: () =>
                            _select(AssistantEntryMode.manual),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Abre a sheet do "+" e devolve `true` se o formulário salvou uma despesa
/// (`null` se fechou sem salvar). Despesas registradas pelo Timão avisam por
/// [onExpenseCreated].
Future<bool?> showAssistantAddSheet(
  BuildContext context, {
  required VoidCallback onExpenseCreated,
  AssistantEntryMode initialMode = AssistantEntryMode.manual,
  bool assistantLocked = false,
  Future<bool> Function(AssistantEntryMode mode)? ensureAccess,
  ValueChanged<AssistantEntryMode>? onModeChanged,
}) {
  return showLemeSheet<bool>(
    context,
    builder: (_) => AssistantAddSheet(
      initialMode: initialMode,
      assistantLocked: assistantLocked,
      ensureAccess: ensureAccess,
      onModeChanged: onModeChanged,
      onExpenseCreated: onExpenseCreated,
    ),
  );
}
