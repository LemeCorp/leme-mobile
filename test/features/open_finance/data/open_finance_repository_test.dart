import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/features/open_finance/data/datasources/open_finance_local_datasource.dart';
import 'package:finance_app_mobile/features/open_finance/data/datasources/open_finance_remote_datasource.dart';
import 'package:finance_app_mobile/features/open_finance/data/repositories/open_finance_repository_impl.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_credentials.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_sync.dart';
import 'package:finance_app_mobile/features/open_finance/domain/repositories/open_finance_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

const _credentials = OpenFinanceCredentials(
  clientId: 'client-1',
  clientSecret: 'secret-1',
);

Map<String, dynamic> _checkingJson(String itemId) => {
  'id': 'acc-$itemId-checking',
  'itemId': itemId,
  'type': 'BANK',
  'subtype': 'CHECKING_ACCOUNT',
  'name': 'Conta Corrente',
  'marketingName': 'NuConta',
  'number': '1234567-8',
  'balance': 1520.75,
  'currencyCode': 'BRL',
  'updatedAt': '2026-11-10T08:00:00.000Z',
  'bankData': {'transferNumber': '0001/1234567-8', 'closingBalance': 1520.75},
};

Map<String, dynamic> _creditJson(String itemId) => {
  'id': 'acc-$itemId-credit',
  'itemId': itemId,
  'type': 'CREDIT',
  'subtype': 'CREDIT_CARD',
  'name': 'Mastercard Black',
  'marketingName': null,
  'number': '4321',
  'balance': 830.1,
  'currencyCode': 'BRL',
  'owner': 'LUCAS TESTE',
  'creditData': {
    'level': 'BLACK',
    'brand': 'MASTERCARD',
    'balanceCloseDate': '2026-11-03',
    'balanceDueDate': '2026-11-10T00:00:00.000Z',
    'creditLimit': 5000,
    'availableCreditLimit': 4169.9,
    'minimumPayment': 124.52,
    'isLimitFlexible': false,
    'status': 'ACTIVE',
    'holderType': 'MAIN',
  },
};

Map<String, dynamic> _transactionJson(String id, double amount) => {
  'id': id,
  'accountId': 'acc-1',
  'description': 'IFOOD *RESTAURANTE',
  'amount': amount,
  'date': '2026-11-10T00:00:00.000Z',
  'type': amount > 0 ? 'CREDIT' : 'DEBIT',
  'status': 'PENDING',
  'categoryId': '11010000',
  'category': 'Restaurants',
  'operationType': 'PIX',
  'paymentData': {
    'paymentMethod': 'PIX',
    'payer': {
      'documentNumber': {'type': 'CPF', 'value': '123.456.789-00'},
    },
    'receiver': {
      'documentNumber': {'type': 'CNPJ', 'value': '12.345.678/0001-90'},
    },
  },
  'creditCardMetadata': {'installmentNumber': 2, 'totalInstallments': 3},
};

