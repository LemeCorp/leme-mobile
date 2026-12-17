import 'dart:async';

import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:finance_app_mobile/features/support/domain/entities/support_conversation.dart';
import 'package:finance_app_mobile/features/support/domain/entities/support_message.dart';
import 'package:finance_app_mobile/features/support/domain/entities/support_send_result.dart';
import 'package:finance_app_mobile/features/support/domain/repositories/support_repository.dart';
import 'package:finance_app_mobile/features/support/domain/usecases/support_usecases.dart';
import 'package:finance_app_mobile/features/support/presentation/controllers/support_controller.dart';
import 'package:finance_app_mobile/features/support/presentation/pages/support_page.dart';
import 'package:finance_app_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class FakeSupportRepository implements SupportRepository {
  Either<ApiFailure, SupportConversation?> conversationResult =
      const Right(null);
  final List<Either<ApiFailure, SupportSendResult>> sendResults = [];
  Either<ApiFailure, void> readResult = const Right(null);

  Completer<Either<ApiFailure, SupportConversation?>>? nextConversation;
  Completer<Either<ApiFailure, SupportSendResult>>? nextSend;

  int getCalls = 0;
  int sendCalls = 0;
  int readCalls = 0;
  final List<String> sentTexts = [];

  @override
  Future<Either<ApiFailure, SupportConversation?>> getConversation() async {
    getCalls++;
    final pending = nextConversation;
    if (pending != null) {
      nextConversation = null;
      return pending.future;
    }
    return conversationResult;
  }

  @override
  Future<Either<ApiFailure, SupportSendResult>> sendMessage(String text) async {
    sendCalls++;
    sentTexts.add(text);
    final pending = nextSend;
    if (pending != null) {
      nextSend = null;
      return pending.future;
    }
    if (sendResults.isNotEmpty) return sendResults.removeAt(0);
    return Right(
      SupportSendResult(
        message: _message('sent-$sendCalls', SupportSender.user, text),
        conversationId: 'conv-1',
        conversationStatus: SupportConversationStatus.open,
      ),
    );
  }

  @override
  Future<Either<ApiFailure, void>> markRead() async {
    readCalls++;
    return readResult;
  }
}

SupportMessage _message(
  String id,
  SupportSender from,
  String text, {
  DateTime? at,
}) {
  return SupportMessage(
    id: id,
    from: from,
    text: text,
    createdAt: at ?? DateTime(2026, 12, 17, 10, 30),
  );
}

SupportConversation _conversation({
  SupportConversationStatus status = SupportConversationStatus.open,
  int unreadCount = 0,
  List<SupportMessage>? messages,
}) {
  final list = messages ?? const <SupportMessage>[];
  return SupportConversation(
    id: 'conv-1',
    status: status,
    lastMessageAt: list.isEmpty ? null : list.last.createdAt,
    unreadCount: unreadCount,
    messages: list,
  );
}

SupportController _buildController(FakeSupportRepository repository) {
  return SupportController(
    GetSupportConversationUseCase(repository),
    SendSupportMessageUseCase(repository),
    MarkSupportReadUseCase(repository),
  );
}

Widget _app(SupportController controller, {Map<String, WidgetBuilder>? routes}) {
  return MaterialApp(
    theme: AppTheme.dark,
    routes: routes ?? const {},
    home: SupportPage(controller: controller),
  );
}

