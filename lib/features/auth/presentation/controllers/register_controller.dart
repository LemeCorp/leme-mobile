import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/send_email_verification_code_usecase.dart';
import '../../domain/usecases/verify_email_code_usecase.dart';

enum RegisterStatus { initial, loading, success, error }

/// Cadastro em três etapas: dados pessoais, dados de acesso e validação do
/// email por código. A conta só é criada com o `verificationToken` devolvido
/// pela validação do email.
class RegisterController extends ChangeNotifier {
  final RegisterUseCase _registerUseCase;
  final SendEmailVerificationCodeUseCase _sendEmailCodeUseCase;
  final VerifyEmailCodeUseCase _verifyEmailCodeUseCase;

  /// Validade do código enviado por email, definida pelo backend.
  static const codeValidity = Duration(minutes: 10);

  /// Intervalo mínimo entre envios, também imposto pelo backend.
  static const resendCooldown = Duration(seconds: 30);

  RegisterStatus _status = RegisterStatus.initial;
  String? _errorMessage;

  // Email para o qual o último código foi enviado e até quando ele vale.
  String? _codeSentTo;
  DateTime? _codeExpiresAt;

  // Email já validado e o token que prova isso no cadastro.
  String? _verifiedEmail;
  String? _verificationToken;

  int _resendSecondsLeft = 0;
  Timer? _timer;
  bool _disposed = false;

  RegisterController(
    this._registerUseCase,
    this._sendEmailCodeUseCase,
    this._verifyEmailCodeUseCase,
  );

  RegisterStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == RegisterStatus.loading;
  int get resendSecondsLeft => _resendSecondsLeft;
  bool get canResend => _resendSecondsLeft == 0 && !isLoading;

  /// O email já foi validado e o token ainda vale para ele.
  bool isEmailVerified(String email) =>
      _verificationToken != null && _verifiedEmail == _normalize(email);

  /// Envia o código ao avançar para a etapa de validação. Não reenvia quando o
  /// email já foi validado ou quando o código enviado a ele ainda vale: voltar
  /// e avançar de novo não invalida o código que o usuário já recebeu.
  Future<bool> sendEmailCode(String email) async {
    final normalized = _normalize(email);
    if (isEmailVerified(normalized)) return true;
    if (_codeSentTo == normalized && _isCodeValid) return true;

    return _sendCode(normalized);
  }

  /// Reenvia o código; o anterior deixa de valer.
  Future<bool> resendEmailCode(String email) => _sendCode(_normalize(email));

  Future<bool> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    final normalized = _normalize(email);
    _setLoading();

    final result = await _verifyEmailCodeUseCase.execute(
      email: normalized,
      code: code,
    );

    return result.fold(
      (failure) {
        if (failure.code == 'CODE_EXPIRED' ||
            failure.code == 'TOO_MANY_ATTEMPTS') {
          // Só um novo código resolve: o próximo "continuar" volta a enviar.
          _codeExpiresAt = null;
        }
        return _setError(_messageFor(failure));
      },
      (token) {
        _verifiedEmail = normalized;
        _verificationToken = token;
        _status = RegisterStatus.initial;
        notifyListeners();
        return true;
      },
    );
  }

  Future<bool> register({
    required String name,
    required String lastName,
    required String email,
    required String phone,
    required String cpf,
    required String password,
  }) async {
    final token = _verificationToken;
    if (token == null || !isEmailVerified(email)) {
      return _setError('Confirme seu e-mail antes de criar a conta.');
    }

    _setLoading();

    final result = await _registerUseCase.execute(
      name: name,
      lastName: lastName,
      email: _normalize(email),
      phone: phone,
      cpf: cpf,
      password: password,
      verificationToken: token,
    );

    return result.fold(
      (failure) {
        if (failure.code == 'INVALID_VERIFICATION_TOKEN' ||
            failure.code == 'EMAIL_NOT_VERIFIED') {
          // O token expirou (30 min): é preciso validar o email de novo.
          _verificationToken = null;
          _verifiedEmail = null;
          _codeExpiresAt = null;
        }
        return _setError(_messageFor(failure));
      },
      (_) {
        _status = RegisterStatus.success;
        notifyListeners();
        return true;
      },
    );
  }

  Future<bool> _sendCode(String email) async {
    _setLoading();

    final result = await _sendEmailCodeUseCase.execute(email: email);

    return result.fold(
      (failure) => _setError(_messageFor(failure)),
      (_) {
        _codeSentTo = email;
        _codeExpiresAt = DateTime.now().add(codeValidity);
        // Um código novo invalida o anterior, inclusive uma validação antiga.
        _verifiedEmail = null;
        _verificationToken = null;
        _status = RegisterStatus.initial;
        _startCooldown();
        notifyListeners();
        return true;
      },
    );
  }

  bool get _isCodeValid {
    final expiresAt = _codeExpiresAt;
    return expiresAt != null && expiresAt.isAfter(DateTime.now());
  }

  String _normalize(String email) => email.trim().toLowerCase();

  void _setLoading() {
    _status = RegisterStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  bool _setError(String message) {
    _status = RegisterStatus.error;
    _errorMessage = message;
    notifyListeners();
    return false;
  }

  String _messageFor(ApiFailure failure) {
    return switch (failure.code) {
      'EMAIL_REQUIRED' => 'Informe seu e-mail.',
      'EMAIL_IN_USE' =>
        'Já existe uma conta com esse e-mail. Entre ou use outro e-mail.',
      'RESEND_TOO_SOON' => 'Aguarde alguns segundos para pedir um novo código.',
      'CODE_REQUIRED' => 'Informe o código recebido.',
      'INVALID_CODE' => 'Código incorreto. Confira o e-mail e tente de novo.',
      'CODE_EXPIRED' => 'O código expirou. Peça um novo código.',
      'TOO_MANY_ATTEMPTS' => 'Muitas tentativas. Peça um novo código.',
      'EMAIL_NOT_VERIFIED' ||
      'INVALID_VERIFICATION_TOKEN' =>
        'A confirmação do e-mail expirou. Peça um novo código.',
      _ => failure.message,
    };
  }

  void _startCooldown() {
    _timer?.cancel();
    _resendSecondsLeft = resendCooldown.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _resendSecondsLeft--;
      if (_resendSecondsLeft <= 0) {
        _resendSecondsLeft = 0;
        timer.cancel();
      }
      notifyListeners();
    });
  }

  // O controller é descartado junto com a tela, mesmo com uma requisição em
  // andamento: a resposta que chegar depois é ignorada.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
