import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/notification.dart' as notification_entity;
import '../controllers/notification_controller.dart';
import '../widgets/notification_tile.dart';

class NotificationDetailPage extends StatefulWidget {
  final notification_entity.Notification notification;

  const NotificationDetailPage({
    super.key,
    required this.notification,
  });

  @override
  State<NotificationDetailPage> createState() => _NotificationDetailPageState();
}

class _NotificationDetailPageState extends State<NotificationDetailPage> {
  final _controller = GetIt.instance<NotificationController>();
  late notification_entity.Notification _notification;

  @override
  void initState() {
    super.initState();
    _notification = widget.notification;
    if (!_notification.read) {
      _markAsRead();
    }
  }

  Future<void> _markAsRead() async {
    final success = await _controller.markAsRead(_notification.id);
    if (mounted && success) {
      setState(() {
        _notification = _notification.copyWith(read: true, readAt: DateTime.now());
      });
    }
  }

  LemeTone _tone(notification_entity.NotificationType type) {
    switch (type) {
      case notification_entity.NotificationType.alert:
      case notification_entity.NotificationType.warning:
        return LemeTone.warning;
      case notification_entity.NotificationType.info:
        return LemeTone.brand;
      case notification_entity.NotificationType.success:
        return LemeTone.success;
      case notification_entity.NotificationType.error:
        return LemeTone.error;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final d = dateTime.day.toString().padLeft(2, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final h = dateTime.hour.toString().padLeft(2, '0');
    final min = dateTime.minute.toString().padLeft(2, '0');
    return '$d/$m/${dateTime.year} às $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final (color, icon, typeLabel) = notificationStyle(_notification.type);

    return Scaffold(
      appBar: AppBar(title: const Text('Notificação')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Row(
                children: [
                  LemeIconBox(
                    icon: icon,
                    size: 48,
                    iconSize: 24,
                    radius: 14,
                    color: color,
                    background: color.withValues(alpha: 0.12),
                  ),
                  const SizedBox(width: 12),
                  LemePill(label: typeLabel, tone: _tone(_notification.type)),
                ],
              ),
              const SizedBox(height: 18),
              Semantics(
                header: true,
                child: Text(
                  _notification.title,
                  style: const TextStyle(
                    color: AppColors.marfim,
                    fontSize: 22,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                formatNotificationTime(_notification.createdAt),
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 20),
              SelectableText(
                _notification.message,
                style: const TextStyle(
                  color: AppColors.marfim,
                  fontSize: 16,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 28),
              LemeGroup(
                children: [
                  LemeListTile(
                    title: 'Recebida',
                    trailing: Text(
                      _formatDateTime(_notification.createdAt),
                      style: const TextStyle(color: AppColors.cinza, fontSize: 14),
                    ),
                  ),
                  LemeListTile(
                    title: 'Status',
                    trailing: Text(
                      _notification.read && _notification.readAt != null
                          ? 'Lida em ${_formatDateTime(_notification.readAt!)}'
                          : _notification.read
                              ? 'Lida'
                              : 'Não lida',
                      style: TextStyle(
                        color: _notification.read ? AppColors.success : AppColors.cinza,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension on notification_entity.Notification {
  notification_entity.Notification copyWith({
    String? id,
    String? userId,
    String? title,
    String? message,
    notification_entity.NotificationType? type,
    bool? read,
    DateTime? readAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return notification_entity.Notification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      read: read ?? this.read,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
