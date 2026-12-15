import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../domain/repositories/reports_repository.dart';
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
          text:
              response ??
              (_controller.aiBlockedByPlan
                  ? aiFeatureNotInPlanMessage
                  : 'Não consegui responder agora. Tente novamente.'),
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
        if (index == _messages.length) return const LemeChatTyping();
        final message = _messages[index];
        return LemeChatBubble(
          text: message.text,
          isUser: message.isUser,
          isError: message.isError,
        );
      },
    );
  }

  Widget _buildInputBar() {
    return LemeChatInputBar(
      controller: _messageController,
      hintText: 'Pergunte sobre seus gastos…',
      onSend: _onSend,
      sending: _isLoading,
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
