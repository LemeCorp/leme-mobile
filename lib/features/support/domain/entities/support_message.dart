/// Quem escreveu a mensagem no chat de suporte.
enum SupportSender { user, admin }

class SupportMessage {
  final String id;
  final SupportSender from;
  final String text;
  final DateTime createdAt;

  const SupportMessage({
    required this.id,
    required this.from,
    required this.text,
    required this.createdAt,
  });

  bool get isFromUser => from == SupportSender.user;
}
