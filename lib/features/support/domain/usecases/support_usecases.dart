import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/support_conversation.dart';
import '../entities/support_send_result.dart';
import '../repositories/support_repository.dart';

class GetSupportConversationUseCase {
  final SupportRepository _repository;

  GetSupportConversationUseCase(this._repository);

  Future<Either<ApiFailure, SupportConversation?>> execute() {
    return _repository.getConversation();
  }
}

class SendSupportMessageUseCase {
  final SupportRepository _repository;

  SendSupportMessageUseCase(this._repository);

  Future<Either<ApiFailure, SupportSendResult>> execute(String text) {
    return _repository.sendMessage(text);
  }
}

class MarkSupportReadUseCase {
  final SupportRepository _repository;

  MarkSupportReadUseCase(this._repository);

  Future<Either<ApiFailure, void>> execute() {
    return _repository.markRead();
  }
}
