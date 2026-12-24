import '../../domain/entities/support_message.dart';

class SupportMessageModel {
  final String id;
  final String from;
  final String text;
  final DateTime createdAt;

  const SupportMessageModel({
    required this.id,
    required this.from,
    required this.text,
    required this.createdAt,
  });

  factory SupportMessageModel.fromJson(Map<String, dynamic> json) {
    return SupportMessageModel(
      id: json['id'] as String? ?? '',
      from: (json['from'] as String? ?? 'USER').toUpperCase(),
      text: json['text'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  SupportMessage toEntity() {
    return SupportMessage(
      id: id,
      from: from == 'ADMIN' ? SupportSender.admin : SupportSender.user,
      text: text,
      createdAt: createdAt,
    );
  }
}
