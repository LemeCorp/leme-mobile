import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/usecases/generate_account_deletion_token_usecase.dart';

enum AccountDeletionStatus { initial, loading, ready, error }

/// Gera o token de exclusão da conta e conta o tempo que ele ainda vale.
/// O token só existe em memória enquanto está valendo: ao expirar é descartado.
class AccountDeletionController extends ChangeNotifier {
  final GenerateAccountDeletionTokenUseCase _generateTokenUseCase;

  AccountDeletionController(this._generateTokenUseCase);

  AccountDeletionStatus _status = AccountDeletionStatus.initial;
  String? _token;
  String? _errorMessage;
  int _secondsLeft = 0;
  int _totalSeconds = 0;
  Timer? _timer;
  bool _disposed = false;

  AccountDeletionStatus get status => _status;
  String? get token => _token;
  String? get errorMessage => _errorMessage;
  int get secondsLeft => _secondsLeft;
  bool get isLoading => _status == AccountDeletionStatus.loading;
  bool get hasActiveToken => _token != null;

  /// Já houve um token nesta tela e o tempo dele acabou.
  bool get expired =>
      _status == AccountDeletionStatus.ready && _token == null;

  /// Quanto do tempo do token ainda resta, de 1 (acabou de ser gerado) a 0.
  double get progress => _totalSeconds == 0 ? 0 : _secondsLeft / _totalSeconds;

  /// Tempo restante no formato `m:ss`.
  String get countdownLabel {
    final minutes = _secondsLeft ~/ 60;
    final seconds = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Gera um token novo. O servidor invalida o anterior, então o antigo some
  /// da tela antes mesmo da resposta.
  Future<bool> generate() async {
    _stopCountdown();
    _token = null;
    _errorMessage = null;
    _status = AccountDeletionStatus.loading;
    _notify();

    final result = await _generateTokenUseCase.execute();
    if (_disposed) return false;

    return result.fold(
      (failure) {
        _errorMessage = failure.message;
        _status = AccountDeletionStatus.error;
        _notify();
        return false;
      },
      (generated) {
        _token = generated.value;
        _totalSeconds = generated.validity.inSeconds;
        _secondsLeft = _totalSeconds;
        _status = AccountDeletionStatus.ready;
        _startCountdown();
        _notify();
        return true;
      },
    );
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _secondsLeft = _secondsLeft > 0 ? _secondsLeft - 1 : 0;
      if (_secondsLeft == 0) {
        _stopCountdown();
        _token = null;
      }
      _notify();
    });
  }

  void _stopCountdown() {
    _timer?.cancel();
    _timer = null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopCountdown();
    super.dispose();
  }
}
