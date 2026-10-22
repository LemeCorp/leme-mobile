import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/notification.dart' as notification_entity;
import '../pages/notification_detail_page.dart';

/// Cor e ícone de cada tipo de notificação.
(Color, IconData, String) notificationStyle(notification_entity.NotificationType type) {
  switch (type) {
    case notification_entity.NotificationType.alert:
      return (AppColors.warning, Icons.notifications_active_outlined, 'Alerta');
    case notification_entity.NotificationType.info:
      return (AppColors.lataoClaro, Icons.info_outline_rounded, 'Informação');
    case notification_entity.NotificationType.success:
      return (AppColors.success, Icons.check_circle_outline_rounded, 'Sucesso');
    case notification_entity.NotificationType.warning:
      return (AppColors.warning, Icons.warning_amber_rounded, 'Atenção');
    case notification_entity.NotificationType.error:
      return (AppColors.error, Icons.error_outline_rounded, 'Erro');
  }
}

/// "agora", "há 5 min", "há 3h", "há 2d" ou a data.
String formatNotificationTime(DateTime dateTime) {
  final diff = DateTime.now().difference(dateTime);
  if (diff.inSeconds < 60) return 'agora';
  if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'há ${diff.inHours}h';
  if (diff.inDays < 7) return 'há ${diff.inDays}d';
  final d = dateTime.day.toString().padLeft(2, '0');
  final m = dateTime.month.toString().padLeft(2, '0');
  return '$d/$m/${dateTime.year}';
}

class NotificationTile extends StatelessWidget {
  final notification_entity.Notification notification;
  final VoidCallback? onDismiss;
  final VoidCallback? onOpened;

  const NotificationTile({
    super.key,
    required this.notification,
    this.onDismiss,
    this.onOpened,
  });

  @override
  Widget build(BuildContext context) {
    final (color, icon, _) = notificationStyle(notification.type);
    final unread = !notification.read;

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss?.call(),
      background: Container(
        color: AppColors.error.withValues(alpha: 0.18),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
            SizedBox(width: 8),
            Text(
              'Excluir',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
      child: Semantics(
        label: unread ? 'Não lida' : null,
        child: InkWell(
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => NotificationDetailPage(notification: notification),
              ),
            );
            onOpened?.call();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LemeIconBox(
                  icon: icon,
                  color: color,
                  background: color.withValues(alpha: 0.12),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.rowTitle.copyWith(
                                fontWeight: unread ? FontWeight.w600 : FontWeight.w500,
                                color: unread ? AppColors.marfim : AppColors.textoSuave,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatNotificationTime(notification.createdAt),
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        notification.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.cinza,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (unread) ...[
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.lataoClaro,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
