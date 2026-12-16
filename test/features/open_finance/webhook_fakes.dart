import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/open_finance/data/datasources/open_finance_webhook_datasource.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_webhook_credentials.dart';
import 'package:finance_app_mobile/features/open_finance/domain/repositories/open_finance_webhook_repository.dart';
import 'package:fpdart/fpdart.dart';

const fakeWebhookUrl = 'https://api.leme.app/webhooks/pluggy/user-1';

OpenFinanceWebhookInfo fakeWebhookInfo({
  bool hasCredentials = false,
  String? fingerprint,
  String? webhookUrl = fakeWebhookUrl,
}) => OpenFinanceWebhookInfo(
  hasCredentials: hasCredentials,
  fingerprint: fingerprint,
  webhookUrl: webhookUrl,
);

/// Repositório em memória: a "API" e o aparelho são campos do teste.
class FakeOpenFinanceWebhookRepository implements OpenFinanceWebhookRepository {
  FakeOpenFinanceWebhookRepository({
    OpenFinanceWebhookInfo? info,
    this.localToken,
  }) : info = info ?? fakeWebhookInfo();

  /// O que a API diz hoje; some com o token novo quando alguém gera.
  OpenFinanceWebhookInfo info;
  String? localToken;

  /// Quando preenchida, `getInfo`/`generate` falham com ela.
  ApiFailure? infoFailure;
  ApiFailure? generateFailure;

  /// Senhas aceitas; a 429 vem de [tooManyAttempts].
  String validPassword = 'senha-certa';
  bool tooManyAttempts = false;

  int generated = 0;
  int clears = 0;
  final passwordsTried = <String>[];

  /// Token devolvido pela próxima geração.
  String nextToken = 'a' * 64;

  @override
  Future<Either<ApiFailure, OpenFinanceWebhookInfo>> getInfo() async {
    final failure = infoFailure;
    return failure != null ? Left(failure) : Right(info);
  }

  @override
  Future<Either<ApiFailure, OpenFinanceWebhookCredentials>> generate() async {
    final failure = generateFailure;
    if (failure != null) return Left(failure);
    generated++;
    final token = nextToken;
    localToken = token;
    info = fakeWebhookInfo(
      hasCredentials: true,
      fingerprint: OpenFinanceWebhookLocalDataSource.fingerprintOf(token),
      webhookUrl: info.webhookUrl,
    );
    return Right(OpenFinanceWebhookCredentials(token: token, info: info));
  }

  @override
  Future<Either<ApiFailure, Unit>> verifyPassword(String password) async {
    passwordsTried.add(password);
    if (tooManyAttempts) {
      return const Left(
        ApiFailure(
          'Muitas tentativas. Tente de novo em instantes.',
          statusCode: 429,
        ),
      );
    }
    if (password != validPassword) {
      return const Left(ApiFailure('Senha incorreta.', statusCode: 403));
    }
    return const Right(unit);
  }

  @override
  Future<String?> readLocalToken() async => localToken;

  @override
  Future<String?> readLocalFingerprint() async {
    final token = localToken;
    return token == null
        ? null
        : OpenFinanceWebhookLocalDataSource.fingerprintOf(token);
  }

  @override
  Future<void> clearLocalToken() async {
    clears++;
    localToken = null;
  }
}
