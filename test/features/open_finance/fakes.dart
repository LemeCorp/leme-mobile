import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_bank.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_credentials.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_session.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_statement.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_sync.dart';
import 'package:finance_app_mobile/features/open_finance/domain/repositories/open_finance_repository.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/get_open_finance_statement_usecase.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/open_finance_usecases.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/sync_open_finance_expenses_usecase.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_accounts_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_login_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_statement_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_sync_controller.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

/// Conta como a API manda: o nome do produto, o final e se sincroniza já
/// vêm resolvidos. Sem [productName], vale o nome comercial ou o nome.
OpenFinanceAccount fakeAccount({
  required String id,
  String itemId = 'item-1',
  String name = 'Conta Corrente',
  String? marketingName,
  String? productName,
  OpenFinanceAccountType type = OpenFinanceAccountType.checking,
  String number = '12345-6',
  double balance = 1500.5,
  String? owner,
  bool? canSync,
  OpenFinanceBankData? bankData,
  OpenFinanceCreditData? creditData,
  Map<String, Object?> raw = const {},
}) {
  final displayName = (marketingName?.trim().isNotEmpty ?? false)
      ? marketingName!
      : name;
  final digits = number.replaceAll(RegExp(r'\D'), '');
  return OpenFinanceAccount(
    id: id,
    itemId: itemId,
    type: type,
    name: name,
    marketingName: marketingName,
    displayName: displayName,
    productName: productName ?? displayName,
    number: number,
    lastDigits: digits.length > 4
        ? digits.substring(digits.length - 4)
        : digits,
    balance: balance,
    owner: owner,
    canSync:
        canSync ??
        (type == OpenFinanceAccountType.checking ||
            type == OpenFinanceAccountType.creditCard),
    bankData: bankData,
    creditData: creditData,
    updatedAt: DateTime.now(),
    raw: raw,
  );
}

OpenFinanceBank fakeBank({
  required String itemId,
  required List<OpenFinanceAccount> accounts,
  String name = 'MeuPluggy',
  String? connectorName,
  String? primaryColor = 'ef294b',
  String? status = 'UPDATED',
}) => OpenFinanceBank(
  itemId: itemId,
  name: name,
  connectorName: connectorName ?? name,
  primaryColor: primaryColor,
  status: status,
  lastUpdatedAt: DateTime.now(),
  accounts: accounts,
);

OpenFinanceStatementItem fakeItem(
  String id,
  double value, {
  String description = 'Compra',
  OpenFinanceCardItemKind kind = OpenFinanceCardItemKind.purchase,
  double? billValue,
  String cardDigits = '4321',
  bool isVirtualCard = false,
}) => OpenFinanceStatementItem(
  id: id,
  date: DateTime(2026, 11, 1),
  kind: kind,
  description: description,
  value: value,
  billValue:
      billValue ??
      switch (kind) {
        OpenFinanceCardItemKind.purchase || OpenFinanceCardItemKind.fee =>
          value,
        OpenFinanceCardItemKind.payment => 0,
        _ => -value,
      },
  cardDigits: cardDigits,
  isVirtualCard: isVirtualCard,
);

/// A fatura como a API monta: os totais saem dos itens, como lá.
OpenFinanceStatement fakeStatement(
  List<OpenFinanceStatementItem> items, {
  double? billTotal,
  int fetchedCount = 0,
  int leftOutInstallments = 0,
  Map<String, Object?> diagnostics = const {},
  String billCsv = '',
}) {
  double sum(OpenFinanceCardItemKind kind, {bool bill = false}) => items
      .where((item) => item.kind == kind)
      .fold(0, (sum, item) => sum + (bill ? item.billValue : item.value));
  final purchases = sum(OpenFinanceCardItemKind.purchase);
  final refunds = sum(OpenFinanceCardItemKind.refund);
  final earlyPayments = sum(OpenFinanceCardItemKind.earlyPayment);
  return OpenFinanceStatement(
    from: DateTime(2026, 10, 4),
    to: DateTime(2026, 11, 3),
    items: items,
    fetchedCount: fetchedCount,
    billTotal: billTotal,
    purchases: purchases,
    refunds: refunds,
    earlyPayments: earlyPayments,
    fees: sum(OpenFinanceCardItemKind.fee, bill: true),
    payments: sum(OpenFinanceCardItemKind.payment),
    total: items.fold(0, (sum, item) => sum + item.billValue),
    expensesTotal: purchases - refunds - earlyPayments,
    leftOutInstallments: leftOutInstallments,
    diagnostics: diagnostics,
    billCsv: billCsv,
  );
}

const sessionExpiredFailure = ApiFailure(
  'Sua sessão do Open Finance expirou. Entre de novo com o Client ID e o '
  'Client Secret.',
  code: OpenFinanceRepository.sessionExpiredCode,
);

/// A API do Leme em memória: [pluggyItems] são os bancos que existem no
/// Pluggy, [linked] os vinculados e [session] o login guardado.
class FakeOpenFinanceRepository implements OpenFinanceRepository {
  final Map<String, OpenFinanceBank> pluggyItems;
  final List<String> linked;
  final Duration latency;

  OpenFinanceSession? session;
  ApiFailure? authFailure;
  ApiFailure? loadFailure;

  /// O Pluggy recusa o login guardado: a próxima consulta encerra a sessão.
  bool rejectSession = false;

  final syncSettings = <String, OpenFinanceSyncSettings>{};

  /// A fatura de cada conta de cartão, como a API monta.
  final statements = <String, OpenFinanceStatement>{};

