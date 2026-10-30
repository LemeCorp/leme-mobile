import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/usecases/forgot_password_usecase.dart';
import '../../domain/usecases/reset_password_usecase.dart';
import '../../domain/usecases/verify_reset_code_usecase.dart';

enum ForgotPasswordStep { email, code, newPassword, done }

enum ForgotPasswordStatus { initial, loading, success, error }

class ForgotPasswordController extends ChangeNotifier {
  final ForgotPasswordUseCase _forgotPasswordUseCase;
  final VerifyResetCodeUseCase _verifyResetCodeUseCase;
  final ResetPasswordUseCase _resetPasswordUseCase;

  /// Validade do código enviado por email, definida pelo backend.
  static const codeValidity = Duration(minutes: 1);

  ForgotPasswordStep _step = ForgotPasswordStep.email;
  ForgotPasswordStatus _status = ForgotPasswordStatus.initial;
  String? _errorMessage;
  String _email = '';
  String? _resetToken;
  int _secondsLeft = 0;
  Timer? _timer;

  ForgotPasswordController(
    this._forgotPasswordUseCase,
    this._verifyResetCodeUseCase,
    this._resetPasswordUseCase,
  );

  ForgotPasswordStep get step => _step;
  ForgotPasswordStatus get status => _status;
  String? get errorMessage => _errorMessage;
  String get email => _email;
  int get secondsLeft => _secondsLeft;
  bool get isLoading => _status == ForgotPasswordStatus.loading;
  bool get codeExpired => _secondsLeft == 0;

  /// Envia (ou reenvia) o código para o email. Um novo envio invalida o anterior.
  Future<bool> sendCode(String email) async {
    _setLoading();

    final result = await _forgotPasswordUseCase.execute(email: email);

    return result.fold(_setError, (_) {
      _email = email;
      _step = ForgotPasswordStep.code;
      _status = ForgotPasswordStatus.success;
      _startCountdown();
      notifyListeners();
      return true;
    });
  }

  Future<bool> resendCode() => sendCode(_email);

  Future<bool> verifyCode(String code) async {
    _setLoading();

    final result = await _verifyResetCodeUseCase.execute(
      email: _email,
      code: code,
    );

    return result.fold(
      (failure) {
        if (failure.code == 'CODE_EXPIRED' ||
            failure.code == 'TOO_MANY_ATTEMPTS') {
          _stopCountdown();
        }
        return _setError(failure);
      },
      (resetToken) {
        _resetToken = resetToken;
        _step = ForgotPasswordStep.newPassword;
        _status = ForgotPasswordStatus.success;
        _stopCountdown();
        notifyListeners();
        return true;
      },
    );
  }

  Future<bool> resetPassword(String password) async {
    final resetToken = _resetToken;
    if (resetToken == null) return false;

    _setLoading();

    final result = await _resetPasswordUseCase.execute(
      resetToken: resetToken,
      password: password,
    );

    return result.fold(
      (failure) {
        // Token expirado (10 min) ou já usado: o fluxo precisa recomeçar.
        if (failure.code == 'INVALID_RESET_TOKEN') {
          _resetToken = null;
          _step = ForgotPasswordStep.email;
        }
        return _setError(failure);
      },
      (_) {
        _resetToken = null;
        _step = ForgotPasswordStep.done;
        _status = ForgotPasswordStatus.success;
        notifyListeners();
        return true;
      },
    );
  }

  /// Volta uma etapa. Retorna `false` quando não há etapa anterior.
  bool back() {
    if (isLoading) return true;

    switch (_step) {
      case ForgotPasswordStep.code:
      case ForgotPasswordStep.newPassword:
        _step = ForgotPasswordStep.email;
        _resetToken = null;
        _errorMessage = null;
        _status = ForgotPasswordStatus.initial;
        _stopCountdown();
        notifyListeners();
        return true;
      case ForgotPasswordStep.email:
      case ForgotPasswordStep.done:
        return false;
    }
  }

  void _setLoading() {
    _status = ForgotPasswordStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  bool _setError(ApiFailure failure) {
    _status = ForgotPasswordStatus.error;
    _errorMessage = _messageFor(failure);
    notifyListeners();
    return false;
  }

  String _messageFor(ApiFailure failure) {
    return switch (failure.code) {
      'EMAIL_REQUIRED' => 'Informe seu e-mail.',
      'EMAIL_NOT_FOUND' => 'Não encontramos uma conta com esse e-mail.',
      'CODE_REQUIRED' => 'Informe o código recebido.',
      'INVALID_CODE' => 'Código incorreto. Confira o e-mail e tente de novo.',
      'CODE_EXPIRED' => 'O código expirou. Peça um novo código.',
      'TOO_MANY_ATTEMPTS' => 'Muitas tentativas. Peça um novo código.',
      'INVALID_PASSWORD' => 'Senha inválida. Use pelo menos 6 caracteres.',
      'INVALID_RESET_TOKEN' =>
        'O tempo para redefinir a senha acabou. Comece de novo.',
      _ => failure.message,
    };
  }

  void _startCountdown() {
    _timer?.cancel();
    _secondsLeft = codeValidity.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _secondsLeft--;
      if (_secondsLeft <= 0) {
        _secondsLeft = 0;
        timer.cancel();
      }
      notifyListeners();
    });
  }

  void _stopCountdown() {
    _timer?.cancel();
    _timer = null;
    _secondsLeft = 0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
