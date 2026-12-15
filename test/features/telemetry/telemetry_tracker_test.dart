import 'package:finance_app_mobile/features/telemetry/domain/constants/telemetry_events.dart';
import 'package:finance_app_mobile/features/telemetry/domain/entities/telemetry_delivery.dart';
import 'package:finance_app_mobile/features/telemetry/domain/usecases/telemetry_usecases.dart';
import 'package:finance_app_mobile/features/telemetry/presentation/telemetry_tracker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import 'telemetry_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeTelemetryRepository repository;
  late DateTime now;
  late TelemetryTracker tracker;

  TelemetryTracker build() => TelemetryTracker(
    GetTelemetryContextUseCase(repository),
    SendTelemetryEventsUseCase(repository),
    clock: () => now,
  );

  setUp(() {
    repository = FakeTelemetryRepository();
    now = DateTime.utc(2026, 12, 11, 12);
    tracker = build();
  });

  tearDown(() => tracker.stop());

  group('envio', () {
    test('manda os eventos num lote só, com o contexto da instalação', () async {
      tracker.track(TelemetryEvents.appOpen);
      tracker.screenView('/login');
      await tracker.flush();

      expect(repository.sent, hasLength(1));
      final batch = repository.sent.single;
      expect(batch.context.anonymousId, 'anon-0000-0001');
      expect(batch.context.platform, 'ANDROID');
      expect(batch.sessionId, tracker.sessionId);
      expect(batch.names, ['app_open', 'screen_view']);
      expect(batch.events.last.properties, {'screen': '/login'});
      expect(tracker.pending, 0);
    });

    test('cada evento leva um id próprio e o horário do aparelho', () async {
      tracker.track(TelemetryEvents.appOpen);
      now = now.add(const Duration(minutes: 2));
      tracker.track(TelemetryEvents.loginCompleted);
      await tracker.flush();

      final events = repository.sent.single.events;
      expect(events[0].id, isNot(events[1].id));
      expect(events[0].id, hasLength(32));
      expect(events[1].occurredAt.difference(events[0].occurredAt).inMinutes, 2);
    });

    test('lote nunca passa de 50 eventos', () async {
      for (var i = 0; i < 120; i++) {
        tracker.track(TelemetryEvents.appOpen);
      }
      await tracker.flush();

      expect(repository.sent.every((b) => b.events.length <= 50), isTrue);
      expect(
        repository.sent.fold<int>(0, (sum, b) => sum + b.events.length),
        120,
      );
      expect(tracker.pending, 0);
    });

    test('flush sem nada na fila não chama o servidor', () async {
      await tracker.flush();
      expect(repository.sent, isEmpty);
    });
  });

  group('falhas', () {
    test('sem rede o evento fica na fila e sai, com o mesmo id, na próxima', () async {
      repository.results.add(const Left('sem rede'));
      tracker.track(TelemetryEvents.appOpen);

      await tracker.flush();
      expect(tracker.pending, 1);

      await tracker.flush();
      expect(tracker.pending, 0);
      expect(repository.sent, hasLength(2));
      expect(
        repository.sent[1].events.single.id,
        repository.sent[0].events.single.id,
        reason: 'o reenvio repete o id, e o backend não duplica',
      );
    });

    test('recusa definitiva tira o lote da fila sem insistir', () async {
      repository.results.add(const Right(TelemetryDelivery.dropped));
      tracker.track(TelemetryEvents.appOpen);

      await tracker.flush();

      expect(tracker.pending, 0);
      expect(repository.sent, hasLength(1));
    });

    test('com o servidor falhando, a fila para de crescer em 500', () async {
      repository.results.add(const Left('fora do ar'));
      tracker.track(TelemetryEvents.appOpen);
      await tracker.flush();

      for (var i = 0; i < 600; i++) {
        tracker.track(TelemetryEvents.appOpen);
      }

      expect(tracker.pending, TelemetryTracker.maxQueued);
      expect(
        repository.sent,
        hasLength(1),
        reason: 'depois de uma falha, só o intervalo de espera reenvia',
      );
    });

    test('evento com mais de 6 dias não é enviado', () async {
      tracker.track(TelemetryEvents.appOpen);
      now = now.add(const Duration(days: 7));
      tracker.track(TelemetryEvents.loginCompleted);

      await tracker.flush();

      expect(repository.sent.single.names, ['login_completed']);
    });

    test('aparelho sem suporte desliga a telemetria de vez', () async {
      repository.contextResult = const Left('Telemetria só em Android e iOS');
      tracker.track(TelemetryEvents.appOpen);

      await tracker.flush();
      tracker.track(TelemetryEvents.appOpen);
      await tracker.flush();

      expect(repository.sent, isEmpty);
      expect(tracker.pending, 0);
    });
  });

  group('telas', () {
    test('rota fora do formato do backend é ignorada', () async {
      tracker.screenView('Login');
      tracker.screenView('/Plans');
      tracker.screenView('/com espaço');
      await tracker.flush();

      expect(repository.sent, isEmpty);
    });

    test('a home leva a aba atual', () async {
      tracker.homeTabChanged(TelemetryHomeTabs.cartoes);
      now = now.add(const Duration(seconds: 5));
      tracker.screenView('/home'); // voltando de outra tela
      await tracker.flush();

      expect(
        [for (final e in repository.sent.single.events) e.properties],
        [
          {'screen': '/home', 'tab': 'cartoes'},
          {'screen': '/home', 'tab': 'cartoes'},
        ],
      );
    });

    test('a mesma tela duas vezes em menos de 1 s conta uma só', () async {
      tracker.screenView('/plans');
      now = now.add(const Duration(milliseconds: 300));
      tracker.screenView('/plans');
      now = now.add(const Duration(seconds: 2));
      tracker.screenView('/plans');
      await tracker.flush();

      expect(repository.sent.single.events, hasLength(2));
    });

    test('trocar de aba conta como outra tela', () async {
      tracker.homeTabChanged(TelemetryHomeTabs.inicio);
      tracker.homeTabChanged(TelemetryHomeTabs.fixas);
      await tracker.flush();

      expect(repository.sent.single.events, hasLength(2));
    });
  });

  group('travas de plano', () {
    test('leva o código do recurso', () async {
      tracker.paywallShown('MAX_CARDS');
      await tracker.flush();

      final event = repository.sent.single.events.single;
      expect(event.name, 'paywall_shown');
      expect(event.properties, {'feature': 'MAX_CARDS'});
    });

    test('código fora do formato não é enviado', () async {
      tracker.paywallShown('max cards');
      tracker.paywallShown('');
      await tracker.flush();

      expect(repository.sent, isEmpty);
    });
  });

  group('Timão Agente', () {
    test('assistant_opened vai sem propriedades (nada do que se digita)', () async {
      tracker.assistantOpened();
      await tracker.flush();

      final event = repository.sent.single.events.single;
      expect(event.name, 'assistant_opened');
      expect(event.properties, isEmpty);
    });

    test('paywall do Timão leva AI_ASSISTANT', () async {
      tracker.paywallShown('AI_ASSISTANT');
      await tracker.flush();

      final event = repository.sent.single.events.single;
      expect(event.name, 'paywall_shown');
      expect(event.properties, {'feature': 'AI_ASSISTANT'});
    });
  });

  group('ciclo de vida', () {
    test('ir para o segundo plano envia a fila', () async {
      tracker.track(TelemetryEvents.appOpen);

      tracker.didChangeAppLifecycleState(AppLifecycleState.paused);
      await tracker.flush();

      expect(repository.sent, hasLength(1));
      expect(tracker.pending, 0);
    });

    test('voltar em menos de 30 min continua a mesma sessão', () async {
      final session = tracker.sessionId;
      tracker.didChangeAppLifecycleState(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 10));
      tracker.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tracker.flush();

      expect(tracker.sessionId, session);
      expect(tracker.pending, 0, reason: 'nenhuma abertura nova foi contada');
      expect(repository.sent, isEmpty);
    });

    test('voltar depois de 30 min abre outra sessão e conta a abertura', () async {
      tracker.track(TelemetryEvents.appOpen);
      final first = tracker.sessionId;

      tracker.didChangeAppLifecycleState(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 31));
      tracker.didChangeAppLifecycleState(AppLifecycleState.resumed);
      tracker.screenView('/login');
      await tracker.flush();

      expect(tracker.sessionId, isNot(first));
      expect(repository.sent.length, greaterThanOrEqualTo(2));
      expect(
        repository.sent.map((b) => b.sessionId).toSet(),
        {first, tracker.sessionId},
      );
      for (final batch in repository.sent) {
        expect(
          batch.events.every((e) => e.sessionId == batch.sessionId),
          isTrue,
          reason: 'um lote nunca mistura sessões',
        );
      }
      final last = repository.sent.last;
      expect(last.names, ['app_open', 'screen_view']);
    });
  });
}
