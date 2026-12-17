import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/support_message.dart';
import '../controllers/support_controller.dart';

/// "10:30".
String formatSupportTime(DateTime date) {
  final local = date.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// "Hoje", "Ontem" ou "17/12/2026" para separar os dias na conversa.
String formatSupportDay(DateTime date, {DateTime? now}) {
  final local = date.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  final day = DateTime(local.year, local.month, local.day);
  final base = DateTime(today.year, today.month, today.day);
  final diff = base.difference(day).inDays;
  if (diff == 0) return 'Hoje';
  if (diff == 1) return 'Ontem';
  final d = local.day.toString().padLeft(2, '0');
  final m = local.month.toString().padLeft(2, '0');
  return '$d/$m/${local.year}';
}

/// Chat "Suporte ao cliente" (Configurações).
///
/// O acesso é decidido pelo backend: plano pago vê a conversa contínua com o
/// time; plano gratuito vê a explicação e o botão interno "Ver planos". A tela
/// consulta novas respostas enquanto está visível e aberta.
class SupportPage extends StatefulWidget {
  /// Controller injetado (opcional; em produção vem do [injector]).
  final SupportController? controller;

  const SupportPage({super.key, this.controller});

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> with WidgetsBindingObserver {
  late final SupportController _controller;
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  String? _lastMessageId;
  int _lastMessageCount = 0;
  bool _didInitialScroll = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? injector<SupportController>();
    _controller.addListener(_onControllerChanged);
    _inputController.addListener(_onInputChanged);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.startPolling();
      _controller.load();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onControllerChanged);
    _controller.stopPolling();
    _inputController
      ..removeListener(_onInputChanged)
      ..dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state == AppLifecycleState.resumed) {
      // Voltou do segundo plano: retoma a consulta periódica e busca o que
      // chegou enquanto a tela estava escondida.
      _controller.startPolling();
      _controller.refresh();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _controller.stopPolling();
    }
  }

  void _onControllerChanged() {
    if (!mounted) return;
    final messages = _controller.messages;
    final lastId = messages.isEmpty ? null : messages.last.id;
    final changed =
        messages.length != _lastMessageCount || lastId != _lastMessageId;
    _lastMessageCount = messages.length;
    _lastMessageId = lastId;
    setState(() {});
    if (changed && messages.isNotEmpty && _isNearBottom) {
      _scrollToBottom();
    }
  }

  void _onInputChanged() {
    if (_controller.sendError != null) _controller.clearSendError();
    if (mounted) setState(() {});
  }

  bool get _isNearBottom {
    if (!_scrollController.hasClients) return true;
    final position = _scrollController.position;
    return position.maxScrollExtent - position.pixels <= 120;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (_didInitialScroll) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(target);
        _didInitialScroll = true;
      }
    });
  }

  Future<void> _retry() async {
    _controller.startPolling();
    await _controller.load();
  }

  Future<void> _handleRefresh() async {
    final ok = await _controller.refresh();
    if (!ok &&
        mounted &&
        _controller.status == SupportStatus.ready &&
        _controller.conversation != null) {
      showLemeSnackBar(
        context,
        'Não foi possível atualizar agora. Tente de novo.',
        error: true,
      );
    }
  }

  Future<void> _send() async {
    if (_controller.sending) return;
    final text = _inputController.text;
    if (text.trim().isEmpty) return;
    final ok = await _controller.send(text);
    if (!mounted) return;
    if (ok) {
      _inputController.clear();
      _scrollToBottom();
    }
  }

  Future<void> _openPlans() async {
    await Navigator.of(context).pushNamed(AppRoutes.plans);
    if (mounted) await _controller.load(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Suporte ao cliente')),
      body: SafeArea(top: false, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    final controller = _controller;
    final hasConversation = controller.conversation != null;

    if (controller.requiresPaidPlan) return _buildBlocked();

    if (controller.status == SupportStatus.error &&
        controller.messages.isEmpty &&
        !hasConversation) {
      return Center(
        child: SingleChildScrollView(
          child: LemeEmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Não foi possível carregar',
            message:
                controller.errorMessage ?? 'Algo deu errado. Tente de novo.',
            actionLabel: 'Tentar de novo',
            actionIcon: Icons.refresh_rounded,
            onAction: _retry,
          ),
        ),
      );
    }

    if ((controller.status == SupportStatus.idle ||
            controller.status == SupportStatus.loading) &&
        !hasConversation) {
      return const _LoadingState();
    }

    if (controller.status == SupportStatus.loading && controller.messages.isEmpty) {
      return const _LoadingState();
    }

    return _buildChat();
  }

  Widget _buildBlocked() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LiquidGlass.adapt(AppColors.superficie),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  size: 40,
                  color: AppColors.lataoClaro,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Suporte exclusivo para assinantes',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.marfim,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'O chat com o nosso time é um benefício dos planos pagos. '
                'Assine um plano para conversar com a gente por aqui.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body,
              ),
              const SizedBox(height: 24),
              LemePrimaryButton(
                label: 'Ver planos',
                icon: Icons.workspace_premium_outlined,
                expand: false,
                onPressed: _openPlans,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChat() {
    final messages = _controller.messages;
    return Column(
      children: [
        if (_controller.isClosed) const _ClosedNotice(),
        Expanded(
          child: LemeRefreshIndicator(
            onRefresh: _handleRefresh,
            child: messages.isEmpty
                ? _buildEmptyList()
                : _buildMessageList(messages),
          ),
        ),
        _buildComposer(),
      ],
    );
  }

  Widget _buildEmptyList() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: const Center(
              child: LemeEmptyState(
                icon: Icons.forum_outlined,
                title: 'Fale com a gente',
                message:
                    'Conte o que aconteceu ou tire sua dúvida. '
                    'Nosso time responde por aqui.',
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMessageList(List<SupportMessage> messages) {
    final children = <Widget>[];
    DateTime? previousDay;
    var previousFromUser = false;

    for (final message in messages) {
      final local = message.createdAt.toLocal();
      if (previousDay == null ||
          previousDay.year != local.year ||
          previousDay.month != local.month ||
          previousDay.day != local.day) {
        children.add(_DaySeparator(label: formatSupportDay(local)));
        previousDay = local;
        previousFromUser = !message.isFromUser;
      }
      final showSenderLabel = !message.isFromUser && previousFromUser;
      children.add(
        _SupportMessageBubble(
          key: ValueKey(message.id),
          message: message,
          showSenderLabel: showSenderLabel,
        ),
      );
      previousFromUser = message.isFromUser;
    }

    return ListView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: children,
    );
  }

  Widget _buildComposer() {
    final controller = _controller;
    final length = _inputController.text.length;
    const maxLength = SupportController.maxMessageLength;
    final sending = controller.sending;
    final hasText = _inputController.text.trim().isNotEmpty;
    final canSend = hasText && !sending;
    final nearLimit = length >= maxLength - 200;

    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divisor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (controller.sendError != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
                  child: Semantics(
                    liveRegion: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.error_outline_rounded,
                            size: 16,
                            color: AppColors.error,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            controller.sendError!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 13,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      focusNode: _focusNode,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: maxLength,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(
                        color: AppColors.marfim,
                        fontSize: 15,
                        height: 1.4,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Escreva uma mensagem…',
                        counterText: '',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Enviar',
                    child: IconButton(
                      onPressed: canSend ? _send : null,
                      style: IconButton.styleFrom(
                        fixedSize: const Size(48, 48),
                        minimumSize: const Size(48, 48),
                        backgroundColor: AppColors.marfim,
                        foregroundColor: AppColors.background,
                        disabledBackgroundColor: sending
                            ? AppColors.marfim
                            : LiquidGlass.adapt(AppColors.linha),
                        disabledForegroundColor: AppColors.cinza,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.background,
                              ),
                            )
                          : const Icon(
                              Icons.arrow_upward_rounded,
                              size: 22,
                            ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 4),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$length/$maxLength',
                    style: TextStyle(
                      color: nearLimit ? AppColors.lataoClaro : AppColors.cinza,
                      fontSize: 12,
                      fontWeight: nearLimit ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LemeLoader(size: 40, color: AppColors.lataoClaro),
          SizedBox(height: 14),
          Text(
            'Carregando conversa…',
            style: TextStyle(color: AppColors.cinza, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _ClosedNotice extends StatelessWidget {
  const _ClosedNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: LiquidGlass.adapt(AppColors.superficie),
        border: const Border(
          bottom: BorderSide(color: AppColors.divisor),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: AppColors.lataoClaro,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Atendimento encerrado. Envie uma nova mensagem para reabrir a conversa.',
              style: TextStyle(
                color: AppColors.textoSuave,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DaySeparator extends StatelessWidget {
  final String label;

  const _DaySeparator({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: LiquidGlass.adapt(AppColors.elevado),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.cinza,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bolha do chat de suporte: o usuário em marfim à direita; o suporte em
/// superfície à esquerda. Sempre texto puro (sem Markdown nem HTML).
class _SupportMessageBubble extends StatelessWidget {
  final SupportMessage message;
  final bool showSenderLabel;

  const _SupportMessageBubble({
    super.key,
    required this.message,
    required this.showSenderLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isFromUser;
    final time = formatSupportTime(message.createdAt);
    final maxWidth = MediaQuery.sizeOf(context).width * 0.78;
    const radius = Radius.circular(18);
    const tight = Radius.circular(4);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        container: true,
        label: '${isUser ? 'Você' : 'Suporte'}, $time: ${message.text}',
        excludeSemantics: true,
        child: Align(
          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
                isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (showSenderLabel)
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 4),
                  child: Text(
                    'Suporte',
                    style: TextStyle(
                      color: AppColors.lataoClaro,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isUser
                        ? AppColors.marfim
                        : LiquidGlass.adapt(AppColors.elevado),
                    borderRadius: BorderRadius.only(
                      topLeft: radius,
                      topRight: radius,
                      bottomLeft: isUser ? radius : tight,
                      bottomRight: isUser ? tight : radius,
                    ),
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      color: isUser ? AppColors.background : AppColors.marfim,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Padding(
                padding: EdgeInsets.only(
                  left: isUser ? 0 : 4,
                  right: isUser ? 4 : 0,
                ),
                child: Text(
                  time,
                  style: const TextStyle(
                    color: AppColors.cinza,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
