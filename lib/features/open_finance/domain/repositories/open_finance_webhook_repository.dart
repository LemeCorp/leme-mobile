import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../entities/open_finance_webhook_credentials.dart';

/// Credenciais do webhook do Pluggy: a API guarda só o hash; o token fica no
/// aparelho, no armazenamento seguro.
abstract class OpenFinanceWebhookRepository {
  /// Usuário ainda não entrou no Open Finance (HTTP 409).
  static const noLoginStatus = 409;

  /// Senha errada (403) ou excesso de tentativas (429) em [verifyPassword].
  static const wrongPasswordStatus = 403;
  static const tooManyAttemptsStatus = 429;

  Future<Either<ApiFailure, OpenFinanceWebhookInfo>> getInfo();

  /// Gera um token novo; o anterior deixa de funcionar. O token fica salvo no
  /// aparelho antes de a função devolver.
  Future<Either<ApiFailure, OpenFinanceWebhookCredentials>> generate();

  Future<Either<ApiFailure, Unit>> verifyPassword(String password);

  /// Token guardado neste aparelho, se houver.
  Future<String?> readLocalToken();

  /// Fingerprint (12 primeiros caracteres do SHA-256) do token guardado.
  Future<String?> readLocalFingerprint();

  Future<void> clearLocalToken();
}
