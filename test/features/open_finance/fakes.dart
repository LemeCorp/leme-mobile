import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/cards/domain/entities/card.dart';
import 'package:finance_app_mobile/features/cards/domain/repositories/card_repository.dart';
import 'package:finance_app_mobile/features/expenses/domain/entities/expense.dart';
import 'package:finance_app_mobile/features/expenses/domain/entities/external_expense.dart';
import 'package:finance_app_mobile/features/expenses/domain/repositories/expenses_repository.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_bank.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_bill.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_credentials.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_sync.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_transaction.dart';
import 'package:finance_app_mobile/features/open_finance/domain/repositories/open_finance_repository.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/open_finance_usecases.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/get_open_finance_statement_usecase.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/sync_open_finance_expenses_usecase.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_accounts_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_login_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_statement_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_sync_controller.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

OpenFinanceAccount fakeAccount({
  required String id,
  String itemId = 'item-1',
  String name = 'Conta Corrente',
  String? marketingName,
  OpenFinanceAccountType type = OpenFinanceAccountType.checking,
  String number = '12345-6',
  double balance = 1500.5,
  String? owner,
  OpenFinanceBankData? bankData,
  OpenFinanceCreditData? creditData,
  Map<String, Object?> raw = const {},
}) => OpenFinanceAccount(
  id: id,
  itemId: itemId,
  type: type,
  name: name,
  marketingName: marketingName,
  number: number,
  balance: balance,
  owner: owner,
  bankData: bankData,
  creditData: creditData,
  updatedAt: DateTime.now(),
  raw: raw,
);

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

OpenFinanceBill fakeBill({
  String id = 'bill-1',
  required DateTime dueDate,
  DateTime? closeDate,
  double totalAmount = 0,
  double financeCharges = 0,
}) => OpenFinanceBill(
  id: id,
  dueDate: dueDate,
  closeDate: closeDate,
  totalAmount: totalAmount,
  financeCharges: financeCharges,
);

const sessionExpiredFailure = ApiFailure(
  'Sua sessão do Open Finance expirou. Entre de novo com o Client ID e o '
  'Client Secret.',
  code: OpenFinanceRepository.sessionExpiredCode,
);

/// Pluggy em memória: [pluggyItems] são os bancos que existem lá, [linked]
/// os guardados no aparelho e [session] o login guardado.
class FakeOpenFinanceRepository implements OpenFinanceRepository {
  final Map<String, OpenFinanceBank> pluggyItems;
  final List<String> linked;
  final Duration latency;

  OpenFinanceCredentials? session;
  ApiFailure? authFailure;
  ApiFailure? loadFailure;

  /// O Pluggy recusa o login guardado: a próxima consulta encerra a sessão.
  bool rejectSession = false;

  /// Transações de cada conta, pelo id da conta.
  final transactions = <String, List<OpenFinanceTransaction>>{};

  /// Faturas de cada conta de cartão, pelo id da conta.
  final bills = <String, List<OpenFinanceBill>>{};
  List<OpenFinanceCategory> categories = const [];
  final syncSettings = <String, OpenFinanceSyncSettings>{};
  final transactionRequests = <(String, DateTime, DateTime)>[];
  final authenticated = <OpenFinanceCredentials>[];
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
  Future<Either<ApiFailure, Unit>> authenticate(
    OpenFinanceCredentials credentials,
  ) async {
    await Future<void>.delayed(latency);
    final failure = authFailure;
    if (failure != null) return Left(failure);
    authenticated.add(credentials);
    session = credentials;
    return const Right(unit);
  }

