import 'package:finance_app_mobile/features/assistant/domain/services/voice_input_service.dart';
import 'package:finance_app_mobile/features/assistant/presentation/controllers/voice_input_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../assistant_fakes.dart';

void main() {
  late FakeVoiceInputService service;
  late VoiceInputController controller;
  late List<String> heard;

  setUp(() {
    service = FakeVoiceInputService();
    controller = VoiceInputController(service);
    heard = [];
  });

  tearDown(() => controller.dispose());

  group('VoiceInputController', () {
    test('começa parado, sem aviso', () {
      expect(controller.isListening, isFalse);
      expect(controller.issue, isNull);
      expect(controller.isSupported, isTrue);
    });

    test('sem suporte no aparelho, informa para esconder o botão', () {
      service.isSupported = false;
      expect(controller.isSupported, isFalse);
    });

    test('ouve e entrega a frase aos poucos', () async {
      await controller.start(onWords: heard.add);

      expect(controller.isListening, isTrue);
      service.say('gastei');
      service.say('gastei vinte reais');

      expect(heard, ['gastei', 'gastei vinte reais']);
      expect(controller.words, 'gastei vinte reais');
    });

    test('"parar" encerra e não mexe no que foi falado, sem aviso', () async {
      await controller.start(onWords: heard.add);
      service.say('gastei vinte reais');

      await controller.stop();

      expect(controller.isListening, isFalse);
      expect(controller.issue, isNull);
      expect(service.stops, 1);
      expect(heard, ['gastei vinte reais']);
    });

    test('"parar" sem ter falado nada não vira aviso', () async {
      await controller.start(onWords: heard.add);

      await controller.stop();

      expect(controller.issue, isNull);
    });

    test('silêncio longo com frase termina sem aviso', () async {
      await controller.start(onWords: heard.add);
      service.say('almoço trinta');

      service.finish();

      expect(controller.isListening, isFalse);
      expect(controller.issue, isNull);
    });

    test('terminou sozinho sem nada falado: "não ouvi nada"', () async {
      await controller.start(onWords: heard.add);

      service.finish();

      expect(controller.isListening, isFalse);
      expect(controller.issue, VoiceInputIssue.noSpeech);
    });

    test('permissão negada', () async {
      service.startFailure = VoiceInputIssue.permissionDenied;

      await controller.start(onWords: heard.add);

      expect(controller.isListening, isFalse);
      expect(controller.issue, VoiceInputIssue.permissionDenied);
    });

    test('permissão negada de vez', () async {
      service.startFailure = VoiceInputIssue.permissionPermanentlyDenied;

      await controller.start(onWords: heard.add);

      expect(controller.issue, VoiceInputIssue.permissionPermanentlyDenied);
    });

    test('reconhecimento indisponível', () async {
      service.startFailure = VoiceInputIssue.unavailable;

      await controller.start(onWords: heard.add);

      expect(controller.isListening, isFalse);
      expect(controller.issue, VoiceInputIssue.unavailable);
    });

    test('erro no meio da escuta vira aviso genérico', () async {
      await controller.start(onWords: heard.add);
      service.say('almoço');

      service.finish(VoiceInputIssue.failed);

      expect(controller.isListening, isFalse);
      expect(controller.issue, VoiceInputIssue.failed);
    });

    test('tentar de novo limpa o aviso antigo', () async {
      service.startFailure = VoiceInputIssue.failed;
      await controller.start(onWords: heard.add);
      expect(controller.issue, VoiceInputIssue.failed);

      service.startFailure = null;
      await controller.start(onWords: heard.add);

      expect(controller.issue, isNull);
      expect(controller.isListening, isTrue);
    });

    test('fechar o aviso o remove', () async {
      service.startFailure = VoiceInputIssue.failed;
      await controller.start(onWords: heard.add);

      controller.dismissIssue();

      expect(controller.issue, isNull);
    });

    test('cancelar solta o microfone e ignora frases atrasadas', () async {
      await controller.start(onWords: heard.add);
      final lateWords = service.onWords!;
      final lateDone = service.onDone!;

      await controller.cancel();
      lateWords('atrasado');
      lateDone(VoiceInputIssue.failed);

      expect(controller.isListening, isFalse);
      expect(controller.issue, isNull);
      expect(heard, isEmpty);
      expect(service.cancels, 1);
    });

    test('tocar duas vezes em "falar" não abre duas escutas', () async {
      await controller.start(onWords: heard.add);
      await controller.start(onWords: heard.add);

      expect(service.starts, 1);
    });

    test('"parar" com a escuta já encerrada não faz nada', () async {
      await controller.stop();

      expect(service.stops, 0);
    });

    test('abrir configurações chama o serviço', () async {
      await controller.openSettings();

      expect(service.settingsOpened, 1);
    });

    test('descartar o controle solta o microfone', () async {
      final other = VoiceInputController(service);
      await other.start(onWords: heard.add);

      other.dispose();

      expect(service.cancels, 1);
    });
  });
}
