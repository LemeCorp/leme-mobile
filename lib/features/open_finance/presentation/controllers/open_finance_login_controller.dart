import 'package:flutter/material.dart';

import '../../../budget/presentation/controllers/safe_notifier.dart';
import '../../domain/entities/open_finance_credentials.dart';
import '../../domain/usecases/open_finance_usecases.dart';

enum OpenFinanceLoginStatus { initial, restoring, loading, success, error }

/// Entra no Pluggy com Client ID e Client Secret, ou retoma o login
/// guardado no aparelho. O login e o token ficam em cache.
class OpenFinanceLoginController extends ChangeNotifier with SafeNotifier {
  final AuthenticateOpenFinanceUseCase _authenticate;
  final RestoreOpenFinanceSessionUseCase _restoreSession;

  OpenFinanceLoginStatus _status = OpenFinanceLoginStatus.initial;
  String? _errorMessage;
  OpenFinanceCredentials? _credentials;

  OpenFinanceLoginController(this._authenticate, this._restoreSession);

  OpenFinanceLoginStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// Login em uso depois de entrar ou de retomar a sessão.
  OpenFinanceCredentials? get credentials => _credentials;

  /// Sem login guardado, volta a [OpenFinanceLoginStatus.initial] para a
  /// tela pedir as credenciais.
  Future<void> restoreSession() async {
    _status = OpenFinanceLoginStatus.restoring;
    notifyListeners();

    final result = await _restoreSession.execute();
    result.fold((_) => _status = OpenFinanceLoginStatus.initial, (credentials) {
      _credentials = credentials;
      _status = OpenFinanceLoginStatus.success;
    });
    notifyListeners();
  }

  Future<void> login(OpenFinanceCredentials credentials) async {
    _status = OpenFinanceLoginStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final result = await _authenticate.execute(credentials);
    result.fold(
      (failure) {
        _errorMessage = failure.message;
        _status = OpenFinanceLoginStatus.error;
      },
      (_) {
        _credentials = credentials;
        _status = OpenFinanceLoginStatus.success;
      },
    );
    notifyListeners();
  }
}
