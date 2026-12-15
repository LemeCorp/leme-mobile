import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import 'assistant_error_card.dart';
import 'assistant_expense_card.dart';
import 'assistant_quota_counter.dart';
import 'assistant_view_models.dart';
import 'assistant_voice_notice.dart';
import 'assistant_welcome.dart';
import '../../domain/services/voice_input_service.dart';

/// Tamanho máximo de uma mensagem para o Timão (limite da API).
const assistantMaxMessageLength = 2000;

/// Conversa com o Timão Agente, no mesmo formato do chat do Analista (sheet de
/// 80% da altura, bolhas, "Pensando…" e barra de digitação).
///
/// É "burro": mostra o que recebe e avisa o que o usuário fez. Quem integra
/// guarda a conversa, chama a API e atualiza [items], [isThinking], [quota] e
/// [error].
///
/// * Cabeçalho: contador "restam N mensagens" ([quota]; ilimitado não mostra) e
///   o atalho "Usar formulário" ([onSwitchToForm]) para trocar de modo em 1 toque.
/// * Lista: saudação com sugestões (conversa vazia), bolhas, cartões de
///   confirmação de despesa, "Pensando…" e, no fim, o aviso de [error].
/// * Cota esgotada ([quota] sem mensagens ou [error] `quotaExceeded`) e plano
///   sem o Timão (`featureNotInPlan`) escondem o campo de texto: só sobram as
///   saídas do aviso.
/// * Enviar fecha o teclado (a conversa fica à vista).
/// * Anexar imagem é da fase 2 (escondido). O microfone aparece com
///   [showMicButton] no lugar do enviar, com o campo vazio; ouvindo
///   ([isListening]) ele vira "parar" e fica no lugar mesmo com o texto
///   falado aparecendo no campo. [voiceIssue] mostra o aviso de voz.
class AssistantChatSheet extends StatefulWidget {
  /// Conversa, do mais antigo ao mais novo.
  final List<AssistantChatItem> items;

  /// O Timão está respondendo ("Pensando…"); desliga o enviar.
  final bool isThinking;

  /// Cota do mês; `null` = ainda não se sabe (sem contador).
  final AssistantQuotaView? quota;

  /// Aviso no fim da conversa; `null` = nenhum.
  final AssistantErrorView? error;

  /// Controller do campo; se nulo, o widget cria o seu.
  final TextEditingController? controller;

  /// Texto já aparado e não vazio. O campo é limpo antes de chamar.
  final ValueChanged<String> onSend;

  /// "Usar formulário": volta ao cadastro manual (botão do cabeçalho e dos
  /// avisos). Nulo esconde os dois.
  final VoidCallback? onSwitchToForm;

  /// "Ver planos" dos avisos de cota e de plano.
  final VoidCallback? onSeePlans;

  /// "Tentar de novo" dos avisos de falha.
  final VoidCallback? onRetry;

  /// Botões do cartão de despesa; recebem o `actionId` da proposta.
  final ValueChanged<String>? onConfirm;
  final ValueChanged<String>? onEdit;
  final ValueChanged<String>? onCancel;

  /// Sugestões da conversa vazia (tocar só preenche o campo).
  final List<String> suggestions;

  /// Fase 2: botões de anexar imagem e de microfone.
  final bool showAttachButton;
  final bool showMicButton;
  final VoidCallback? onAttach;
  final VoidCallback? onMic;

  /// Microfone gravando (o botão vira "parar").
  final bool isListening;

  /// Por que a voz falhou; `null` = sem aviso de voz.
  final VoiceInputIssue? voiceIssue;

  /// "Abrir configurações" do aviso de microfone bloqueado.
  final VoidCallback? onVoiceOpenSettings;

  /// Fecha o aviso de voz.
  final VoidCallback? onVoiceDismiss;

  const AssistantChatSheet({
    super.key,
    required this.items,
    required this.onSend,
    this.isThinking = false,
    this.quota,
    this.error,
    this.controller,
    this.onSwitchToForm,
    this.onSeePlans,
    this.onRetry,
    this.onConfirm,
    this.onEdit,
    this.onCancel,
    this.suggestions = AssistantWelcome.defaultSuggestions,
    this.showAttachButton = false,
    this.showMicButton = false,
    this.onAttach,
    this.onMic,
    this.isListening = false,
    this.voiceIssue,
    this.onVoiceOpenSettings,
    this.onVoiceDismiss,
  });

  @override
  State<AssistantChatSheet> createState() => _AssistantChatSheetState();
}

