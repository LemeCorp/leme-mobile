import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../../domain/entities/notification.dart' as notification_entity;
import '../controllers/notification_controller.dart';
import '../widgets/notification_tile.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _controller = GetIt.instance<NotificationController>();

  // Itens deslizados saem da lista na hora; a API confirma depois.
  final _dismissedIds = <String>{};

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onStateChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.loadNotifications();
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _markAllAsRead() async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.markAllAsRead();
    if (!mounted) return;
    if (success) {
      showLemeSnackBarOn(messenger, 'Todas as notificações foram lidas');
      _controller.loadNotifications();
    } else {
      showLemeSnackBarOn(messenger, 'Erro ao marcar como lidas', error: true);
    }
  }

  Future<void> _delete(notification_entity.Notification notification) async {
    setState(() => _dismissedIds.add(notification.id));
    final messenger = ScaffoldMessenger.of(context);
    final success = await _controller.deleteNotification(notification.id);
    if (!mounted) return;
    if (!success) {
      setState(() => _dismissedIds.remove(notification.id));
      showLemeSnackBarOn(messenger, 'Erro ao excluir notificação', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificações'),
        actions: [
          if (_controller.unreadCount > 0)
            TextButton(onPressed: _markAllAsRead, child: const Text('Ler todas')),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final notifications = _controller.notifications
        .where((n) => !_dismissedIds.contains(n.id))
        .toList();

    if (_controller.status == NotificationStatus.loading && notifications.isEmpty) {
      return const ShimmerLoading(
        child: SkeletonCardList(headerHeight: 0, itemHeight: 76, count: 5),
      );
    }

    if (_controller.status == NotificationStatus.error && notifications.isEmpty) {
      return Center(
        child: LemeErrorState(
          message: _controller.errorMessage ?? 'Erro ao carregar notificações',
          onRetry: _controller.loadNotifications,
        ),
      );
    }

    if (notifications.isEmpty) {
      return const Center(
        child: SingleChildScrollView(
          child: LemeEmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'Tudo em dia',
            message: 'Avisos de vencimento e resumos do seu mês aparecem aqui.',
          ),
        ),
      );
    }

    final unread = notifications.where((n) => !n.read).toList();
    final read = notifications.where((n) => n.read).toList();

    Widget tile(notification_entity.Notification n) => NotificationTile(
          key: ValueKey(n.id),
          notification: n,
          onDismiss: () => _delete(n),
          onOpened: _controller.loadNotifications,
        );

    return LemeRefreshIndicator(
      onRefresh: _controller.loadNotifications,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (unread.isNotEmpty) ...[
            LemeGroupLabel('Não lidas · ${unread.length}'),
            LemeGroup(children: [for (final n in unread) tile(n)]),
            const SizedBox(height: 22),
          ],
          if (read.isNotEmpty) ...[
            const LemeGroupLabel('Anteriores'),
            LemeGroup(children: [for (final n in read) tile(n)]),
          ],
        ],
      ),
    );
  }
}
