import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/features/open_finance/data/datasources/open_finance_webhook_datasource.dart';
import 'package:finance_app_mobile/features/open_finance/data/repositories/open_finance_webhook_repository_impl.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

const _path = '/users/user-1/open-finance/webhook-credentials';
const _tokenKey = 'open_finance_webhook_token:user-1';
const _fingerprintKey = 'open_finance_webhook_fingerprint:user-1';

/// API do Leme em memória, só com as rotas do webhook.
class _FakeLemeApi implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  /// Resposta fixa da próxima chamada: (status, corpo, cabeçalhos).
  (int, Object?)? next;
  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    requests.add(options);
    final (status, body) = next ?? _handle(options);
    next = null;
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  (int, Object?) _handle(RequestOptions options) {
    if (options.path == _path && options.method == 'GET') {
      return (
        200,
        {
          'hasCredentials': true,
          'fingerprint': 'ba7816bf8f01',
          'webhookUrl': 'https://api.leme.app/webhooks/pluggy/user-1',
          'headerName': 'X-Leme-Webhook-Token',
          'event': 'transactions/created',
        },
      );
    }
    if (options.path == _path && options.method == 'POST') {
      return (
        201,
        {
          'token': 'abc',
          'fingerprint': 'ba7816bf8f01',
          'webhookUrl': null,
          'headerName': 'X-Leme-Webhook-Token',
          'event': 'transactions/created',
        },
      );
    }
    if (options.path == '/users/user-1/verify-password') {
      return (
        (options.data as Map)['password'] == 'certa' ? 204 : 403,
        {'message': 'Senha incorreta.'},
      );
    }
    return (404, {'message': 'Not found'});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeLemeApi api;
  late OpenFinanceWebhookRepositoryImpl repository;
  late OpenFinanceWebhookLocalDataSource local;
  String? apiUrl;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'user_id': 'user-1'});
    apiUrl = 'https://api.leme.app/api';
    api = _FakeLemeApi();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
      ..httpClientAdapter = api;
    const storage = FlutterSecureStorage();
    local = OpenFinanceWebhookLocalDataSource(storage);
    repository = OpenFinanceWebhookRepositoryImpl(
      OpenFinanceWebhookRemoteDataSource(dio, storage),
      local,
      apiUrl: () => apiUrl,
    );
  });

  group('credenciais na API', () {
    test('consultar usa GET e lê todos os campos', () async {
      final info = (await repository.getInfo()).getOrElse(
        (f) => fail(f.message),
      );

      final request = api.requests.single;
      expect(request.method, 'GET');
      expect(request.path, _path);
      expect(info.hasCredentials, isTrue);
      expect(info.fingerprint, 'ba7816bf8f01');
      expect(info.webhookUrl, 'https://api.leme.app/webhooks/pluggy/user-1');
      expect(info.headerName, 'X-Leme-Webhook-Token');
      expect(info.event, 'transactions/created');
    });

    test('sem credenciais: fingerprint e URL vêm nulos', () async {
      api.next = (
        200,
        {
          'hasCredentials': false,
          'fingerprint': null,
          'webhookUrl': null,
          'headerName': 'X-Leme-Webhook-Token',
          'event': 'transactions/created',
        },
      );

      final info = (await repository.getInfo()).getOrElse(
        (f) => fail(f.message),
      );

      expect(info.hasCredentials, isFalse);
      expect(info.fingerprint, isNull);
      // Sem URL da API, monta pelo API_URL do .env (HTTPS e público).
      expect(
        info.webhookUrl,
        'https://api.leme.app/api/webhooks/pluggy/user-1',
      );
    });

    test('o API_URL local ou sem HTTPS não vira endereço de webhook', () async {
      for (final url in [
        'http://localhost:3000/api',
        'https://localhost/api',
        'http://api.leme.app/api',
        'https://192.168.0.10/api',
        'https://127.0.0.1/api',
        '',
        null,
      ]) {
        apiUrl = url;
        api.next = (200, {'hasCredentials': false, 'webhookUrl': null});

        final info = (await repository.getInfo()).getOrElse(
          (f) => fail(f.message),
        );

        expect(info.webhookUrl, isNull, reason: '$url');
      }
    });

    test('409 chega com a mensagem da API e o status', () async {
      api.next = (
        409,
        {
          'message':
              'Entre no Open Finance antes de gerar as credenciais do webhook.',
        },
      );

      final failure = (await repository.getInfo()).getLeft().toNullable()!;

      expect(failure.statusCode, 409);
      expect(
        failure.message,
        'Entre no Open Finance antes de gerar as credenciais do webhook.',
      );
    });

    test('sem rede devolve falha de rede', () async {
      api.offline = true;

      final failure = (await repository.getInfo()).getLeft().toNullable()!;

      expect(failure.statusCode, isNull);
      expect(failure.message, contains('Sem conexão'));
    });

    test('gerar usa POST sem corpo e guarda o token no aparelho', () async {
      final credentials = (await repository.generate()).getOrElse(
        (f) => fail(f.message),
      );

      final request = api.requests.single;
      expect(request.method, 'POST');
      expect(request.path, _path);
      expect(request.data, isNull);
      expect(credentials.token, 'abc');
      expect(credentials.info.fingerprint, 'ba7816bf8f01');
      expect(credentials.info.hasCredentials, isTrue);

      const storage = FlutterSecureStorage();
      expect(await storage.read(key: _tokenKey), 'abc');
      expect(await storage.read(key: _fingerprintKey), 'ba7816bf8f01');
    });

    test('gerar com erro não guarda nada no aparelho', () async {
      api.next = (409, {'message': 'Entre no Open Finance antes.'});

      final failure = (await repository.generate()).getLeft().toNullable()!;

      expect(failure.statusCode, 409);
      expect(await const FlutterSecureStorage().read(key: _tokenKey), isNull);
    });

    test('resposta sem token é erro, sem guardar nada', () async {
      api.next = (201, {'fingerprint': 'ba7816bf8f01'});

      expect((await repository.generate()).isLeft(), isTrue);
      expect(await const FlutterSecureStorage().read(key: _tokenKey), isNull);
    });
  });

  group('senha da conta', () {
    test('senha certa: 204 na rota do usuário', () async {
      final result = await repository.verifyPassword('certa');

      expect(result.isRight(), isTrue);
      final request = api.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/users/user-1/verify-password');
      expect(request.data, {'password': 'certa'});
    });

    test('senha errada: 403 vira "Senha incorreta."', () async {
      final failure = (await repository.verifyPassword(
        'errada',
      )).getLeft().toNullable()!;

      expect(failure.statusCode, 403);
      expect(failure.message, 'Senha incorreta.');
    });

    test('excesso de tentativas: 429 mesmo sem corpo', () async {
      api.next = (429, null);

      final failure = (await repository.verifyPassword(
        'qualquer',
      )).getLeft().toNullable()!;

      expect(failure.statusCode, 429);
      expect(failure.message, 'Muitas tentativas. Tente de novo em instantes.');
    });

    test('a falha não repete a senha digitada', () async {
      final failure = (await repository.verifyPassword(
        'segredo-digitado',
      )).getLeft().toNullable()!;

      expect(failure.message, isNot(contains('segredo-digitado')));
    });
  });

  group('token guardado no aparelho', () {
    test('o fingerprint é o começo do SHA-256 do token', () {
      // SHA-256 de "abc" começa com ba7816bf8f01.
      expect(
        OpenFinanceWebhookLocalDataSource.fingerprintOf('abc'),
        'ba7816bf8f01',
      );
    });

    test('lê o token e calcula o fingerprint dele', () async {
      FlutterSecureStorage.setMockInitialValues({
        'user_id': 'user-1',
        _tokenKey: 'abc',
      });

      expect(await repository.readLocalToken(), 'abc');
      expect(await repository.readLocalFingerprint(), 'ba7816bf8f01');
    });

    test('sem token guardado, nada a ler', () async {
      expect(await repository.readLocalToken(), isNull);
      expect(await repository.readLocalFingerprint(), isNull);
    });

    test('cada usuário tem a sua chave', () async {
      FlutterSecureStorage.setMockInitialValues({
        'user_id': 'user-1',
        'open_finance_webhook_token:user-2': 'do-outro',
      });

      expect(await repository.readLocalToken(), isNull);
    });

    test('apagar remove token e fingerprint', () async {
      await local.save('abc');

      await repository.clearLocalToken();

      const storage = FlutterSecureStorage();
      expect(await storage.read(key: _tokenKey), isNull);
      expect(await storage.read(key: _fingerprintKey), isNull);
      expect(await storage.read(key: 'user_id'), 'user-1');
    });
  });
}
