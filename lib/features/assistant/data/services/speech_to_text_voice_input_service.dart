import 'package:app_settings/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../domain/services/voice_input_service.dart';

/// [VoiceInputService] com o pacote `speech_to_text` (reconhecimento de fala
/// do próprio sistema: SFSpeechRecognizer no iOS, SpeechRecognizer no Android).
///
/// Pede `onDevice: true`, ou seja, reconhecimento local:
/// * **iOS (13+)**: obrigatório. Se o iPhone não tem o idioma instalado para
///   uso local, a escuta falha e vira [VoiceInputIssue.unavailable]. Nunca cai
///   para os servidores da Apple.
/// * **Android 12+ (API 31)**: usa o reconhecedor local do sistema quando ele
///   existe. **Sem ele** (Android mais antigo ou sem o pacote do idioma), o
///   pacote usa o reconhecedor padrão do aparelho, que pode ser o do Google e
///   usar a internet. Isso é decisão do sistema: o Leme não consegue impedir.
///
/// Em qualquer caso o áudio **não passa pelo servidor do Leme**.
class SpeechToTextVoiceInputService implements VoiceInputService {
  /// Idioma do reconhecimento.
  static const localeId = 'pt_BR';

  /// Silêncio que encerra a escuta e tempo máximo de uma gravação.
  static const pauseFor = Duration(seconds: 4);
  static const listenFor = Duration(seconds: 60);

  final SpeechToText _speech;
  final Future<void> Function() _openSettings;

  /// Força o suporte (testes); `null` = decide pela plataforma.
  final bool? supportedOverride;

  SpeechToTextVoiceInputService({
    SpeechToText? speech,
    Future<void> Function()? openSettings,
    this.supportedOverride,
  }) : _speech = speech ?? SpeechToText(),
       _openSettings = openSettings ?? AppSettings.openAppSettings;

  bool _ready = false;
  bool _permissionRefused = false;
  bool _active = false;
  bool _finished = false;
  void Function(String words)? _onWords;
  void Function(VoiceInputIssue? issue)? _onDone;

  @override
  bool get isSupported =>
      supportedOverride ??
      (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS));

  @override
  Future<VoiceInputIssue?> start({
    required void Function(String words) onWords,
    required void Function(VoiceInputIssue? issue) onDone,
  }) async {
    await _end(discard: true);
    if (!_ready) {
      final issue = await _initialize();
      if (issue != null) return issue;
    }

    _onWords = onWords;
    _onDone = onDone;
    _active = true;
    _finished = false;
    try {
      await _speech.listen(
        onResult: (result) {
          if (_active) _onWords?.call(result.recognizedWords);
        },
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          partialResults: true,
          onDevice: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
          pauseFor: pauseFor,
          listenFor: listenFor,
        ),
      );
    } on ListenFailedException {
      // iOS: reconhecimento local indisponível para o idioma neste aparelho.
      _clear();
      return VoiceInputIssue.unavailable;
    } catch (_) {
      _clear();
      return VoiceInputIssue.failed;
    }
    return null;
  }

  Future<VoiceInputIssue?> _initialize() async {
    var ok = false;
    try {
      ok = await _speech.initialize(
        onError: (error) => _finish(issueForError(error.errorMsg)),
        onStatus: (status) {
          if (status == SpeechToText.doneStatus) _finish(null);
        },
      );
    } catch (_) {
      ok = false;
    }
    if (ok) {
      _ready = true;
      return null;
    }

    // "false" quase sempre é permissão negada; sem ela, é o aparelho sem
    // reconhecimento de voz.
    var granted = true;
    try {
      granted = await _speech.hasPermission;
    } catch (_) {}
    if (granted) return VoiceInputIssue.unavailable;
    // O sistema só pergunta uma vez em muitos casos (iOS) ou até "não
    // perguntar de novo" (Android): a segunda recusa é tratada como definitiva.
    final issue = _permissionRefused
        ? VoiceInputIssue.permissionPermanentlyDenied
        : VoiceInputIssue.permissionDenied;
    _permissionRefused = true;
    return issue;
  }

  @override
  Future<void> stop() async {
    if (!_active) return;
    try {
      await _speech.stop();
    } catch (_) {
      _finish(VoiceInputIssue.failed);
    }
  }

  @override
  Future<void> cancel() => _end(discard: true);

  @override
  Future<void> openSettings() => _openSettings();

  Future<void> _end({required bool discard}) async {
    final wasActive = _active || _speech.isListening;
    if (discard) _clear();
    if (!wasActive) return;
    try {
      await _speech.cancel();
    } catch (_) {}
  }

  void _clear() {
    _active = false;
    _finished = true;
    _onWords = null;
    _onDone = null;
  }

  void _finish(VoiceInputIssue? issue) {
    if (!_active || _finished) return;
    _finished = true;
    _active = false;
    final done = _onDone;
    _onWords = null;
    _onDone = null;
    done?.call(issue);
  }

  /// Códigos de erro do `speech_to_text` (`error_*`) em motivos do chat.
  @visibleForTesting
  static VoiceInputIssue issueForError(String code) {
    switch (code) {
      case 'error_permission':
        return VoiceInputIssue.permissionDenied;
      case 'error_no_match':
      case 'error_speech_timeout':
        return VoiceInputIssue.noSpeech;
      case 'error_language_not_supported':
      case 'error_language_unavailable':
      case 'error_speech_recognizer_disabled':
      // Como o Leme pede reconhecimento local, falta de rede/servidor do
      // reconhecedor também significa "não disponível aqui".
      case 'error_network':
      case 'error_network_timeout':
      case 'error_server':
      case 'error_server_disconnected':
        return VoiceInputIssue.unavailable;
      default:
        return VoiceInputIssue.failed;
    }
  }
}