/// Servidor do Pluggy em memória: só aceita tokens que ele mesmo emitiu.
class _FakePluggy implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final items = <String, List<Map<String, dynamic>>>{};
  final validKeys = <String>{};
  int issued = 0;
  bool rejectCredentials = false;

  /// Recusa todo token, até os recém-emitidos.
  bool rejectKeys = false;

  /// Sem internet: nenhuma requisição chega ao Pluggy.
  bool offline = false;

  Iterable<RequestOptions> get authRequests =>
      requests.where((request) => request.path == '/auth');

  (int, Object?) _handle(RequestOptions request) {
    if (request.path == '/auth') {
      if (rejectCredentials) {
        return (
          401,
          {
            'code': 401,
            'codeDescription': 'CLIENT_KEYS_UNAUTHORIZED',
            'message': 'Unauthorized',
          },
        );
      }
      final key = 'api-key-${++issued}';
      validKeys.add(key);
      return (200, {'apiKey': key});
    }
    if (rejectKeys || !validKeys.contains(request.headers['X-API-KEY'])) {
      return (401, {'code': 401, 'message': 'Unauthorized'});
    }
    if (request.path.startsWith('/items/')) {
      final id = request.path.substring('/items/'.length);
      if (!items.containsKey(id)) {
        return (
          404,
          {
            'code': 404,
            'codeDescription': 'ITEM_NOT_FOUND',
            'message': 'Item not found',
          },
        );
      }
      return (
        200,
        {
          'id': id,
          'status': 'UPDATED',
          'lastUpdatedAt': '2026-11-12T09:30:00.000Z',
          'connector': {
            'id': 200,
            'name': 'MeuPluggy',
            'primaryColor': 'ef294b',
          },
        },
      );
    }
    if (request.path == '/accounts') {
      final results = items[request.queryParameters['itemId']] ?? [];
      return (
        200,
        {
          'total': results.length,
          'totalPages': 1,
          'page': 1,
          'results': results,
        },
      );
    }
    if (request.path == '/v2/transactions') {
      // Duas páginas: a primeira manda o cursor da segunda.
      final second = request.queryParameters['after'] == 'pagina 2';
      return (
        200,
        {
          'results': [
            second
                ? _transactionJson('tx-2', -35)
                : _transactionJson('tx-1', 42.9),
          ],
          'next': second
              ? null
              : '?accountId=${request.queryParameters['accountId']}&after=pagina%202',
        },
      );
    }
    if (request.path == '/bills') {
      return (
        200,
        {
          'page': 1,
          'totalPages': 1,
          'total': 2,
          'results': [
            {
              'id': 'bill-aberta',
              'dueDate': '2026-12-10T00:00:00.000Z',
              'totalAmount': 830.1,
              'totalAmountCurrencyCode': 'BRL',
              'financeCharges': <Object?>[],
              'payments': <Object?>[],
            },
            {
              'id': 'bill-nov',
              'dueDate': '2026-11-10T00:00:00.000Z',
              'billClosingDate': '2026-11-03T00:00:00.000Z',
              'totalAmount': 1083.31,
              'totalAmountCurrencyCode': 'BRL',
              'minimumPaymentAmount': 162.49,
              'financeCharges': [
                {'id': 'iof', 'type': 'IOF', 'amount': 3.12},
              ],
              'payments': <Object?>[],
            },
          ],
        },
      );
    }
    if (request.path == '/categories') {
      final page = request.queryParameters['page'] as int? ?? 1;
      return (
        200,
        {
          'page': page,
          'totalPages': 2,
          'total': 2,
          'results': [
            page == 1
                ? {
                    'id': '11000000',
                    'description': 'Food and drinks',
                    'descriptionTranslated': 'Alimentação',
                  }
                : {
                    'id': '11010000',
                    'description': 'Restaurants',
                    'descriptionTranslated': 'Restaurantes',
                    'parentId': '11000000',
                    'parentDescription': 'Food and drinks',
                  },
          ],
        },
      );
    }
    return (404, {'code': 404, 'message': 'Not found'});
  }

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
    final (status, body) = _handle(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakePluggy pluggy;
  late DateTime now;
  late OpenFinanceRepositoryImpl repository;
  const storage = FlutterSecureStorage();

  OpenFinanceRepositoryImpl buildRepository() {
    final dio = Dio(BaseOptions(baseUrl: OpenFinanceRemoteDataSource.baseUrl))
      ..httpClientAdapter = pluggy;
    return OpenFinanceRepositoryImpl(
      OpenFinanceRemoteDataSource(dio),
      OpenFinanceLocalDataSource(storage),
      now: () => now,
    );
  }

  Future<Map<String, dynamic>?> cachedApiKey() async {
    final raw = await storage.read(key: OpenFinanceLocalDataSource.apiKeyKey);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>?> savedCredentials() async {
    final raw = await storage.read(
      key: OpenFinanceLocalDataSource.credentialsKey,
    );
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<List<dynamic>?> savedItemIds() async {
    final raw = await storage.read(
      key: '${OpenFinanceLocalDataSource.itemIdsKeyPrefix}client-1',
    );
    return raw == null ? null : jsonDecode(raw) as List<dynamic>;
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    pluggy = _FakePluggy()
      ..items['item-1'] = [_checkingJson('item-1'), _creditJson('item-1')]
      ..items['item-2'] = [_checkingJson('item-2')];
    now = DateTime.utc(2026, 11, 13, 12);
    repository = buildRepository();
  });

  group('authenticate', () {
    test(
      'troca Client ID e Client Secret por um token e guarda em cache',
      () async {
        final result = await repository.authenticate(_credentials);

        expect(result.isRight(), isTrue);
        final auth = pluggy.authRequests.single;
        expect(auth.method, 'POST');
        expect(auth.data, {'clientId': 'client-1', 'clientSecret': 'secret-1'});
        expect(await cachedApiKey(), {
          'apiKey': 'api-key-1',
          'clientId': 'client-1',
          'expiresAt': '2026-11-13T14:00:00.000Z',
        });
      },
    );

    test(
      'credenciais recusadas viram mensagem em português, sem cache',
      () async {
        pluggy.rejectCredentials = true;

        final result = await repository.authenticate(_credentials);

        final failure = result.getLeft().toNullable()!;
        expect(failure.message, 'Client ID ou Client Secret inválidos.');
        expect(failure.code, 'CLIENT_KEYS_UNAUTHORIZED');
        expect(failure.statusCode, 401);
        expect(await cachedApiKey(), isNull);
        expect(await savedCredentials(), isNull);
      },
    );

    test('guarda o login no aparelho para entrar sozinho depois', () async {
      await repository.authenticate(_credentials);

      expect(await savedCredentials(), {
        'clientId': 'client-1',
        'clientSecret': 'secret-1',
      });
    });
  });

  group('sessão guardada', () {
    test('ao reabrir o app, retoma o login e usa o token do cache', () async {
      await repository.authenticate(_credentials);
      await repository.linkItem('item-1');

      final reopened = buildRepository();
      final restored = await reopened.restoreSession();
      final banks = await reopened.getLinkedBanks();

      expect(restored.toNullable()?.clientId, 'client-1');
      expect(restored.toNullable()?.clientSecret, 'secret-1');
      expect(banks.getOrElse((f) => fail(f.message)).single.itemId, 'item-1');
      expect(pluggy.authRequests, hasLength(1));
    });

    test('token vencido é renovado sozinho com o login guardado', () async {
      await repository.authenticate(_credentials);
      await repository.linkItem('item-1');
      now = now.add(const Duration(hours: 3));

      final banks = await buildRepository().getLinkedBanks();

      expect(banks.isRight(), isTrue);
      expect(pluggy.authRequests, hasLength(2));
      expect(pluggy.authRequests.last.data, {
        'clientId': 'client-1',
        'clientSecret': 'secret-1',
      });
    });

    test(
      'Pluggy recusa o login guardado: a sessão acaba, os bancos ficam',
      () async {
        await repository.authenticate(_credentials);
        await repository.linkItem('item-1');
        now = now.add(const Duration(hours: 3));
        pluggy.rejectCredentials = true;

        final result = await repository.getLinkedBanks();

        expect(
          result.getLeft().toNullable()!.code,
          OpenFinanceRepository.sessionExpiredCode,
        );
        expect(await savedCredentials(), isNull);
        expect(await cachedApiKey(), isNull);
        expect(await savedItemIds(), ['item-1']);
        expect((await repository.restoreSession()).isLeft(), isTrue);
      },
    );

    test('token recusado mesmo depois de renovado encerra a sessão', () async {
      await repository.authenticate(_credentials);
      await repository.linkItem('item-1');
      pluggy.rejectKeys = true;

      final result = await repository.getLinkedBanks();

      expect(
        result.getLeft().toNullable()!.code,
        OpenFinanceRepository.sessionExpiredCode,
      );
      expect(await savedCredentials(), isNull);
    });

    test('sem internet, o login continua guardado', () async {
      await repository.authenticate(_credentials);
      await repository.linkItem('item-1');
      now = now.add(const Duration(hours: 3));
      pluggy.offline = true;

      final result = await repository.getLinkedBanks();

      final failure = result.getLeft().toNullable()!;
      expect(failure.code, isNot(OpenFinanceRepository.sessionExpiredCode));
      expect(failure.message, contains('Sem conexão'));
      expect(await savedCredentials(), isNotNull);
    });

    test(
      'o logout do app, que apaga o armazenamento, encerra a sessão',
      () async {
        await repository.authenticate(_credentials);
        await storage.deleteAll();

        final result = await repository.getLinkedBanks();

        expect(
          result.getLeft().toNullable()!.code,
          OpenFinanceRepository.sessionExpiredCode,
        );
      },
    );
  });

  group('linkItem', () {
    test('usa o token do cache, sem chamar /auth de novo', () async {
      await repository.authenticate(_credentials);

      await repository.linkItem('item-1');

      expect(pluggy.authRequests, hasLength(1));
      final dataRequests = pluggy.requests.where((r) => r.path != '/auth');
      expect(dataRequests.map((r) => r.path), ['/items/item-1', '/accounts']);
      expect(
        dataRequests.map((r) => r.headers['X-API-KEY']),
        everyElement('api-key-1'),
      );
      expect(dataRequests.last.queryParameters, {'itemId': 'item-1'});
    });

    test('agrupa as contas no banco, com o conector e tudo da conta', () async {
      await repository.authenticate(_credentials);

      final bank = (await repository.linkItem(
        'item-1',
      )).getOrElse((failure) => fail(failure.message));

      expect(bank.itemId, 'item-1');
      // Pelo MeuPluggy, o banco sai das contas ("NuConta").
      expect(bank.name, 'Nubank');
      expect(bank.connectorName, 'MeuPluggy');
      expect(bank.primaryColor, '820ad1');
      expect(bank.status, 'UPDATED');
      expect(bank.lastUpdatedAt, DateTime.utc(2026, 11, 12, 9, 30));
      expect(bank.accountsBalance, 1520.75);
      expect(bank.creditCardsBalance, 830.1);

      final [checking, credit] = bank.accounts;
      expect(checking.displayName, 'NuConta');
      expect(checking.name, 'Conta Corrente');
      expect(checking.type, OpenFinanceAccountType.checking);
      expect(checking.number, '1234567-8');
      expect(checking.updatedAt, DateTime.utc(2026, 11, 10, 8));
      expect(checking.bankData?.transferNumber, '0001/1234567-8');
      expect(checking.bankData?.closingBalance, 1520.75);
      expect(checking.raw['subtype'], 'CHECKING_ACCOUNT');

      expect(credit.displayName, 'Mastercard Black');
      expect(credit.type, OpenFinanceAccountType.creditCard);
      expect(credit.lastDigits, '4321');
      expect(credit.owner, 'LUCAS TESTE');
      final creditData = credit.creditData!;
      expect(creditData.brand, 'MASTERCARD');
      expect(creditData.level, 'BLACK');
      expect(creditData.minimumPayment, 124.52);
      expect(creditData.usedCreditLimit, closeTo(830.1, 0.001));
      // Dias, não instantes: não podem voltar um dia no fuso do Brasil.
      expect(creditData.balanceCloseDate, DateTime(2026, 11, 3));
      expect(creditData.balanceDueDate, DateTime(2026, 11, 10));

      expect(await savedItemIds(), ['item-1']);
    });

    test('token vencido é renovado antes da consulta', () async {
      await repository.authenticate(_credentials);
      now = now.add(const Duration(hours: 2));

      final result = await repository.linkItem('item-1');

      expect(result.isRight(), isTrue);
      expect(pluggy.authRequests, hasLength(2));
      expect(pluggy.requests.last.headers['X-API-KEY'], 'api-key-2');
      expect((await cachedApiKey())!['apiKey'], 'api-key-2');
    });

    test(
      'token recusado pelo Pluggy é renovado e a consulta, repetida',
      () async {
        await repository.authenticate(_credentials);
        pluggy.validKeys.clear();

        final result = await repository.linkItem('item-1');

        expect(result.isRight(), isTrue);
        expect(pluggy.authRequests, hasLength(2));
      },
    );

    test('banco que não existe no Pluggy não é guardado', () async {
      await repository.authenticate(_credentials);

      final result = await repository.linkItem('nao-existe');

      final failure = result.getLeft().toNullable()!;
      expect(
        failure.message,
        'Banco vinculado não encontrado. Confira o ID no Pluggy.',
      );
      expect(failure.code, 'ITEM_NOT_FOUND');
      expect(await savedItemIds(), isNull);
    });

    test('banco ainda sem contas não é guardado', () async {
      pluggy.items['item-vazio'] = [];
      await repository.authenticate(_credentials);

      final result = await repository.linkItem('item-vazio');

      expect(
        result.getLeft().toNullable()!.code,
        OpenFinanceRepository.noAccountsCode,
      );
      expect(await savedItemIds(), isNull);
    });
  });

  group('getLinkedBanks', () {
    test('traz cada banco guardado com as suas contas', () async {
      await repository.authenticate(_credentials);
      await repository.linkItem('item-1');
      await repository.linkItem('item-2');

      final banks = (await repository.getLinkedBanks()).getOrElse(
        (failure) => fail(failure.message),
      );

      expect(banks.map((bank) => bank.itemId), ['item-1', 'item-2']);
      expect(banks.first.accounts.map((account) => account.id), [
        'acc-item-1-checking',
        'acc-item-1-credit',
      ]);
      expect(banks.last.accounts.map((account) => account.id), [
        'acc-item-2-checking',
      ]);
    });

    test('esquece o banco que sumiu do Pluggy', () async {
      await repository.authenticate(_credentials);
      await repository.linkItem('item-1');
      await repository.linkItem('item-2');
      pluggy.items.remove('item-1');

      final banks = (await repository.getLinkedBanks()).getOrElse(
        (failure) => fail(failure.message),
      );

      expect(banks.map((bank) => bank.itemId), ['item-2']);
      expect(await savedItemIds(), ['item-2']);
    });

    test('os bancos guardados são de cada Client ID', () async {
      await repository.authenticate(_credentials);
      await repository.linkItem('item-1');

      await repository.authenticate(
        const OpenFinanceCredentials(clientId: 'client-2', clientSecret: 's'),
      );
      final banks = (await repository.getLinkedBanks()).getOrElse(
        (failure) => fail(failure.message),
      );

      expect(banks, isEmpty);
    });

    test('sem login, pede para entrar de novo', () async {
      final result = await repository.getLinkedBanks();

      expect(
        result.getLeft().toNullable()!.code,
        OpenFinanceRepository.sessionExpiredCode,
      );
      expect(pluggy.requests, isEmpty);
    });
  });

  test('unlinkItem tira o banco da lista guardada', () async {
    await repository.authenticate(_credentials);
    await repository.linkItem('item-1');
    await repository.linkItem('item-2');

    final result = await repository.unlinkItem('item-1');

    expect(result.isRight(), isTrue);
    expect(await savedItemIds(), ['item-2']);
  });

  group('transações e categorias', () {
    test('busca as transações do mês pelo /v2, seguindo o cursor', () async {
      await repository.authenticate(_credentials);

      final transactions = (await repository.getTransactions(
        'acc-1',
        from: DateTime(2026, 11),
        to: DateTime(2026, 11, 14),
      )).getOrElse((f) => fail(f.message));

      expect(transactions.map((t) => t.id), ['tx-1', 'tx-2']);
      final requests = pluggy.requests.where(
        (r) => r.path == '/v2/transactions',
      );
      expect(requests.first.queryParameters, {
        'accountId': 'acc-1',
        'dateFrom': '2026-11-01',
        'dateTo': '2026-11-14',
      });
      // Só o valor de `after`, decodificado, nunca o `next` inteiro.
      expect(requests.last.queryParameters['after'], 'pagina 2');
    });

    test('lê a transação: dia em UTC, Pix, documentos e parcela', () async {
      await repository.authenticate(_credentials);

      final [first, _] = (await repository.getTransactions(
        'acc-1',
        from: DateTime(2026, 11),
        to: DateTime(2026, 11, 14),
      )).getOrElse((f) => fail(f.message));

      expect(first.date, DateTime(2026, 11, 10));
      expect(first.amount, 42.9);
      expect(first.status, 'PENDING');
      expect(first.categoryId, '11010000');
      expect(first.paymentMethod, 'PIX');
      expect(first.payerDocument, '12345678900');
      expect(first.receiverDocument, '12345678000190');
      expect(first.isSamePersonTransfer, isFalse);
      expect(first.installmentNumber, 2);
      expect(first.totalInstallments, 3);
    });

    test('faturas do cartão: total oficial, fechamento e encargos', () async {
      await repository.authenticate(_credentials);

      final bills = (await repository.getBills(
        'acc-1',
      )).getOrElse((f) => fail(f.message));

      final request = pluggy.requests.singleWhere((r) => r.path == '/bills');
      expect(request.queryParameters['accountId'], 'acc-1');
      expect(bills.map((b) => b.id), ['bill-aberta', 'bill-nov']);
      expect(bills.first.closeDate, isNull);
      expect(bills.last.closeDate, DateTime(2026, 11, 3));
      expect(bills.last.totalAmount, 1083.31);
      expect(bills.last.minimumPayment, 162.49);
      expect(bills.last.financeCharges, 3.12);
    });

    test('categorias: todas as páginas, uma vez por sessão', () async {
      await repository.authenticate(_credentials);

      final categories = (await repository.getCategories()).getOrElse(
        (f) => fail(f.message),
      );
      await repository.getCategories();

      expect(categories.map((c) => c.label), ['Alimentação', 'Restaurantes']);
      expect(categories.last.rootDescription, 'Food and drinks');
      expect(
        pluggy.requests.where((r) => r.path == '/categories'),
        hasLength(2),
      );
    });
  });

  test('a sincronização de cada conta fica guardada no aparelho', () async {
    await repository.saveSyncSettings(
      'acc-1',
      OpenFinanceSyncSettings(
        enabled: true,
        lastSyncAt: DateTime.utc(2026, 11, 14, 13),
        lastImported: 3,
        cardId: 'card-1',
        cardName: 'Ultraviolet Black',
        periodFrom: DateTime(2026, 11, 5),
        periodTo: DateTime(2026, 12, 5),
      ),
    );
    await repository.saveSyncSettings(
      'acc-2',
      const OpenFinanceSyncSettings(enabled: false),
    );

    final all = (await buildRepository().getSyncSettings()).getOrElse(
      (f) => fail(f.message),
    );

    expect(all.keys, ['acc-1', 'acc-2']);
    final first = all['acc-1']!;
    expect(first.enabled, isTrue);
    expect(first.lastSyncAt, DateTime.utc(2026, 11, 14, 13));
    expect(first.lastImported, 3);
    expect(first.cardId, 'card-1');
    expect(first.cardName, 'Ultraviolet Black');
    expect(first.periodFrom, DateTime(2026, 11, 5));
    expect(first.periodTo, DateTime(2026, 12, 5));
    expect(all['acc-2']!.enabled, isFalse);
  });
}