class _AssistantChatSheetState extends State<AssistantChatSheet>
    with WidgetsBindingObserver {
  TextEditingController? _ownController;
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  /// Acabou de enviar: o teclado está fechando e a lista precisa voltar ao fim.
  bool _followKeyboard = false;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  /// Erro mostrado: o recebido ou, sem ele, a cota esgotada.
  AssistantErrorView? get _error {
    final error = widget.error;
    if (error != null) return error;
    final quota = widget.quota;
    if (quota != null && quota.exhausted) {
      return AssistantErrorView(
        AssistantErrorKind.quotaExceeded,
        used: quota.used,
        limit: quota.limit,
      );
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeMetrics() {
    // O teclado muda a altura da área da lista: depois de enviar, mantém a
    // última mensagem à vista até ele terminar de fechar.
    if (!_followKeyboard || !mounted) return;
    _scrollToBottom();
    final keyboard = MediaQueryData.fromView(
      View.of(context),
    ).viewInsets.bottom;
    if (keyboard == 0) _followKeyboard = false;
  }

  @override
  void didUpdateWidget(covariant AssistantChatSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length ||
        oldWidget.isThinking != widget.isThinking ||
        oldWidget.error?.kind != widget.error?.kind) {
      _scrollToBottom();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ownController?.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty || widget.isThinking) return;
    _controller.clear();
    widget.onSend(text);
    // Esconde o teclado para a conversa ficar à vista. Vale para o botão e
    // para a tecla de enviar do teclado.
    _followKeyboard = true;
    _focusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
    _scrollToBottom();
  }

  void _useSuggestion(String text) {
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _focusNode.requestFocus();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.8;
    final error = _error;
    final blocked = error?.blocksInput ?? false;
    // Com a cota esgotada o aviso já diz tudo: o contador seria repetição.
    final counterQuota = error?.kind == AssistantErrorKind.quotaExceeded
        ? null
        : widget.quota;
    final showCounter = AssistantQuotaCounter.isVisible(counterQuota);

    return LemeSheet(
      title: 'Timão',
      scrollable: false,
      contentPadding: EdgeInsets.zero,
      actions: [
        if (widget.onSwitchToForm != null)
          IconButton(
            tooltip: 'Usar formulário',
            onPressed: widget.onSwitchToForm,
            icon: const Icon(
              Icons.edit_note_rounded,
              color: AppColors.textoSuave,
              size: 24,
            ),
          ),
      ],
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            if (showCounter) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AssistantQuotaCounter(quota: counterQuota),
                ),
              ),
              const Divider(height: 1),
            ],
            Expanded(child: _buildList(error)),
            if (!blocked && widget.voiceIssue != null)
              AssistantVoiceNotice(
                issue: widget.voiceIssue!,
                onOpenSettings: widget.onVoiceOpenSettings,
                onDismiss: widget.onVoiceDismiss,
              ),
            if (!blocked) _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildList(AssistantErrorView? error) {
    final items = widget.items;
    final showWelcome = items.isEmpty && !(error?.blocksInput ?? false);

    final children = <Widget>[
      if (showWelcome)
        AssistantWelcome(
          suggestions: widget.suggestions,
          onSuggestion: _useSuggestion,
        ),
      for (final item in items)
        KeyedSubtree(key: ValueKey(item.id), child: _buildItem(item)),
      if (widget.isThinking)
        Semantics(liveRegion: true, child: const LemeChatTyping()),
      if (error != null)
        AssistantErrorCard(
          error: error,
          onUseForm: widget.onSwitchToForm,
          onSeePlans: widget.onSeePlans,
          onRetry: widget.onRetry,
        ),
    ];

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      children: children,
    );
  }

  Widget _buildItem(AssistantChatItem item) {
    switch (item) {
      case AssistantMessageItem():
        return LemeChatBubble(
          text: item.text,
          isUser: item.isUser,
          isError: item.isError,
          speaker: item.isUser ? 'Você' : 'Timão',
        );
      case AssistantProposalItem():
        final actionId = item.actionId;
        return AssistantExpenseCard(
          proposal: item.proposal,
          onConfirm: widget.onConfirm == null
              ? null
              : () => widget.onConfirm!(actionId),
          onEdit: widget.onEdit == null ? null : () => widget.onEdit!(actionId),
          onCancel: widget.onCancel == null
              ? null
              : () => widget.onCancel!(actionId),
        );
    }
  }

  Widget _buildInputBar() {
    return LemeChatInputBar(
      controller: _controller,
      focusNode: _focusNode,
      hintText: widget.isListening
          ? 'Ouvindo… fale agora'
          : 'Pergunte ou registre um gasto…',
      semanticLabel: 'Mensagem para o Timão',
      onSend: _send,
      sending: widget.isThinking,
      sendNeedsText: true,
      maxLength: assistantMaxMessageLength,
      leading: [
        if (widget.showAttachButton)
          _RoundIconButton(
            icon: Icons.add_photo_alternate_outlined,
            tooltip: widget.onAttach == null
                ? 'Anexar imagem (em breve)'
                : 'Anexar imagem',
            onPressed: widget.isThinking ? null : widget.onAttach,
          ),
      ],
      pinWhenEmpty: widget.isListening,
      whenEmpty: widget.showMicButton
          ? _RoundIconButton(
              icon: widget.isListening
                  ? Icons.stop_rounded
                  : Icons.mic_none_rounded,
              tooltip: widget.onMic == null
                  ? 'Falar (em breve)'
                  : widget.isListening
                  ? 'Parar de gravar'
                  : 'Falar',
              filled: true,
              active: widget.isListening,
              onPressed: widget.isThinking ? null : widget.onMic,
            )
          : null,
    );
  }
}

/// Botão redondo da barra de digitação (anexar, microfone). Desligado, fica
/// apagado e o tooltip diz que ainda não está disponível.
class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;
  final bool active;

  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size(48, 48),
        backgroundColor: !filled
            ? Colors.transparent
            : active
            ? AppColors.error
            : LiquidGlass.adapt(AppColors.linha),
        foregroundColor: active ? AppColors.marfim : AppColors.textoSuave,
        disabledBackgroundColor: filled
            ? LiquidGlass.adapt(AppColors.linha)
            : Colors.transparent,
        disabledForegroundColor: AppColors.nevoa,
      ),
      icon: Icon(icon),
    );
  }
}
