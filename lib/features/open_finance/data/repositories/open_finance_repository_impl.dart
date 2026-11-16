import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/open_finance_bank.dart';
import '../../domain/entities/open_finance_bill.dart';
import '../../domain/entities/open_finance_credentials.dart';
import '../../domain/entities/open_finance_sync.dart';
import '../../domain/entities/open_finance_transaction.dart';
import '../../domain/repositories/open_finance_repository.dart';
import '../datasources/open_finance_local_datasource.dart';
import '../datasources/open_finance_remote_datasource.dart';
import '../models/open_finance_api_key_model.dart';
import '../models/open_finance_credentials_model.dart';
import '../models/open_finance_sync_settings_model.dart';

class OpenFinanceRepositoryImpl implements OpenFinanceRepository {
  static const _invalidCredentials = 'Client ID ou Client Secret inválidos.';
  static const _itemNotFound =
      'Banco vinculado não encontrado. Confira o ID no Pluggy.';
  static const _rateLimited =
      'Muitas consultas ao Pluggy em pouco tempo. Aguarde um instante e '
      'tente de novo.';
  static const _dataMessages = {
    403: 'Sua aplicação no Pluggy não tem acesso a esse banco vinculado.',
  };
  static const _sessionExpired = ApiFailure(
    'Sua sessão do Open Finance expirou. Entre de novo com o Client ID e o '
    'Client Secret.',
    code: OpenFinanceRepository.sessionExpiredCode,
  );

  final OpenFinanceRemoteDataSource _remote;
  final OpenFinanceLocalDataSource _local;
  final DateTime Function() _now;

  /// As categorias quase não mudam: vêm do Pluggy uma vez por sessão do app.
  List<OpenFinanceCategory>? _categories;

