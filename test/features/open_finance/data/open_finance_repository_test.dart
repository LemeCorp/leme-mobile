import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finance_app_mobile/features/open_finance/data/datasources/open_finance_remote_datasource.dart';
import 'package:finance_app_mobile/features/open_finance/data/repositories/open_finance_repository_impl.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_credentials.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_statement.dart';
import 'package:finance_app_mobile/features/open_finance/domain/repositories/open_finance_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

const _base = '/users/user-1/open-finance';

final _bankJson = {
  'itemId': 'item-1',
  'name': 'Nubank',
  'connectorName': 'MeuPluggy',
  'primaryColor': '820ad1',
  'status': 'UPDATED',
  'lastUpdatedAt': '2026-11-12T09:30:00.000Z',
  'accounts': [
    {
      'id': 'acc-checking',
      'itemId': 'item-1',
      'type': 'CHECKING',
      'name': 'Conta Corrente',
      'marketingName': 'NuConta',
      'displayName': 'NuConta',
      'productName': 'NuConta',
      'number': '1234567-8',
      'lastDigits': '5678',
      'balance': 1520.75,
      'currencyCode': 'BRL',
      'updatedAt': '2026-11-10T08:00:00.000Z',
      'canSync': true,
      'bankData': {
        'transferNumber': '0001/1234567-8',
        'closingBalance': 1520.75,
      },
      'creditData': null,
      'raw': {'id': 'acc-checking', 'subtype': 'CHECKING_ACCOUNT'},
    },
    {
      'id': 'acc-credit',
      'itemId': 'item-1',
      'type': 'CREDIT_CARD',
      'name': 'ultraviolet-black',
      'marketingName': null,
      'displayName': 'ultraviolet-black',
      'productName': 'Ultraviolet Black',
      'number': '4321',
      'lastDigits': '4321',
      'balance': 830.1,
      'owner': 'LUCAS TESTE',
      'canSync': true,
      'bankData': null,
      'creditData': {
        'level': 'BLACK',
        'brand': 'MASTERCARD',
        'balanceCloseDate': '2026-11-03',
        'balanceDueDate': '2026-11-10',
        'creditLimit': 5000,
        'availableCreditLimit': 4169.9,
        'usedCreditLimit': 830.1,
        'minimumPayment': 124.52,
        'isLimitFlexible': false,
        'status': 'ACTIVE',
        'holderType': 'MAIN',
      },
      'raw': {'id': 'acc-credit'},
    },
  ],
};

final _statementJson = {
  'from': '2026-10-28',
  'to': '2026-11-26',
  'fetchedFrom': '2026-10-27',
  'fetchedCount': 52,
  'billTotal': null,
  'purchases': 5739.17,
  'refunds': 86.98,
  'earlyPayments': 245,
  'fees': 0,
  'payments': 7169.71,
  'total': 5407.19,
  'expensesTotal': 5407.19,
  'leftOutInstallments': 0,
  'items': [
    {
      'id': 'nu-01',
      'date': '2026-11-14',
      'description': 'Compra 01',
      'kind': 'PURCHASE',
      'value': 88,
      'billValue': 88,
      'cardDigits': '8841',
      'isVirtualCard': false,
    },
    {
      'id': 'nu-10',
      'date': '2026-11-10',
      'description': 'Pagamento recebido',
      'kind': 'EARLY_PAYMENT',
      'value': 150,
      'billValue': -150,
      'cardDigits': '8841',
      'isVirtualCard': false,
    },
  ],
  'diagnostics': {'fetched': 52},
  'billCsv': 'date,title,amount',
};

