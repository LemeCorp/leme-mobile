import 'package:finance_app_mobile/features/assistant/data/services/speech_to_text_voice_input_service.dart';
import 'package:finance_app_mobile/features/assistant/domain/services/voice_input_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Reconhecedor de mentira: o teste decide se a permissão vale e dispara
/// frases, status e erros como o sistema faria.
class _FakeSpeech extends Fake implements SpeechToText {
  bool initializeResult = true;
  bool permission = true;
  Object? listenError;

  SpeechErrorListener? onError;
  SpeechStatusListener? onStatus;
  SpeechResultListener? onResult;
  SpeechListenOptions? options;

  int initializes = 0;
  int stops = 0;
  int cancels = 0;
  bool listening = false;

  @override
  bool get isListening => listening;

  @override
  Future<bool> get hasPermission async => permission;

  @override
  Future<bool> initialize({
    SpeechErrorListener? onError,
    SpeechStatusListener? onStatus,
    debugLogging = false,
    Duration finalTimeout = SpeechToText.defaultFinalTimeout,
    List<SpeechConfigOption>? options,
  }) async {
    initializes++;
    this.onError = onError;
    this.onStatus = onStatus;
    return initializeResult;
  }

  @override
  Future listen({
    SpeechResultListener? onResult,
    Duration? listenFor,
    Duration? pauseFor,
    String? localeId,
    SpeechSoundLevelChange? onSoundLevelChange,
    cancelOnError = false,
    partialResults = true,
    onDevice = false,
    ListenMode listenMode = ListenMode.confirmation,
    sampleRate = 0,
    SpeechListenOptions? listenOptions,
  }) async {
    if (listenError != null) throw listenError!;
    this.onResult = onResult;
    options = listenOptions;
    listening = true;
  }

  @override
  Future<void> stop() async {
    stops++;
    listening = false;
    onStatus?.call(SpeechToText.doneStatus);
  }

  @override
  Future<void> cancel() async {
    cancels++;
    listening = false;
  }

  void say(String words) => onResult?.call(
    SpeechRecognitionResult.init([
      SpeechRecognitionWords(words, null, 0.9),
    ], ResultType.partial),
  );
}

void main() {
  late _FakeSpeech speech;
  late SpeechToTextVoiceInputService service;
  late List<String> words;
  late List<VoiceInputIssue?> done;

  Future<VoiceInputIssue?> start() =>
      service.start(onWords: words.add, onDone: done.add);

  setUp(() {
    speech = _FakeSpeech();
    service = SpeechToTextVoiceInputService(
      speech: speech,
      openSettings: () async {},
    );
    words = [];
    done = [];
  });

  group('SpeechToTextVoiceInputService', () {
    test(
      'pede português do Brasil, texto parcial e reconhecimento local',
      () async {
        expect(await start(), isNull);

        final options = speech.options!;
        expect(options.localeId, 'pt_BR');
        expect(options.onDevice, isTrue);
        expect(options.partialResults, isTrue);
        expect(options.cancelOnError, isTrue);
      },
    );

    test('entrega as frases parciais', () async {
      await start();

      speech.say('gastei');
      speech.say('gastei vinte reais');

      expect(words, ['gastei', 'gastei vinte reais']);
    });

    test('inicializa o sistema uma vez só', () async {
      await start();
      await service.stop();
      await start();

      expect(speech.initializes, 1);
    });

    test(
      '"parar" encerra pelo sistema e avisa que acabou sem problema',
      () async {
        await start();

        await service.stop();

        expect(speech.stops, 1);
        expect(done, [null]);
      },
    );

    test('status "done" do sistema avisa uma única vez', () async {
      await start();

      speech.onStatus!(SpeechToText.doneStatus);
      speech.onStatus!(SpeechToText.doneStatus);

      expect(done, [null]);
    });

    test('erro do sistema durante a escuta vira o motivo certo', () async {
      await start();

      speech.onError!(SpeechRecognitionError('error_no_match', true));

      expect(done, [VoiceInputIssue.noSpeech]);
    });

    test('permissão negada na primeira vez', () async {
      speech
        ..initializeResult = false
        ..permission = false;

      expect(await start(), VoiceInputIssue.permissionDenied);
      expect(speech.listening, isFalse);
    });

    test('segunda recusa seguida vira "negada de vez"', () async {
      speech
        ..initializeResult = false
        ..permission = false;

      await start();

      expect(await start(), VoiceInputIssue.permissionPermanentlyDenied);
    });

    test('com permissão mas sem reconhecedor: indisponível', () async {
      speech
        ..initializeResult = false
        ..permission = true;

      expect(await start(), VoiceInputIssue.unavailable);
    });

    test('depois de liberar a permissão, volta a funcionar', () async {
      speech
        ..initializeResult = false
        ..permission = false;
      await start();

      speech
        ..initializeResult = true
        ..permission = true;

      expect(await start(), isNull);
    });

    test('idioma local indisponível (iOS) vira "indisponível"', () async {
      speech.listenError = ListenFailedException('sem idioma local');

      expect(await start(), VoiceInputIssue.unavailable);
    });

    test('erro inesperado ao ouvir vira falha genérica', () async {
      speech.listenError = StateError('boom');

      expect(await start(), VoiceInputIssue.failed);
    });

    test('cancelar solta o microfone e silencia o que ainda chegar', () async {
      await start();

      await service.cancel();
      speech.say('atrasado');
      speech.onStatus!(SpeechToText.doneStatus);

      expect(speech.cancels, 1);
      expect(words, isEmpty);
      expect(done, isEmpty);
    });

    test('abrir configurações chama o atalho', () async {
      var opened = 0;
      final other = SpeechToTextVoiceInputService(
        speech: speech,
        openSettings: () async => opened++,
      );

      await other.openSettings();

      expect(opened, 1);
    });

    test('suporte: só em Android e iOS, onde existe microfone do sistema', () {
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      for (final entry in {
        TargetPlatform.android: true,
        TargetPlatform.iOS: true,
        TargetPlatform.windows: false,
        TargetPlatform.macOS: false,
        TargetPlatform.linux: false,
      }.entries) {
        debugDefaultTargetPlatformOverride = entry.key;
        expect(service.isSupported, entry.value, reason: '${entry.key}');
      }
      expect(
        SpeechToTextVoiceInputService(
          speech: speech,
          supportedOverride: false,
        ).isSupported,
        isFalse,
      );
    });
  });

  group('issueForError', () {
    test('mapeia os códigos do sistema', () {
      final cases = {
        'error_permission': VoiceInputIssue.permissionDenied,
        'error_no_match': VoiceInputIssue.noSpeech,
        'error_speech_timeout': VoiceInputIssue.noSpeech,
        'error_language_not_supported': VoiceInputIssue.unavailable,
        'error_language_unavailable': VoiceInputIssue.unavailable,
        'error_speech_recognizer_disabled': VoiceInputIssue.unavailable,
        'error_network': VoiceInputIssue.unavailable,
        'error_server': VoiceInputIssue.unavailable,
        'error_audio': VoiceInputIssue.failed,
        'qualquer_outro': VoiceInputIssue.failed,
      };
      cases.forEach((code, issue) {
        expect(SpeechToTextVoiceInputService.issueForError(code), issue);
      });
    });
  });
}