  OpenFinanceRepositoryImpl(
    this._remote,
    this._local, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  @override
  Future<Either<ApiFailure, Unit>> authenticate(
    OpenFinanceCredentials credentials,
  ) => _run(
    () async {
      await _issueApiKey(credentials);
      await _local.saveCredentials(
        OpenFinanceCredentialsModel.fromEntity(credentials),
      );
      return unit;
    },
    fallback: 'Não foi possível entrar no Open Finance.',
    byStatus: const {400: _invalidCredentials, 401: _invalidCredentials},
  );

  @override
  Future<Either<ApiFailure, OpenFinanceCredentials>> restoreSession() =>
      _run(_session, fallback: _sessionExpired.message);

  @override
  Future<Either<ApiFailure, List<OpenFinanceBank>>> getLinkedBanks() => _run(
    () async {
      final credentials = await _session();
      final itemIds = await _local.getItemIds(credentials.clientId);
      if (itemIds.isEmpty) return const <OpenFinanceBank>[];

      final banks = await _withApiKey(
        credentials,
        (apiKey) =>
            Future.wait(itemIds.map((itemId) => _bankOrNull(itemId, apiKey))),
      );
      final found = banks.nonNulls.toList();
      if (found.length != itemIds.length) {
        await _local.saveItemIds(
          credentials.clientId,
          found.map((bank) => bank.itemId).toList(),
        );
      }
      return found;
    },
    fallback: 'Não foi possível carregar as contas.',
    byStatus: _dataMessages,
  );

  @override
  Future<Either<ApiFailure, OpenFinanceBank>> linkItem(String itemId) => _run(
    () async {
      final credentials = await _session();
      final bank = await _withApiKey(
        credentials,
        (apiKey) => _bank(itemId, apiKey),
      );
      if (bank.accounts.isEmpty) {
        throw const ApiFailure(
          'Esse banco vinculado ainda não tem contas. Tente de novo mais '
          'tarde.',
          code: OpenFinanceRepository.noAccountsCode,
        );
      }

      final itemIds = await _local.getItemIds(credentials.clientId);
      if (!itemIds.contains(itemId)) {
        await _local.saveItemIds(credentials.clientId, [...itemIds, itemId]);
      }
      return bank;
    },
    fallback: 'Não foi possível adicionar o banco vinculado.',
    byStatus: const {..._dataMessages, 400: _itemNotFound, 404: _itemNotFound},
  );

  @override
  Future<Either<ApiFailure, Unit>> unlinkItem(String itemId) => _run(() async {
    final credentials = await _session();
    final itemIds = await _local.getItemIds(credentials.clientId);
    await _local.saveItemIds(
      credentials.clientId,
      itemIds.where((id) => id != itemId).toList(),
    );
    return unit;
  }, fallback: 'Não foi possível remover o banco vinculado.');

  @override
  Future<Either<ApiFailure, List<OpenFinanceTransaction>>> getTransactions(
    String accountId, {
    required DateTime from,
    required DateTime to,
  }) => _run(
    () async {
      final transactions = await _withApiKey(
        await _session(),
        (apiKey) => _remote.getTransactions(
          accountId,
          from: from,
          to: to,
          apiKey: apiKey,
        ),
      );
      return [for (final transaction in transactions) transaction.toEntity()];
    },
    fallback: 'Não foi possível buscar as transações.',
    byStatus: _dataMessages,
  );

  @override
  Future<Either<ApiFailure, List<OpenFinanceBill>>> getBills(
    String accountId,
  ) => _run(
    () async {
      final bills = await _withApiKey(
        await _session(),
        (apiKey) => _remote.getBills(accountId, apiKey: apiKey),
      );
      return [for (final bill in bills) bill.toEntity()];
    },
    fallback: 'Não foi possível buscar as faturas do cartão.',
    byStatus: _dataMessages,
  );

  @override
  Future<Either<ApiFailure, List<OpenFinanceCategory>>> getCategories() => _run(
    () async {
      final cached = _categories;
      if (cached != null) return cached;
      final models = await _withApiKey(
        await _session(),
        (apiKey) => _remote.getCategories(apiKey: apiKey),
      );
      return _categories = List.unmodifiable([
        for (final model in models) model.toEntity(),
      ]);
    },
    fallback: 'Não foi possível buscar as categorias.',
    byStatus: _dataMessages,
  );

  @override
  Future<Either<ApiFailure, Map<String, OpenFinanceSyncSettings>>>
  getSyncSettings() => _run(
    () async => {
      for (final MapEntry(:key, :value)
          in (await _local.getSyncSettings()).entries)
        key: value.toEntity(),
    },
    fallback: 'Não foi possível ler as configurações do Open Finance.',
  );

  @override
  Future<Either<ApiFailure, Unit>> saveSyncSettings(
    String accountId,
    OpenFinanceSyncSettings settings,
  ) => _run(() async {
    await _local.saveSyncSettings(
      accountId,
      OpenFinanceSyncSettingsModel.fromEntity(settings),
    );
    return unit;
  }, fallback: 'Não foi possível salvar as configurações do Open Finance.');

  /// O login vem sempre do armazenamento: o logout do app, que apaga tudo,
  /// encerra também a sessão do Open Finance.
  Future<OpenFinanceCredentials> _session() async {
    final stored = await _local.getCredentials();
    if (stored == null) throw _sessionExpired;
    return stored.toEntity();
  }

  /// Usa o token do cache enquanto ele vale; senão gera outro.
  Future<String> _apiKey(OpenFinanceCredentials credentials) async {
    final cached = await _local.getApiKey();
    if (cached != null &&
        cached.clientId == credentials.clientId &&
        cached.isUsableAt(_now())) {
      return cached.apiKey;
    }
    return _renewApiKey(credentials);
  }

  /// Gera outro token com o login guardado. Se o Pluggy recusar as
  /// credenciais, a sessão acabou e o login sai do aparelho. Sem internet,
  /// o login fica.
  Future<String> _renewApiKey(OpenFinanceCredentials credentials) async {
    try {
      return await _issueApiKey(credentials);
    } on DioException catch (error) {
      if (!const {400, 401, 403}.contains(error.response?.statusCode)) {
        rethrow;
      }
      await _local.clearSession();
      throw _sessionExpired;
    }
  }

  Future<String> _issueApiKey(OpenFinanceCredentials credentials) async {
    final apiKey = await _remote.authenticate(
      clientId: credentials.clientId,
      clientSecret: credentials.clientSecret,
    );
    await _local.saveApiKey(
      OpenFinanceApiKeyModel.issued(
        apiKey: apiKey,
        clientId: credentials.clientId,
        issuedAt: _now(),
      ),
    );
    return apiKey;
  }

  /// Um 401 com o token do cache quer dizer que ele foi revogado ou venceu
  /// antes da hora: gera outro e tenta mais uma vez. Se o token novo também
  /// for recusado, a sessão acabou.
  Future<T> _withApiKey<T>(
    OpenFinanceCredentials credentials,
    Future<T> Function(String apiKey) request,
  ) async {
    final apiKey = await _apiKey(credentials);
    try {
      return await request(apiKey);
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;
    }

    await _local.clearApiKey();
    final renewed = await _renewApiKey(credentials);
    try {
      return await request(renewed);
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;
      await _local.clearSession();
      throw _sessionExpired;
    }
  }

  /// O item traz o nome e a cor do banco; as contas vêm à parte.
  Future<OpenFinanceBank> _bank(String itemId, String apiKey) async {
    final item = await _remote.getItem(itemId, apiKey: apiKey);
    final accounts = await _remote.getAccounts(itemId, apiKey: apiKey);
    return item.toEntity([for (final account in accounts) account.toEntity()]);
  }

  Future<OpenFinanceBank?> _bankOrNull(String itemId, String apiKey) async {
    try {
      return await _bank(itemId, apiKey);
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<Either<ApiFailure, T>> _run<T>(
    Future<T> Function() action, {
    required String fallback,
    Map<int, String> byStatus = const {},
  }) async {
    try {
      return Right(await action());
    } catch (error) {
      return Left(_failure(error, fallback, byStatus));
    }
  }

  /// Os erros do Pluggy trazem `code` numérico e `message` em inglês: a
  /// mensagem sai do status, e o `codeDescription` vira o `code`.
  ApiFailure _failure(
    Object error,
    String fallback,
    Map<int, String> byStatus,
  ) {
    if (error is ApiFailure) return error;
    final response = error is DioException ? error.response : null;
    if (response == null) return ApiFailure.from(error, fallback: fallback);

    final status = response.statusCode;
    final data = response.data;
    final codeDescription = data is Map ? data['codeDescription'] : null;
    return ApiFailure(
      byStatus[status] ?? (status == 429 ? _rateLimited : fallback),
      code: codeDescription is String ? codeDescription : null,
      statusCode: status,
    );
  }
}