/// API do Leme em memória: responde às rotas do Open Finance.
class _FakeLemeApi implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  /// Resposta para o próximo pedido, no lugar da padrão da rota.
  (int, Object?)? next;

  /// Sem internet: nenhuma requisição chega à API.
  bool offline = false;

  (int, Object?) _handle(RequestOptions request) {
    final path = request.path;
    if (path == '$_base/session') return (200, {'clientId': 'client-1'});
    if (path == '$_base/banks' && request.method == 'GET') {
      return (200, [_bankJson]);
    }
    if (path == '$_base/banks') return (201, _bankJson);
    if (path.startsWith('$_base/banks/')) return (204, null);
    if (path.endsWith('/sync-settings')) {
      return (
        200,
        {
          'enabled': request.method == 'PUT'
              ? (request.data as Map)['enabled']
              : true,
          'lastSyncAt': '2026-11-14T13:00:00.000Z',
          'lastImported': 3,
          'cardId': 'card-1',
          'cardName': 'Ultraviolet Black',
          'periodFrom': '2026-10-28',
          'periodTo': '2026-11-26',
          'linkedCards': ['Ultraviolet Black •••• 8841'],
        },
      );
    }
    if (path.endsWith('/statement')) return (200, _statementJson);
    if (path == '$_base/sync') {
      return (
        200,
        {
          'imported': 3,
          'accounts': [
            {
              'accountId': 'acc-credit',
              'imported': 3,
              'synced': 46,
              'found': 52,
              'from': '2026-10-28',
              'to': '2026-11-26',
              'error': null,
            },
            {
              'accountId': 'acc-checking',
              'imported': 0,
              'synced': 0,
              'found': 0,
              'from': '2026-11-01',
              'to': '2026-11-30',
              'error': 'Não foi possível buscar as transações.',
            },
          ],
        },
      );
    }
    return (404, {'message': 'Not found'});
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

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeLemeApi api;
  late OpenFinanceRepositoryImpl repository;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'user_id': 'user-1'});
    api = _FakeLemeApi();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3000/api'))
      ..httpClientAdapter = api;
    repository = OpenFinanceRepositoryImpl(
      OpenFinanceRemoteDataSource(dio, const FlutterSecureStorage()),
    );
  });

  test('entrar manda o Client ID e o Client Secret para a API', () async {
    final session = (await repository.authenticate(
      const OpenFinanceCredentials(
        clientId: 'client-1',
        clientSecret: 'secret-1',
      ),
    )).getOrElse((f) => fail(f.message));

    expect(session.clientId, 'client-1');
    final request = api.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '$_base/session');
    expect(request.data, {'clientId': 'client-1', 'clientSecret': 'secret-1'});
  });

  test('a sessão expirada vem da API com o código', () async {
    api.next = (
      403,
      {
        'message': 'Sua sessão do Open Finance expirou.',
        'code': OpenFinanceRepository.sessionExpiredCode,
      },
    );

    final failure = (await repository.getLinkedBanks()).getLeft().toNullable()!;

    expect(failure.code, OpenFinanceRepository.sessionExpiredCode);
    expect(failure.message, 'Sua sessão do Open Finance expirou.');
    expect(failure.statusCode, 403);
  });

  test('os erros da API chegam com a mensagem dela', () async {
    api.next = (
      404,
      {
        'message': 'Banco vinculado não encontrado. Confira o ID no Pluggy.',
        'code': 'ITEM_NOT_FOUND',
      },
    );

    final failure = (await repository.linkItem(
      'nao-existe',
    )).getLeft().toNullable()!;

    expect(
      failure.message,
      'Banco vinculado não encontrado. Confira o ID no Pluggy.',
    );
    expect(failure.code, 'ITEM_NOT_FOUND');
  });

  test('sem internet, avisa sem sair da sessão', () async {
    api.offline = true;

    final failure = (await repository.getLinkedBanks()).getLeft().toNullable()!;

    expect(failure.code, isNot(OpenFinanceRepository.sessionExpiredCode));
    expect(failure.message, contains('Sem conexão'));
  });

  test('os bancos vêm com as contas já prontas para a tela', () async {
    final [bank] = (await repository.getLinkedBanks()).getOrElse(
      (f) => fail(f.message),
    );

    expect(api.requests.single.path, '$_base/banks');
    expect(bank.itemId, 'item-1');
    expect(bank.name, 'Nubank');
    expect(bank.connectorName, 'MeuPluggy');
    expect(bank.primaryColor, '820ad1');
    expect(bank.lastUpdatedAt, DateTime.utc(2026, 11, 12, 9, 30));
    expect(bank.accountsBalance, 1520.75);
    expect(bank.creditCardsBalance, 830.1);

    final [checking, credit] = bank.accounts;
    expect(checking.type, OpenFinanceAccountType.checking);
    expect(checking.displayName, 'NuConta');
    expect(checking.canSync, isTrue);
    expect(checking.updatedAt, DateTime.utc(2026, 11, 10, 8));
    expect(checking.bankData?.transferNumber, '0001/1234567-8');
    expect(checking.raw['subtype'], 'CHECKING_ACCOUNT');

    expect(credit.type, OpenFinanceAccountType.creditCard);
    expect(credit.productName, 'Ultraviolet Black');
    expect(credit.lastDigits, '4321');
    expect(credit.owner, 'LUCAS TESTE');
    final creditData = credit.creditData!;
    expect(creditData.level, 'BLACK');
    expect(creditData.usedCreditLimit, 830.1);
    // Dias, sem fuso.
    expect(creditData.balanceCloseDate, DateTime(2026, 11, 3));
    expect(creditData.balanceDueDate, DateTime(2026, 11, 10));
  });

  test('vincular manda o ID como o usuário colou; remover usa o ID', () async {
    await repository.linkItem('https://meu.pluggy.ai/items?itemId=item-1');
    await repository.unlinkItem('item 1');

    expect(api.requests.first.data, {
      'itemId': 'https://meu.pluggy.ai/items?itemId=item-1',
    });
    expect(api.requests.last.method, 'DELETE');
    expect(api.requests.last.uri.path, '/api$_base/banks/item%201');
  });

  test('a sincronização de cada conta fica na API', () async {
    final settings = (await repository.setSyncEnabled(
      'acc-credit',
      false,
    )).getOrElse((f) => fail(f.message));

    final request = api.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '$_base/accounts/acc-credit/sync-settings');
    expect(request.data, {'enabled': false});
    expect(settings.enabled, isFalse);
    expect(settings.lastSyncAt, DateTime.utc(2026, 11, 14, 13));
    expect(settings.lastImported, 3);
    expect(settings.cardName, 'Ultraviolet Black');
    expect(settings.periodFrom, DateTime(2026, 10, 28));
    expect(settings.periodTo, DateTime(2026, 11, 26));
    expect(settings.linkedCards, ['Ultraviolet Black •••• 8841']);
  });

  test('sincronizar pede à API, de todas as contas ou de uma', () async {
    final report = (await repository.sync()).getOrElse((f) => fail(f.message));
    await repository.sync(accountId: 'acc-credit');

    expect(api.requests.first.data, isEmpty);
    expect(api.requests.last.data, {'accountId': 'acc-credit'});
    expect(api.requests.last.receiveTimeout, const Duration(minutes: 3));
    expect(report.imported, 3);
    final credit = report.of('acc-credit')!;
    expect(credit.synced, 46);
    expect(credit.found, 52);
    expect(credit.from, DateTime(2026, 10, 28));
    expect(credit.to, DateTime(2026, 11, 26));
    expect(report.of('acc-checking')!.failed, isTrue);
    expect(
      report.of('acc-checking')!.error,
      'Não foi possível buscar as transações.',
    );
  });

  test('a fatura vem montada: itens, totais, diagnóstico e CSV', () async {
    final statement = (await repository.getStatement(
      'acc-credit',
    )).getOrElse((f) => fail(f.message));

    expect(api.requests.single.path, '$_base/accounts/acc-credit/statement');
    expect(statement.from, DateTime(2026, 10, 28));
    expect(statement.to, DateTime(2026, 11, 26));
    expect(statement.fetchedFrom, DateTime(2026, 10, 27));
    expect(statement.fetchedCount, 52);
    expect(statement.billTotal, isNull);
    expect(statement.total, 5407.19);
    expect(statement.expensesTotal, 5407.19);
    expect(statement.payments, 7169.71);
    expect(statement.items.map((i) => i.kind), [
      OpenFinanceCardItemKind.purchase,
      OpenFinanceCardItemKind.earlyPayment,
    ]);
    expect(statement.items.last.billValue, -150);
    expect(statement.items.first.date, DateTime(2026, 11, 14));
    expect(statement.diagnostics, {'fetched': 52});
    expect(statement.billCsv, 'date,title,amount');
  });
}
