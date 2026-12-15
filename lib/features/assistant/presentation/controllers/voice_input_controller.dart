import 'package:flutter/foundation.dart';

import '../../domain/services/voice_input_service.dart';

/// Estado do botão de microfone do chat do Timão.
///
/// Liga o [VoiceInputService] ao campo de texto: [start] ouve e entrega a frase
/// aos poucos em `onWords`; [stop] encerra deixando o texto no campo para o
/// usuário revisar (nunca envia sozinho); [cancel] solta o microfone sem
/// aviso (fechar o chat, trocar de tela, mandar a mensagem).
class VoiceInputController extends ChangeNotifier {
  final VoiceInputService _service;

  VoiceInputController(this._service);

  bool _listening = false;
  bool _starting = false;
  VoiceInputIssue? _issue;
  String _words = '';
  bool _userStopped = false;
  int _session = 0;
  bool _disposed = false;

  /// O microfone existe neste aparelho (falso esconde o botão).
  bool get isSupported => _service.isSupported;

  /// Ouvindo agora (ou abrindo o microfone): o botão vira "parar".
  bool get isListening => _listening || _starting;

  /// Por que a voz não funcionou; `null` = sem aviso.
  VoiceInputIssue? get issue => _issue;

  /// Última frase reconhecida na escuta atual.
  String get words => _words;

  /// Começa a ouvir. [onWords] recebe a frase inteira reconhecida até agora.
  Future<void> start({required void Function(String words) onWords}) async {
    if (isListening || _disposed) return;
    final session = ++_session;
    _issue = null;
    _words = '';
    _userStopped = false;
    _starting = true;
    notifyListeners();

    final failure = await _service.start(
      onWords: (words) {
        if (session != _session || _disposed) return;
        _words = words;
        onWords(words);
      },
      onDone: (issue) {
        if (session != _session) return;
        _listening = false;
        _starting = false;
        _issue =
            issue ??
            (!_userStopped && _words.trim().isEmpty
                ? VoiceInputIssue.noSpeech
                : null);
        notifyListeners();
      },
    );

    if (session != _session) {
      // Cancelado enquanto abria o microfone.
      if (failure == null) await _service.cancel();
      return;
    }
    _starting = false;
    if (failure != null) {
      _listening = false;
      _issue = failure;
      notifyListeners();
      return;
    }
    if (_userStopped) {
      // Tocou em "parar" antes de o microfone abrir.
      notifyListeners();
      await _service.stop();
      return;
    }
    _listening = true;
    notifyListeners();
  }

  /// "Parar": termina a escuta e mantém o texto reconhecido.
  Future<void> stop() async {
    if (!isListening) return;
    _userStopped = true;
    _listening = false;
    _starting = false;
    notifyListeners();
    await _service.stop();
  }

  /// Solta o microfone e ignora o que ainda chegaria.
  Future<void> cancel() async {
    final wasBusy = isListening;
    _session++;
    _listening = false;
    _starting = false;
    if (wasBusy) notifyListeners();
    await _service.cancel();
  }

  /// Fecha o aviso de voz.
  void dismissIssue() {
    if (_issue == null) return;
    _issue = null;
    notifyListeners();
  }

  /// "Abrir configurações" do aviso de permissão negada de vez.
  Future<void> openSettings() async {
    try {
      await _service.openSettings();
    } catch (_) {}
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _session++;
    _service.cancel();
    super.dispose();
  }
}
