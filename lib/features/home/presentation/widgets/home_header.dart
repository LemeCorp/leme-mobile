import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/controllers/notification_badge_controller.dart';

/// Saudação com avatar (abre Configurações) e atalho para notificações.
class HomeHeader extends StatefulWidget {
  final String greeting;
  final String userName;
  final String? userAvatar;
  final VoidCallback? onOpenSettings;

  const HomeHeader({
    super.key,
    required this.greeting,
    required this.userName,
    this.userAvatar,
    this.onOpenSettings,
  });

  @override
  State<HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends State<HomeHeader> {
  late final NotificationBadgeController _badgeController;

  @override
  void initState() {
    super.initState();
    _badgeController = GetIt.instance<NotificationBadgeController>();
    _badgeController.addListener(_onBadgeChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _badgeController.loadUnreadCount();
    });
  }

  @override
  void dispose() {
    _badgeController.removeListener(_onBadgeChanged);
    super.dispose();
  }

  void _onBadgeChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final unread = _badgeController.unreadCount;
    final name = widget.userName.isEmpty ? 'Olá' : widget.userName;

    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: '${widget.greeting}, $name. Abrir configurações',
            excludeSemantics: true,
            child: InkWell(
              onTap: widget.onOpenSettings,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    LemeAvatar(
                      name: widget.userName,
                      avatar: widget.userAvatar,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.greeting},',
                            style: const TextStyle(
                              color: AppColors.cinza,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.marfim,
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        LemeOutlineIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: unread > 0
              ? 'Notificações, $unread não lidas'
              : 'Notificações',
          showBadge: unread > 0,
          badgeLabel: unread > 99 ? '99+' : '$unread',
          onPressed: () async {
            await Navigator.of(context).pushNamed(AppRoutes.notifications);
            _badgeController.loadUnreadCount();
          },
        ),
      ],
    );
  }
}
