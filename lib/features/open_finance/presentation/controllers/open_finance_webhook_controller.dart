import 'package:flutter/foundation.dart';

import '../../../../core/security/biometric_service.dart';
import '../../../budget/presentation/controllers/safe_notifier.dart';
import '../../domain/entities/open_finance_webhook_credentials.dart';
import '../../domain/repositories/open_finance_webhook_repository.dart';

enum OpenFinanceWebhookStatus {
  loading,

  /// A API não tem credenciais: mostra "Gerar credenciais".
  noCredentials,

  /// Há credenciais e o token deste aparelho confere: "Visualizar".
  ready,

  /// Há credenciais, mas este aparelho não tem o token (outro aparelho ou app
  /// reinstalado): só dá para gerar novas.
  lostToken,

  /// O usuário ainda não entrou no Open Finance (HTTP 409).
  noLogin,

  /// Sem rede ou erro da API.
  error,
}

/// O token e os dados que a tela de credenciais mostra.
class OpenFinanceWebhookReveal {
  final String token;
  final String? webhookUrl;
  final String headerName;
  final String event;

  const OpenFinanceWebhookReveal({
    required this.token,
    required this.webhookUrl,
    required this.headerName,
    required this.event,
  });
}

/// Pede a senha da conta quando o aparelho não tem biometria nem bloqueio.
/// Devolve `true` se o usuário confirmou, `false` se desistiu.
typedef OpenFinanceWebhookPasswordPrompt = Future<bool> Function();

/// Gerar, ver e trocar as credenciais do webhook. Ver e trocar exigem
/// biometria (ou senha); gerar a primeira vez não.
class OpenFinanceWebhookController extends ChangeNotifier with SafeNotifier {
  final OpenFinanceWebhookRepository _repository;
  final BiometricService _biometric;

  OpenFinanceWebhookStatus _status = OpenFinanceWebhookStatus.loading;
  String? _message;
  OpenFinanceWebhookInfo? _info;
  OpenFinanceWebhookReveal? _reveal;
  bool _busy = false;

  OpenFinanceWebhookController(this._repository, this._biometric);

  OpenFinanceWebhookStatus get status => _status;

  /// Mensagem do estado de erro ou do último erro de uma ação.
  String? get message => _message;
  OpenFinanceWebhookInfo? get info => _info;

  /// Preenchido só depois de gerar ou de passar pela trava.
  OpenFinanceWebhookReveal? get reveal => _reveal;
  bool get busy => _busy;

  Future<void> load() async {
    _status = OpenFinanceWebhookStatus.loading;
    _message = null;
    _reveal = null;
    notifyListeners();

    final result = await _repository.getInfo();
    await result.fold(
      (failure) async {
        _message = failure.message;
        _status =
            failure.statusCode == OpenFinanceWebhookRepository.noLoginStatus
            ? OpenFinanceWebhookStatus.noLogin
            : OpenFinanceWebhookStatus.error;
      },
      (info) async {
        _info = info;
        if (!info.hasCredentials) {
          // Sem credenciais na API, o token do aparelho não vale mais nada.
          await _repository.clearLocalToken();
          _status = OpenFinanceWebhookStatus.noCredentials;
          return;
        }
        final local = await _repository.readLocalFingerprint();
        _status = local != null && local == info.fingerprint
            ? OpenFinanceWebhookStatus.ready
            : OpenFinanceWebhookStatus.lostToken;
      },
    );
    notifyListeners();
  }

  /// Primeira vez: sem trava. Devolve `false` com [message] preenchida.
  Future<bool> generate() async {
    if (_busy) return false;
    return _generate();
  }

  /// Trocar o token: antes da chamada passa pela trava. Devolve `false`
  /// também quando o usuário cancela a trava (sem mensagem de erro).
  Future<bool> regenerate(OpenFinanceWebhookPasswordPrompt askPassword) async {
    if (_busy) return false;
    _setBusy(true);
    final unlocked = await _unlock(askPassword);
    if (!unlocked) {
      _setBusy(false);
      return false;
    }
    return _generate();
  }

  /// Ver o token guardado: passa pela trava e só então lê do aparelho.
  Future<bool> view(OpenFinanceWebhookPasswordPrompt askPassword) async {
    if (_busy) return false;
    _setBusy(true);
    _message = null;
    final unlocked = await _unlock(askPassword);
    if (!unlocked) {
      _setBusy(false);
      return false;
    }
    final token = await _repository.readLocalToken();
    final info = _info;
    if (token == null || info == null) {
      // O token sumiu do aparelho entre abrir a tela e ver.
      _status = OpenFinanceWebhookStatus.lostToken;
      _setBusy(false);
      return false;
    }
    _reveal = _revealOf(token, info);
    _setBusy(false);
    return true;
  }

  /// `null` se a senha confere; senão, o texto para mostrar ao usuário.
  Future<String?> verifyPassword(String password) async {
    final result = await _repository.verifyPassword(password);
    return result.fold((failure) => failure.message, (_) => null);
  }

  /// Fecha a tela de credenciais e volta ao estado "Visualizar".
  void hideReveal() {
    if (_reveal == null) return;
    _reveal = null;
    notifyListeners();
  }

  Future<bool> _generate() async {
    _setBusy(true);
    _message = null;
    final result = await _repository.generate();
    final ok = result.fold(
      (failure) {
        _message = failure.message;
        if (failure.statusCode == OpenFinanceWebhookRepository.noLoginStatus) {
          _status = OpenFinanceWebhookStatus.noLogin;
        }
        return false;
      },
      (credentials) {
        _info = credentials.info;
        _reveal = _revealOf(credentials.token, credentials.info);
        _status = OpenFinanceWebhookStatus.ready;
        return true;
      },
    );
    _setBusy(false);
    return ok;
  }

  OpenFinanceWebhookReveal _revealOf(
    String token,
    OpenFinanceWebhookInfo info,
  ) => OpenFinanceWebhookReveal(
    token: token,
    webhookUrl: info.webhookUrl,
    headerName: info.headerName,
    event: info.event,
  );

  /// Biometria (ou o bloqueio do aparelho); sem nenhum dos dois, a senha da
  /// conta. Cancelar ou falhar não mostra nada.
  Future<bool> _unlock(OpenFinanceWebhookPasswordPrompt askPassword) async {
    if (await _biometric.isAvailable()) {
      return _biometric.authenticate(
        reason: 'Confirme que é você para ver as credenciais do webhook',
      );
    }
    return askPassword();
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }
}
