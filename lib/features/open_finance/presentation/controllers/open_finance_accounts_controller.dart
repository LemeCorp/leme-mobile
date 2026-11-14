import 'package:flutter/material.dart';
import 'package:fpdart/fpdart.dart';

import '../../../budget/presentation/controllers/safe_notifier.dart';
import '../../../../core/error/api_failure.dart';
import '../../domain/entities/open_finance_bank.dart';
import '../../domain/repositories/open_finance_repository.dart';
import '../../domain/usecases/open_finance_usecases.dart';

enum OpenFinanceAccountsStatus {
  initial,
  loading,
  success,
  error,

  /// O Pluggy recusou o login guardado: a tela volta para o login.
  sessionExpired,
}

/// Bancos vinculados no Pluggy, cada um com as suas contas, na ordem em que
/// foram adicionados.
class OpenFinanceAccountsController extends ChangeNotifier with SafeNotifier {
  final GetLinkedBanksUseCase _getLinkedBanks;
  final LinkOpenFinanceItemUseCase _linkItem;
  final UnlinkOpenFinanceItemUseCase _unlinkItem;

  OpenFinanceAccountsStatus _status = OpenFinanceAccountsStatus.initial;
  String? _errorMessage;
  List<OpenFinanceBank> _banks = const [];

  OpenFinanceAccountsController(
    this._getLinkedBanks,
    this._linkItem,
    this._unlinkItem,
  );

  OpenFinanceAccountsStatus get status => _status;
  String? get errorMessage => _errorMessage;
  List<OpenFinanceBank> get banks => _banks;

  /// Aceita o ID puro ou a URL do Pluggy com `?itemId=`.
  static String normalizeItemId(String input) {
    final text = input.trim();
    final fromUrl = Uri.tryParse(text)?.queryParameters['itemId'];
    return (fromUrl ?? text).trim().toLowerCase();
  }

  bool hasItem(String input) {
    final itemId = normalizeItemId(input);
    return _banks.any((bank) => bank.itemId == itemId);
  }

  /// Num erro, os bancos já carregados continuam na tela.
  Future<void> load() async {
    _status = OpenFinanceAccountsStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final result = await _getLinkedBanks.execute();
    result.fold(
      (failure) {
        _errorMessage = failure.message;
        _status = _isSessionExpired(failure)
            ? OpenFinanceAccountsStatus.sessionExpired
            : OpenFinanceAccountsStatus.error;
      },
      (banks) {
        _banks = List.unmodifiable(banks);
        _status = OpenFinanceAccountsStatus.success;
      },
    );
    notifyListeners();
  }

  /// Devolve o banco adicionado com as contas, ou a mensagem do erro.
  Future<Either<String, OpenFinanceBank>> addItem(String input) async {
    final itemId = normalizeItemId(input);
    if (itemId.isEmpty) return const Left('Informe o ID do banco vinculado');
    if (hasItem(itemId)) return const Left('Esse banco já está na lista');

    final result = await _linkItem.execute(itemId);
    return result.fold(_fail, (added) {
      _banks = List.unmodifiable([
        ..._banks.where((bank) => bank.itemId != itemId),
        added,
      ]);
      notifyListeners();
      return Right(added);
    });
  }

  /// Tira o banco vinculado da lista, com todas as contas dele.
  Future<Either<String, Unit>> removeItem(String itemId) async {
    final result = await _unlinkItem.execute(itemId);
    return result.fold(_fail, (_) {
      _banks = List.unmodifiable(_banks.where((bank) => bank.itemId != itemId));
      notifyListeners();
      return const Right(unit);
    });
  }

  static bool _isSessionExpired(ApiFailure failure) =>
      failure.code == OpenFinanceRepository.sessionExpiredCode;

  /// Devolve a mensagem do erro; se a sessão acabou, avisa a tela.
  Left<String, T> _fail<T>(ApiFailure failure) {
    if (_isSessionExpired(failure)) {
      _errorMessage = failure.message;
      _status = OpenFinanceAccountsStatus.sessionExpired;
      notifyListeners();
    }
    return Left(failure.message);
  }
}