void main() {
  late FakeSupportRepository repository;
  late SupportController controller;

  setUp(() {
    repository = FakeSupportRepository();
    controller = _buildController(repository);
  });

  tearDown(() {
    controller.stopPolling();
    controller.dispose();
  });

  testWidgets('carrega a conversa vazia com "Fale com a gente", contador e '
      'envio', (tester) async {
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    expect(find.text('Suporte ao cliente'), findsOneWidget);
    expect(find.text('Fale com a gente'), findsOneWidget);
    expect(find.text('0/2000'), findsOneWidget);

    // Sem texto, o botão de enviar fica desligado.
    final sendButton = find.byTooltip('Enviar');
    expect(tester.widget<IconButton>(
      find.descendant(of: sendButton, matching: find.byType(IconButton)),
    ).onPressed, isNull);

    await tester.enterText(
      find.byType(TextField),
      'Olá, preciso de ajuda com a fatura',
    );
    await tester.pump();
    expect(find.text('34/2000'), findsOneWidget);

    await tester.tap(sendButton);
    await tester.pumpAndSettle();

    expect(repository.sentTexts, ['Olá, preciso de ajuda com a fatura']);
    expect(find.text('Olá, preciso de ajuda com a fatura'), findsOneWidget);
    expect(find.text('Fale com a gente'), findsNothing);
    expect(find.text('0/2000'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty);
  });

  testWidgets('mostra mensagens do usuário à direita e do suporte à esquerda, '
      'com horário, e renderiza HTML como texto', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    repository.conversationResult = Right(
      _conversation(
        messages: [
          _message(
            'm1',
            SupportSender.user,
            'Oi, meu cartão não aparece',
            at: DateTime(2026, 12, 17, 9, 5),
          ),
          _message(
            'm2',
            SupportSender.admin,
            'Olá! Pode me enviar a mensagem que aparece?',
            at: DateTime(2026, 12, 17, 9, 40),
          ),
          _message(
            'm3',
            SupportSender.admin,
            '<b>Não</b> consigo ver <script>alert(1)</script>',
            at: DateTime(2026, 12, 17, 9, 41),
          ),
        ],
      ),
    );

    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    final userMessage = find.text('Oi, meu cartão não aparece');
    final supportMessage =
        find.text('Olá! Pode me enviar a mensagem que aparece?');
    expect(userMessage, findsOneWidget);
    expect(supportMessage, findsOneWidget);

    expect(tester.getCenter(userMessage).dx, greaterThan(200));
    expect(tester.getCenter(supportMessage).dx, lessThan(200));
    expect(find.text('<b>Não</b> consigo ver <script>alert(1)</script>'),
        findsOneWidget);
    // Sem interpretar HTML/Markdown: o conteúdo aparece literalmente.
    expect(find.text('Não consigo ver alert(1)'), findsNothing);

    expect(find.text('09:05'), findsOneWidget);
    expect(find.text('09:40'), findsOneWidget);
    expect(find.text('09:41'), findsOneWidget);
  });

  testWidgets('plano gratuito: explica o benefício e "Ver planos" abre a '
      'rota interna; ao voltar com plano pago, libera o chat', (tester) async {
    repository.conversationResult = const Left(
      ApiFailure(
        'O suporte ao cliente está disponível apenas nos planos pagos.',
        code: 'SUPPORT_REQUIRES_PAID_PLAN',
        statusCode: 403,
      ),
    );

    await tester.pumpWidget(
      _app(
        controller,
        routes: {
          AppRoutes.plans: (_) => Scaffold(
            appBar: AppBar(),
            body: const Text('Tela de planos'),
          ),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Suporte exclusivo para assinantes'), findsOneWidget);
    expect(find.text('Ver planos'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    // Agora o usuário assinou: ao voltar dos planos a tela recarrega.
    repository.conversationResult = Right(
      _conversation(
        messages: [_message('m1', SupportSender.admin, 'Bem-vindo ao suporte!')],
      ),
    );

    await tester.tap(find.text('Ver planos'));
    await tester.pumpAndSettle();
    expect(find.text('Tela de planos'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Bem-vindo ao suporte!'), findsOneWidget);
    expect(find.text('Fale com a gente'), findsNothing);
  });

  testWidgets('erro ao carregar mostra "Tentar de novo" e recupera', (
    tester,
  ) async {
    repository.conversationResult = const Left(
      ApiFailure('Sem conexão com o servidor.'),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: SupportPage(key: UniqueKey(), controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar'), findsOneWidget);
    expect(find.text('Sem conexão com o servidor.'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);

    repository.conversationResult = Right(
      _conversation(
        messages: [_message('m1', SupportSender.admin, 'Tudo certo por aqui!')],
      ),
    );
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar'), findsNothing);
    expect(find.text('Tudo certo por aqui!'), findsOneWidget);
  });

  testWidgets('envio em andamento desabilita o botão e evita duplicidade; '
      'erro mantém o texto para tentar de novo', (tester) async {
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    final pending = Completer<Either<ApiFailure, SupportSendResult>>();
    repository.nextSend = pending;

    await tester.enterText(find.byType(TextField), 'Mensagem importante');
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump();

    expect(repository.sendCalls, 1);
    expect(controller.sending, isTrue);
    // Tocar de novo enquanto envia não dispara outro envio.
    await tester.tap(find.byTooltip('Enviar'), warnIfMissed: false);
    await tester.pump();
    expect(repository.sendCalls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pending.complete(
      const Left(ApiFailure('Não foi possível enviar sua mensagem.')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível enviar sua mensagem.'), findsOneWidget);
    // O texto continua no campo para o usuário tentar de novo.
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Mensagem importante',
    );
    expect(controller.sending, isFalse);

    // Ao editar, o aviso de erro some.
    await tester.enterText(find.byType(TextField), 'Mensagem importante 2');
    await tester.pump();
    expect(find.text('Não foi possível enviar sua mensagem.'), findsNothing);

    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();

    expect(repository.sentTexts, ['Mensagem importante', 'Mensagem importante 2']);
    expect(find.text('Mensagem importante 2'), findsOneWidget);
    expect(find.text('0/2000'), findsOneWidget);
  });

  testWidgets('conversa encerrada mostra aviso e some ao reabrir pelo envio', (
    tester,
  ) async {
    repository.conversationResult = Right(
      _conversation(
        status: SupportConversationStatus.closed,
        messages: [
          _message('m1', SupportSender.admin, 'Atendimento finalizado.'),
        ],
      ),
    );
    repository.sendResults.add(
      Right(
        SupportSendResult(
          message: _message('m2', SupportSender.user, 'Ainda preciso de ajuda'),
          conversationId: 'conv-1',
          conversationStatus: SupportConversationStatus.open,
        ),
      ),
    );

    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Atendimento encerrado. Envie uma nova mensagem para reabrir a conversa.',
      ),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Ainda preciso de ajuda');
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Atendimento encerrado. Envie uma nova mensagem para reabrir a conversa.',
      ),
      findsNothing,
    );
    expect(find.text('Ainda preciso de ajuda'), findsOneWidget);
  });

  testWidgets('limita a mensagem a 2000 caracteres e marca a leitura ao abrir '
      'com novas do suporte', (tester) async {
    repository.conversationResult = Right(
      _conversation(
        unreadCount: 1,
        messages: [
          _message('m1', SupportSender.admin, 'Resposta nova do time'),
        ],
      ),
    );

    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    expect(repository.readCalls, 1);
    expect(find.text('Resposta nova do time'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'a' * 2050);
    await tester.pump();
    expect(find.text('2000/2000'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text.length,
      2000,
    );
  });

  testWidgets('carregando mostra timão e "Carregando conversa…"', (
    tester,
  ) async {
    final pending = Completer<Either<ApiFailure, SupportConversation?>>();
    repository.nextConversation = pending;

    await tester.pumpWidget(_app(controller));
    await tester.pump();
    await tester.pump();

    expect(find.text('Carregando conversa…'), findsOneWidget);
    expect(find.byType(LemeLoader), findsOneWidget);

    pending.complete(const Right(null));
    await tester.pumpAndSettle();
    expect(find.text('Fale com a gente'), findsOneWidget);
  });
}
