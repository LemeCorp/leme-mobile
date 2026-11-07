import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../controllers/reports_controller.dart';

class AiChatSheet extends StatefulWidget {
  const AiChatSheet({super.key});

  @override
  State<AiChatSheet> createState() => _AiChatSheetState();
}

class _AiChatSheetState extends State<AiChatSheet> {
  final _controller = GetIt.instance<ReportsController>();
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _includeReportsData = true;
  bool _isLoading = false;
  final List<_ChatMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    _messages.add(
      const _ChatMessage(
        text: 'Olá! Sou o Timão, seu assistente no Leme. Posso analisar seus gastos, '
            'comparar meses ou sugerir onde economizar. O que você quer saber?',
        isUser: false,
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onSend() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _messageController.clear();
      _isLoading = true;
    });
    _scrollToBottom();

    final response = await _controller.generateAi(
      message: text,
      includeReportsData: _includeReportsData,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _messages.add(
        _ChatMessage(
          text: response ?? 'Não consegui responder agora. Tente novamente.',
          isUser: false,
          isError: response == null,
        ),
      );
    });
    _scrollToBottom();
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

    return LemeSheet(
      title: 'Timão',
      scrollable: false,
      contentPadding: EdgeInsets.zero,
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            LemeSwitchRow(
              title: 'Usar meus relatórios',
              subtitle: 'Envia gastos e ciclos para respostas mais precisas',
              value: _includeReportsData,
              onChanged: (v) => setState(() => _includeReportsData = v),
              padding: const EdgeInsets.fromLTRB(20, 4, 16, 12),
            ),
            const Divider(height: 1),
            Expanded(child: _buildMessages()),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessages() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      itemCount: _messages.length + (_isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messages.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                LemeLoader(size: 18, color: AppColors.cinza),
                SizedBox(width: 10),
                Text('Pensando…', style: TextStyle(color: AppColors.cinza, fontSize: 14)),
              ],
            ),
          );
        }
        return _ChatBubble(message: _messages[index]);
      },
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divisor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _onSend(),
              style: const TextStyle(color: AppColors.marfim, fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'Pergunte sobre seus gastos…',
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Enviar',
            onPressed: _isLoading ? null : _onSend,
            style: IconButton.styleFrom(
              fixedSize: const Size(48, 48),
              backgroundColor: AppColors.marfim,
              foregroundColor: AppColors.background,
              disabledBackgroundColor: LiquidGlass.adapt(AppColors.linha),
              disabledForegroundColor: AppColors.cinza,
            ),
            icon: const Icon(Icons.arrow_upward_rounded),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final bool isError;

  const _ChatMessage({
    required this.text,
    required this.isUser,
    this.isError = false,
  });
}

class _ChatBubble extends StatelessWidget {
  final _ChatMessage message;

  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(18);
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        decoration: BoxDecoration(
          color: message.isUser
              ? AppColors.marfim
              : LiquidGlass.adapt(AppColors.background),
          border: message.isError
              ? Border.all(color: AppColors.error.withValues(alpha: 0.5))
              : null,
          borderRadius: BorderRadius.only(
            topLeft: radius,
            topRight: radius,
            bottomLeft: message.isUser ? radius : const Radius.circular(4),
            bottomRight: message.isUser ? const Radius.circular(4) : radius,
          ),
        ),
        child: message.isUser
            ? Text(
                message.text,
                style: const TextStyle(
                  color: AppColors.background,
                  fontSize: 15,
                  height: 1.4,
                ),
              )
            : MarkdownBody(
                data: message.text,
                selectable: true,
                styleSheet: MarkdownStyleSheet(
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
                ),
              ),
      ),
    );
  }
}
