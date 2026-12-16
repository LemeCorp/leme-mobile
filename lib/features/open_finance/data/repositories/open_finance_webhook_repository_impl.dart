import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/open_finance_webhook_credentials.dart';
import '../../domain/repositories/open_finance_webhook_repository.dart';
import '../datasources/open_finance_webhook_datasource.dart';

class OpenFinanceWebhookRepositoryImpl implements OpenFinanceWebhookRepository {
  final OpenFinanceWebhookRemoteDataSource _remote;
  final OpenFinanceWebhookLocalDataSource _local;
  final String? Function() _apiUrl;

  /// [apiUrl] devolve o `API_URL` do `.env`; só testes passam outra coisa.
  OpenFinanceWebhookRepositoryImpl(
    this._remote,
    this._local, {
    String? Function()? apiUrl,
  }) : _apiUrl = apiUrl ?? _envApiUrl;

  static String? _envApiUrl() {
    try {
      return dotenv.env['API_URL'];
    } on Object {
      return null;
    }
  }

  /// Quando a API não manda o endereço, monta com o `API_URL`, mas só se for
  /// HTTPS e público: o Pluggy não chama localhost nem HTTP.
  static String? fallbackWebhookUrl(String? apiUrl, String userId) {
    final uri = Uri.tryParse((apiUrl ?? '').trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    final host = uri.host.toLowerCase();
    if (host == 'localhost' ||
        host.endsWith('.localhost') ||
        host.endsWith('.local') ||
        host == '0.0.0.0' ||
        host == '::1' ||
        host == '[::1]' ||
        RegExp(r'^127\.').hasMatch(host) ||
        RegExp(r'^10\.').hasMatch(host) ||
        RegExp(r'^192\.168\.').hasMatch(host) ||
        RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(host)) {
      return null;
    }
    final base = uri.toString().replaceFirst(RegExp(r'/+$'), '');
    return '$base/webhooks/pluggy/$userId';
  }

  @override
  Future<Either<ApiFailure, OpenFinanceWebhookInfo>> getInfo() =>
      _run(() async {
        final model = await _remote.getInfo();
        return model.toEntity(fallbackUrl: await _fallbackUrl());
      }, fallback: 'Não foi possível carregar as credenciais do webhook.');

  @override
  Future<Either<ApiFailure, OpenFinanceWebhookCredentials>> generate() =>
      _run(() async {
        final model = await _remote.generate();
        await _local.save(model.token);
        return OpenFinanceWebhookCredentials(
          token: model.token,
          info: model.info.toEntity(fallbackUrl: await _fallbackUrl()),
        );
      }, fallback: 'Não foi possível gerar as credenciais do webhook.');

  @override
  Future<Either<ApiFailure, Unit>> verifyPassword(String password) async {
    try {
      await _remote.verifyPassword(password);
      return const Right(unit);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == OpenFinanceWebhookRepository.wrongPasswordStatus) {
        return const Left(ApiFailure('Senha incorreta.', statusCode: 403));
      }
      if (status == OpenFinanceWebhookRepository.tooManyAttemptsStatus) {
        return const Left(
          ApiFailure(
            'Muitas tentativas. Tente de novo em instantes.',
            statusCode: 429,
          ),
        );
      }
      return Left(
        _failure(error, 'Não foi possível confirmar a senha. Tente de novo.'),
      );
    } catch (error) {
      return Left(
        ApiFailure.from(
          error,
          fallback: 'Não foi possível confirmar a senha. Tente de novo.',
        ),
      );
    }
  }

  @override
  Future<String?> readLocalToken() => _local.readToken();

  @override
  Future<String?> readLocalFingerprint() => _local.readFingerprint();

  @override
  Future<void> clearLocalToken() => _local.clear();

  Future<String?> _fallbackUrl() async =>
      fallbackWebhookUrl(_apiUrl(), await _remote.userId());

  /// Mantém o status HTTP mesmo quando a resposta não traz corpo.
  static ApiFailure _failure(Object error, String fallback) {
    final failure = ApiFailure.from(error, fallback: fallback);
    if (failure.statusCode != null || error is! DioException) return failure;
    return ApiFailure(
      failure.message,
      code: failure.code,
      statusCode: error.response?.statusCode,
    );
  }

  Future<Either<ApiFailure, T>> _run<T>(
    Future<T> Function() action, {
    required String fallback,
  }) async {
    try {
      return Right(await action());
    } catch (error) {
      return Left(_failure(error, fallback));
    }
  }
}