  @override
  Future<Either<ApiFailure, OpenFinanceCredentials>> restoreSession() async {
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
  Future<Either<ApiFailure, List<OpenFinanceTransaction>>> getTransactions(
    String accountId, {
    required DateTime from,
    required DateTime to,
  }) async {
    transactionRequests.add((accountId, from, to));
    // Como o Pluggy: só o que está no período pedido.
    return Right([
      for (final transaction in transactions[accountId] ?? const [])
        if (!transaction.date.isBefore(from) && !transaction.date.isAfter(to))
          transaction,
    ]);
  }

  @override
  Future<Either<ApiFailure, List<OpenFinanceBill>>> getBills(
    String accountId,
  ) async => Right(bills[accountId] ?? const []);

  @override
  Future<Either<ApiFailure, List<OpenFinanceCategory>>> getCategories() async =>
      Right(categories);

  @override
  Future<Either<ApiFailure, Map<String, OpenFinanceSyncSettings>>>
  getSyncSettings() async => Right(Map.of(syncSettings));

  @override
  Future<Either<ApiFailure, Unit>> saveSyncSettings(
    String accountId,
    OpenFinanceSyncSettings settings,
  ) async {
    syncSettings[accountId] = settings;
    return const Right(unit);
  }
}

CreditCard fakeCard({
  required String id,
  required String finalNumero,
  String nome = 'Cartão',
  bool ativo = true,
}) => CreditCard(
  id: id,
  userId: 'user-1',
  nome: nome,
  emissora: 'NUBANK',
  bandeira: 'MASTERCARD',
  finalNumero: finalNumero,
  nomeTitular: 'Titular',
  diaVencimento: 10,
  diaFechamento: 3,
  limiteDisponivel: 1000,
  cor: '#9C27B0',
  icone: 'credit_card',
  ativo: ativo,
);

/// Cartões do Leme em memória. [createFailure] simula o limite do plano.
class FakeCardRepository implements CardRepository {
  final List<CreditCard> cards;
  final created = <CreditCard>[];
  String? createFailure;

  FakeCardRepository([List<CreditCard>? cards]) : cards = cards ?? [];

  @override
  Future<Either<String, List<CreditCard>>> getCards() async =>
      Right(List.of(cards));

  @override
  Future<Either<String, CreditCard>> createCard({
    required String nome,
    required String emissora,
    required String bandeira,
    required String finalNumero,
    required String nomeTitular,
    required int diaVencimento,
    required int diaFechamento,
    required double limiteDisponivel,
    required String cor,
    required String icone,
  }) async {
    final failure = createFailure;
    if (failure != null) return Left(failure);
    final card = CreditCard(
      id: 'card-${cards.length + 1}',
      userId: 'user-1',
      nome: nome,
      emissora: emissora,
      bandeira: bandeira,
      finalNumero: finalNumero,
      nomeTitular: nomeTitular,
      diaVencimento: diaVencimento,
      diaFechamento: diaFechamento,
      limiteDisponivel: limiteDisponivel,
      cor: cor,
      icone: icone,
      ativo: true,
    );
    cards.add(card);
    created.add(card);
    return Right(card);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Despesas do Leme em memória: como a API, não importa a mesma transação
/// duas vezes.
class FakeExpensesRepository implements ExpensesRepository {
  final imported = <ExternalExpense>[];
  final _seen = <String>{};
  ApiFailure? importFailure;

  @override
  Future<Either<ApiFailure, ExpenseImportResult>> importExpenses(
    List<ExternalExpense> expenses,
  ) async {
    final failure = importFailure;
    if (failure != null) return Left(failure);
    var created = 0;
    for (final expense in expenses) {
      if (_seen.add(expense.externalId)) {
        imported.add(expense);
        created++;
      }
    }
    return Right(
      ExpenseImportResult(created: created, skipped: expenses.length - created),
    );
  }

  @override
  Future<Either<String, Expense>> createExpense({
    required String description,
    required double value,
    required String category,
    required String paymentMethod,
    required DateTime date,
    String? cardId,
    int? installments,
  }) => throw UnimplementedError();
}

/// Registra os controllers do Open Finance sobre o [repository].
void registerOpenFinance(
  OpenFinanceRepository repository, {
  CardRepository? cards,
  ExpensesRepository? expenses,
}) {
  // Relógio fixo: a fatura "deste mês" do cartão de teste (fechamento 3)
  // vai de 04/10 a 03/11/2026, aconteça o teste quando acontecer.
  DateTime now() => DateTime(2026, 11, 14);
  final sync = SyncOpenFinanceExpensesUseCase(
    repository,
    cards ?? FakeCardRepository(),
    expenses ?? FakeExpensesRepository(),
    now: now,
  );
  GetIt.instance
    ..registerFactory<OpenFinanceStatementController>(
      () => OpenFinanceStatementController(
        GetOpenFinanceStatementUseCase(repository, now: now),
      ),
    )
    ..registerFactory<OpenFinanceSyncController>(
      () => OpenFinanceSyncController(
        GetOpenFinanceSyncSettingsUseCase(repository),
        SaveOpenFinanceSyncSettingsUseCase(repository),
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
