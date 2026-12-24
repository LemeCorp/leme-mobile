import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/support_conversation.dart';
import '../entities/support_send_result.dart';

abstract class SupportRepository {
  /// `null` quando o usuário ainda não tem conversa aberta.
  Future<Either<ApiFailure, SupportConversation?>> getConversation();

  Future<Either<ApiFailure, SupportSendResult>> sendMessage(String text);

  Future<Either<ApiFailure, void>> markRead();
}
