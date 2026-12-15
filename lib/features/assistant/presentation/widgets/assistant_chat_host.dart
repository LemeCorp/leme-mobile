import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../../expenses/presentation/widgets/expense_form_sheet.dart';
import '../../../plans/presentation/plan_access.dart';
import '../../../telemetry/presentation/telemetry.dart';
import '../../domain/entities/assistant_draft.dart';
import '../controllers/assistant_controller.dart';
import '../controllers/voice_input_controller.dart';
import 'assistant_chat_sheet.dart';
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

class _AssistantChatHostState extends State<AssistantChatHost>
    with WidgetsBindingObserver {
  final _controller = GetIt.instance<AssistantController>();
  final _voice = GetIt.instance<VoiceInputController>();
  final _text = TextEditingController();
  int _reportedCreated = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.addListener(_onChanged);
    _voice.addListener(_onVoiceChanged);
    Telemetry.assistantOpened();
    _controller.loadQuota();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // O "+" mantém o chat vivo ao virar para o formulário (a tela do Timão só
    // fica invisível, com os tickers desligados): o microfone não pode
    // continuar aberto por baixo.
    if (!TickerMode.of(context)) _voice.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _voice.cancel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onChanged);
    _voice.removeListener(_onVoiceChanged);
    _controller.dispose();
    _voice.dispose();
    _text.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (_controller.createdExpenses > _reportedCreated) {
      _reportedCreated = _controller.createdExpenses;
      widget.onExpenseCreated();
    }
    // Resposta chegando: o microfone já não faz sentido.
    if (_controller.isThinking && _voice.isListening) _voice.cancel();
    if (mounted) setState(() {});
  }

  void _onVoiceChanged() {
    if (mounted) setState(() {});
  }

  /// O texto falado vai para o campo aos poucos; quem envia é o usuário.
  void _onWords(String words) {
    final limited = words.length > assistantMaxMessageLength
        ? words.substring(0, assistantMaxMessageLength)
        : words;
    _text.value = TextEditingValue(
      text: limited,
      selection: TextSelection.collapsed(offset: limited.length),
    );
  }

  Future<void> _onMic() async {
    if (_voice.isListening) {
      await _voice.stop();
      return;
    }
    // Teclado fora do caminho enquanto o usuário fala.
    FocusManager.instance.primaryFocus?.unfocus();
    await _voice.start(onWords: _onWords);
  }

  void _send(String text) {
    // Mandar a mensagem encerra qualquer escuta em andamento.
    if (_voice.isListening) _voice.cancel();
    _controller.send(text);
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
      controller: _text,
      onSend: _send,
      showMicButton: _voice.isSupported,
      onMic: _onMic,
      isListening: _voice.isListening,
      voiceIssue: _voice.issue,
      onVoiceOpenSettings: _voice.openSettings,
      onVoiceDismiss: _voice.dismissIssue,
      onSwitchToForm: widget.onSwitchToForm,
      onSeePlans: _seePlans,
      onRetry: _controller.retry,
      onConfirm: _controller.confirm,
      onEdit: _edit,
      onCancel: _controller.cancel,
    );
  }
}