  /// O que a API responde ao sincronizar cada conta. Uma conta ligada sem
  /// resultado aqui sincroniza sem gastos.
  final syncResults = <String, OpenFinanceAccountSync>{};

  /// O que a API guarda na conta depois de sincronizar (cartão ligado…).
  final syncedSettings = <String, OpenFinanceSyncSettings>{};

  final authenticated = <OpenFinanceCredentials>[];
  final syncRequests = <String?>[];
  int loads = 0;

  FakeOpenFinanceRepository({
    Map<String, OpenFinanceBank>? pluggyItems,
    List<String>? linked,
    this.session,
    this.latency = const Duration(milliseconds: 300),
  }) : pluggyItems = pluggyItems ?? {},
       linked = linked ?? [];

  Left<ApiFailure, T>? _sessionCheck<T>() {
    if (!rejectSession) return null;
    session = null;
    return const Left(sessionExpiredFailure);
  }

  @override
  Future<Either<ApiFailure, OpenFinanceSession>> authenticate(
    OpenFinanceCredentials credentials,
  ) async {
    await Future<void>.delayed(latency);
    final failure = authFailure;
    if (failure != null) return Left(failure);
    authenticated.add(credentials);
    final created = OpenFinanceSession(clientId: credentials.clientId);
    session = created;
    return Right(created);
  }

  @override
  Future<Either<ApiFailure, OpenFinanceSession>> restoreSession() async {
    final stored = session;
    return stored == null ? const Left(sessionExpiredFailure) : Right(stored);
  }

  @override
  Future<Either<ApiFailure, List<OpenFinanceBank>>> getLinkedBanks() async {
    loads++;
    await Future<void>.delayed(latency);
    final expired = _sessionCheck<List<OpenFinanceBank>>();
    if (expired != null) return expired;
    final failure = loadFailure;
    if (failure != null) return Left(failure);
    return Right([for (final id in linked) ?pluggyItems[id]]);
  }

  @override
  Future<Either<ApiFailure, OpenFinanceBank>> linkItem(String itemId) async {
    await Future<void>.delayed(latency);
    final expired = _sessionCheck<OpenFinanceBank>();
    if (expired != null) return expired;
    final bank = pluggyItems[itemId];
    if (bank == null) {
      return const Left(
        ApiFailure(
          'Banco vinculado não encontrado. Confira o ID no Pluggy.',
          code: 'ITEM_NOT_FOUND',
          statusCode: 404,
        ),
      );
    }
    if (!linked.contains(itemId)) linked.add(itemId);
    return Right(bank);
  }

  @override
  Future<Either<ApiFailure, Unit>> unlinkItem(String itemId) async {
    linked.remove(itemId);
    return const Right(unit);
  }

  @override
  Future<Either<ApiFailure, OpenFinanceSyncSettings>> getSyncSettings(
    String accountId,
  ) async => Right(syncSettings[accountId] ?? const OpenFinanceSyncSettings());

  @override
  Future<Either<ApiFailure, OpenFinanceSyncSettings>> setSyncEnabled(
    String accountId,
    bool enabled,
  ) async {
    final settings =
        (syncSettings[accountId] ?? const OpenFinanceSyncSettings()).copyWith(
          enabled: enabled,
        );
    syncSettings[accountId] = settings;
    return Right(settings);
  }

  @override
  Future<Either<ApiFailure, OpenFinanceStatement>> getStatement(
    String accountId,
  ) async => Right(statements[accountId] ?? fakeStatement(const []));

  @override
  Future<Either<ApiFailure, OpenFinanceSyncReport>> sync({
    String? accountId,
  }) async {
    syncRequests.add(accountId);
    final expired = _sessionCheck<OpenFinanceSyncReport>();
    if (expired != null) return expired;
    final results = <OpenFinanceAccountSync>[];
    for (final MapEntry(key: id, value: settings) in syncSettings.entries) {
      if (!settings.enabled || (accountId != null && id != accountId)) {
        continue;
      }
      final result = syncResults[id] ?? OpenFinanceAccountSync(accountId: id);
      if (!result.failed) {
        syncSettings[id] = (syncedSettings[id] ?? settings).copyWith(
          enabled: true,
          lastSyncAt: DateTime.now(),
          lastImported: result.imported,
          periodFrom: result.from,
          periodTo: result.to,
        );
      }
      results.add(result);
    }
    return Right(OpenFinanceSyncReport(results));
  }
}

/// Registra os controllers do Open Finance sobre o [repository].
void registerOpenFinance(OpenFinanceRepository repository) {
  final sync = SyncOpenFinanceExpensesUseCase(repository);
  GetIt.instance
    ..registerFactory<OpenFinanceStatementController>(
      () => OpenFinanceStatementController(
        GetOpenFinanceStatementUseCase(repository),
      ),
    )
    ..registerFactory<OpenFinanceSyncController>(
      () => OpenFinanceSyncController(
        GetOpenFinanceSyncSettingsUseCase(repository),
        SetOpenFinanceSyncEnabledUseCase(repository),
        sync,
      ),
    )
    ..registerFactory<OpenFinanceLoginController>(
      () => OpenFinanceLoginController(
        AuthenticateOpenFinanceUseCase(repository),
        RestoreOpenFinanceSessionUseCase(repository),
      ),
    )
    ..registerFactory<OpenFinanceAccountsController>(
      () => OpenFinanceAccountsController(
        GetLinkedBanksUseCase(repository),
        LinkOpenFinanceItemUseCase(repository),
        UnlinkOpenFinanceItemUseCase(repository),
      ),
    );
}
