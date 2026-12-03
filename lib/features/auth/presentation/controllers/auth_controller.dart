import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/services/auth_session_store.dart';
import '../../domain/usecases/login_usecase.dart';

enum AuthStatus { initial, loading, success, error }

class AuthController extends ChangeNotifier {
  final LoginUseCase _loginUseCase;
  final AuthSessionStore _session;

  AuthStatus _status = AuthStatus.initial;
  String? _errorMessage;

  AuthController(this._loginUseCase, FlutterSecureStorage storage)
    : _session = AuthSessionStore(storage);

  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;

  Future<void> login({
    required String login,
    required String password,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final result = await _loginUseCase.execute(login: login, password: password);

    // await: o ramo de sucesso é async (grava no storage) e login() só pode
    // terminar depois disso.
    await result.fold(
      (error) async {
        _status = AuthStatus.error;
        _errorMessage = error;
        notifyListeners();
      },
      (loginResult) async {
        await _session.saveSession(
          loginResult,
          login: login,
          password: password,
        );

        _status = AuthStatus.success;
        notifyListeners();
      },
    );
  }
}
