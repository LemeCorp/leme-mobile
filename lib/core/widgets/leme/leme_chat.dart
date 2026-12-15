import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../theme/app_theme.dart';
import 'leme_indicators.dart';

/// Bolha de conversa do Timão: a do usuário em marfim, à direita; a do
/// assistente em carvão, à esquerda, com Markdown. [isError] pinta o contorno
/// de erro.
///
/// [speaker] ("Você", "Timão") só serve ao leitor de tela: a bolha é lida como
/// "Timão: texto". Sem ele, a leitura é a do texto puro.
class LemeChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final bool isError;
  final String? speaker;

  const LemeChatBubble({
    super.key,
    required this.text,
    required this.isUser,
    this.isError = false,
    this.speaker,
  });

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(18);
    final bubble = Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? AppColors.marfim
              : LiquidGlass.adapt(AppColors.background),
          border: isError
              ? Border.all(color: AppColors.error.withValues(alpha: 0.5))
              : null,
          borderRadius: BorderRadius.only(
            topLeft: radius,
            topRight: radius,
            bottomLeft: isUser ? radius : const Radius.circular(4),
            bottomRight: isUser ? const Radius.circular(4) : radius,
          ),
        ),
        child: isUser
            ? Text(
                text,
                style: const TextStyle(
                  color: AppColors.background,
                  fontSize: 15,
                  height: 1.4,
                ),
              )
            : MarkdownBody(
                data: text,
                selectable: true,
                styleSheet: _markdownStyle(),
              ),
      ),
    );

    if (speaker == null) return bubble;
    return Semantics(
      container: true,
      label: '$speaker: $text',
      excludeSemantics: true,
      child: bubble,
    );
  }

  static MarkdownStyleSheet _markdownStyle() {
    return MarkdownStyleSheet(
      p: const TextStyle(color: AppColors.marfim, fontSize: 15, height: 1.5),
      h1: const TextStyle(
        color: AppColors.marfim,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.4,
      ),
      h2: const TextStyle(
        color: AppColors.marfim,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.4,
      ),
      h3: const TextStyle(
        color: AppColors.marfim,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      strong: const TextStyle(
        color: AppColors.lataoClaro,
        fontWeight: FontWeight.w600,
      ),
      em: const TextStyle(fontStyle: FontStyle.italic),
      a: const TextStyle(color: AppColors.lataoClaro),
      code: TextStyle(
        color: AppColors.lataoClaro,
        fontSize: 13,
        fontFamily: 'monospace',
        backgroundColor: LiquidGlass.adapt(AppColors.elevado),
      ),
      codeblockDecoration: BoxDecoration(
        color: LiquidGlass.adapt(AppColors.elevado),
        borderRadius: BorderRadius.circular(10),
      ),
      blockquoteDecoration: BoxDecoration(
        color: LiquidGlass.adapt(AppColors.elevado),
        borderRadius: BorderRadius.circular(10),
      ),
      listBullet: const TextStyle(color: AppColors.lataoClaro),
      horizontalRuleDecoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.linha)),
      ),
    );
  }
}

/// "Pensando…" com o timão girando, no fim da lista enquanto o Timão responde.
class LemeChatTyping extends StatelessWidget {
  final String label;

  const LemeChatTyping({super.key, this.label = 'Pensando…'});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const LemeLoader(size: 18, color: AppColors.cinza),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(color: AppColors.cinza, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

/// Barra de digitação do chat: campo, enviar e, opcionalmente, ações ao redor
/// (anexar à esquerda; no lugar do enviar enquanto o campo está vazio, a voz).
///
/// Com os parâmetros padrão é a barra do Analista: o enviar fica ativo mesmo
/// com o campo vazio (quem trata é o [onSend]) e só desliga em [sending].
class LemeChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;

  /// Enter no teclado e o botão de enviar.
  final VoidCallback onSend;

  /// Desliga o enviar (resposta em andamento).
  final bool sending;

  /// `true`: o enviar também fica desligado com o campo vazio.
  final bool sendNeedsText;

  /// Botões à esquerda do campo (anexar imagem).
  final List<Widget> leading;

  /// Aparece no lugar do enviar enquanto o campo está vazio (microfone).
  final Widget? whenEmpty;

  /// `true`: [whenEmpty] fica no lugar do enviar mesmo com texto no campo (o
  /// botão "parar" do microfone, enquanto o texto falado vai aparecendo).
  final bool pinWhenEmpty;

  /// Limite de caracteres da mensagem; `null` = sem limite.
  final int? maxLength;

  /// Texto lido pelo leitor de tela para o campo.
  final String? semanticLabel;

  /// Foco do campo (para preenchê-lo e já deixá-lo pronto para digitar).
  final FocusNode? focusNode;

  const LemeChatInputBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onSend,
    this.sending = false,
    this.sendNeedsText = false,
    this.leading = const [],
    this.whenEmpty,
    this.pinWhenEmpty = false,
    this.maxLength,
    this.semanticLabel,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    Widget field = TextField(
      controller: controller,
      focusNode: focusNode,
      minLines: 1,
      maxLines: 4,
      textInputAction: TextInputAction.send,
      onSubmitted: (_) => onSend(),
      inputFormatters: maxLength == null
          ? null
          : [LengthLimitingTextInputFormatter(maxLength)],
      style: const TextStyle(color: AppColors.marfim, fontSize: 15),
      decoration: InputDecoration(
        hintText: hintText,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
    if (semanticLabel != null) {
      field = Semantics(label: semanticLabel, textField: true, child: field);
    }

    return Container(
      padding: EdgeInsets.fromLTRB(leading.isEmpty ? 16 : 6, 10, 10, 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divisor)),
      ),
      child: Row(
        children: [
          ...leading,
          Expanded(child: field),
          const SizedBox(width: 8),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final empty = controller.text.trim().isEmpty;
              if ((empty || pinWhenEmpty) && whenEmpty != null) {
                return whenEmpty!;
              }
              return _SendButton(
                onPressed: sending || (sendNeedsText && empty) ? null : onSend,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const _SendButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Enviar',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size(48, 48),
        backgroundColor: AppColors.marfim,
        foregroundColor: AppColors.background,
        disabledBackgroundColor: LiquidGlass.adapt(AppColors.linha),
        disabledForegroundColor: AppColors.cinza,
      ),
      icon: const Icon(Icons.arrow_upward_rounded),
    );
  }
}
