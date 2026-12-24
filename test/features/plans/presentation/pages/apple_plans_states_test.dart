// O aviso de `material.dart` obsoleto vale para o app inteiro (ainda não há
// `material_ui` no projeto); aqui ele só repetiria o ruído do analyze.
// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/core/widgets/leme/leme.dart';
import 'package:finance_app_mobile/core/error/api_failure.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/plan.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription.dart';
import 'package:finance_app_mobile/features/plans/domain/entities/subscription_payment.dart';
import 'package:finance_app_mobile/features/plans/domain/repositories/plan_repository.dart';
import 'package:finance_app_mobile/features/plans/domain/services/iap_service.dart';
import 'package:finance_app_mobile/features/plans/domain/services/payment_provider_resolver.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_plans_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_user_plan_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/apple_purchase_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plans_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/subscription_controller.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/my_subscription_page.dart';
import 'package:finance_app_mobile/features/plans/presentation/pages/plans_page.dart';
import 'package:finance_app_mobile/features/plans/presentation/widgets/apple_plan_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

import '../../fakes.dart';
import '../../iap_fakes.dart';

class _PlanRepository implements PlanRepository {
  Plan? userPlan;

  @override
  Future<Either<String, List<Plan>>> getPlans() async =>
      Right([freePlan, plusPlanApple, proPlanApple]);

  @override
  Future<Either<String, Plan?>> getUserPlan() async => Right(userPlan);
}

/// Loja falsa com "portões": o teste decide quando a consulta de preços e a
/// restauração terminam, para poder olhar a tela enquanto ainda carrega.
class _GatedIap extends FakeIapService {
  Completer<void>? queryGate;
  Completer<void>? restoreGate;

  @override
  Future<IapCatalog> queryProducts(Set<String> ids) async {
    if (queryGate != null) await queryGate!.future;
    return super.queryProducts(ids);
  }

  @override
  Future<int> restore() async {
    if (restoreGate != null) await restoreGate!.future;
    return super.restore();
  }
}

/// Backend falso que segura a validação da compra (estado "confirmando").
class _GatedRepository extends FakeSubscriptionRepository {
  Completer<void>? appleGate;

  @override
  Future<Either<ApiFailure, Subscription>> registerAppleTransaction({
    required String productId,
    required String transactionId,
    required String signedTransaction,
  }) async {
    if (appleGate != null) await appleGate!.future;
    return super.registerAppleTransaction(
      productId: productId,
      transactionId: transactionId,
      signedTransaction: signedTransaction,
    );
  }
}

Widget _app(Widget page, {double textScale = 1}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.dark,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: page,
);

/// Palavras que levariam o usuário a pagar fora da Apple (ou que a Apple
/// reprova numa tela de compra do iPhone).
final _forbidden = RegExp(
  r'cart[ãa]o|\bpix\b|boleto|asaas|fatura|android|\bbanco\b|gr[áa]tis|gratuit|'
  r'\bsite\b|\bpague|\bteste\b|link de pagamento',
  caseSensitive: false,
);

/// Telas de assinatura do iPhone (modo Apple), estado a estado. Nenhum plugin
/// é tocado; o modo vem do resolvedor, nunca de `Platform`.
void main() {
  late _GatedRepository repository;
  late _PlanRepository planRepository;
  late _GatedIap iap;
  late ApplePurchaseController apple;
  late List<Uri> launched;
  late List<Uri> opened;
  var openLinkResult = true;

  Future<bool> openLink(Uri uri) async {
    opened.add(uri);
    return openLinkResult;
  }

  void register(TargetPlatform platform) {
    final resolver = PaymentProviderResolver(platform: () => platform);
    GetIt.instance.registerSingleton<PaymentProviderResolver>(resolver);
    apple = ApplePurchaseController(
      iap: iap,
      resolver: resolver,
      register: RegisterAppleTransactionUseCase(repository),
      getSubscription: GetSubscriptionUseCase(repository),
      userId: () async => 'u1',
      launch: (uri) async {
        launched.add(uri);
        return true;
      },
    );
    GetIt.instance.registerSingleton<ApplePurchaseController>(apple);
    GetIt.instance.registerSingleton<SubscriptionController>(
      SubscriptionController(
        GetSubscriptionUseCase(repository),
        GetPaymentHistoryUseCase(repository),
        PreviewPlanChangeUseCase(repository),
        ChangePlanUseCase(repository),
        CancelSubscriptionUseCase(repository),
        ReactivateSubscriptionUseCase(repository),
        RetryPaymentUseCase(repository),
      ),
    );
    GetIt.instance.registerSingleton<PlansController>(
      PlansController(
        GetPlansUseCase(planRepository),
        GetUserPlanUseCase(planRepository),
        GetSubscriptionUseCase(repository),
      ),
    );
  }

  setUp(() {
    repository = _GatedRepository();
    planRepository = _PlanRepository();
    iap = _GatedIap();
    launched = [];
    opened = [];
    openLinkResult = true;
  });

  tearDown(() => GetIt.instance.reset());

  /// Tela de iPhone 14 (390x844). [tall] dá altura para ver tudo sem rolar.
  void phone(WidgetTester tester, {double width = 390, double height = 844}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, height);
    addTearDown(tester.view.reset);
  }

  Subscription appleSub({
    SubscriptionStatus status = SubscriptionStatus.active,
    Plan? plan,
  }) => buildSubscription(
    status: status,
    plan: plan ?? plusPlanApple,
    source: SubscriptionSource.apple,
    manageUrl: 'https://apps.apple.com/account/subscriptions',
  );

  Future<void> openPlans(
    WidgetTester tester, {
    bool settle = true,
    double textScale = 1,
  }) async {
    await apple.start();
    await tester.pumpWidget(
      _app(PlansPage(openLink: openLink), textScale: textScale),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Todo o texto visível da tela (Text e RichText).
  List<String> texts(WidgetTester tester) => [
    for (final w in tester.widgetList<RichText>(find.byType(RichText)))
      w.text.toPlainText(),
  ];

  void expectNoSteering(WidgetTester tester) {
    for (final text in texts(tester)) {
      expect(
        _forbidden.hasMatch(text),
        isFalse,
        reason: 'texto que leva a pagar fora da Apple: "$text"',
      );
    }
  }

  /// Botão principal de compra pelo rótulo (em "carregando" o texto some e só
  /// resta o indicador, por isso não dá para achar pelo texto).
  Finder primary(String label) =>
      find.byWidgetPredicate((w) => w is LemePrimaryButton && w.label == label);

  /// O botão aceita toque? (carregando ou travado = não)
  bool canPress(WidgetTester tester, String label) =>
      tester
          .widget<ElevatedButton>(
            find.descendant(
              of: primary(label),
              matching: find.byType(ElevatedButton),
            ),
          )
          .onPressed !=
      null;

  /// O link de texto ("Restaurar compras", ...) aceita toque?
  bool linkEnabled(WidgetTester tester, String label) =>
      tester
          .widget<TextButton>(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(TextButton),
            ),
          )
          .onPressed !=
      null;

  void expectLegalFooterVisible(WidgetTester tester, {double height = 844}) {
    for (final label in [
      'Termos de Uso',
      'Política de Privacidade',
      'Restaurar compras',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
      expect(
        tester.getRect(find.text(label)).bottom,
        lessThanOrEqualTo(height),
        reason: '$label fora da tela',
      );
    }
  }

  group('Planos no iPhone: catálogo', () {
    testWidgets('mostra nome, duração, preço da App Store e botão por plano', (
      tester,
    ) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);

      await openPlans(tester);

      expect(find.text('Plus'), findsWidgets);
      expect(find.text('Pro'), findsWidgets);
      expect(find.text('Mensal'), findsNWidgets(2));
      expect(
        find.textContaining('R\$ 12,90', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('R\$ 24,90', findRichText: true),
        findsOneWidget,
      );
      // Nunca o preço do backend.
      expect(find.textContaining('9,90', findRichText: true), findsNothing);
      expect(find.textContaining('19,90', findRichText: true), findsNothing);
      expect(find.text('Assinar Plus'), findsOneWidget);
      expect(find.text('Assinar Pro'), findsOneWidget);
      expectNoSteering(tester);
    });

    testWidgets('texto de renovação e links à vista, mesmo em tela pequena', (
      tester,
    ) async {
      phone(tester, width: 375, height: 667);
      register(TargetPlatform.iOS);

      await openPlans(tester);

      expectLegalFooterVisible(tester, height: 667);
      // O texto de renovação está na lista, junto dos botões de compra.
      await tester.scrollUntilVisible(
        find.textContaining('renovação automática'),
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text(appleRenewalText), findsOneWidget);
      expect(find.textContaining('24 horas'), findsOneWidget);
      expect(find.textContaining('Ajustes do iPhone'), findsWidgets);
    });

    testWidgets('carregando preços: esqueleto, sem preço e sem comprar', (
      tester,
    ) async {
      phone(tester);
      register(TargetPlatform.iOS);
      iap.queryGate = Completer<void>();

      await openPlans(tester, settle: false);

      expect(find.byType(AppleSkeletonBar), findsWidgets);
      expect(
        find.textContaining('R\$ 12,90', findRichText: true),
        findsNothing,
      );
      expect(find.text('Assinar Plus'), findsOneWidget);
      // Sem preço da loja não dá para comprar.
      expect(canPress(tester, 'Assinar Plus'), isFalse);
      expectLegalFooterVisible(tester);

      iap.queryGate!.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AppleSkeletonBar), findsNothing);
      expect(
        find.textContaining('R\$ 12,90', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('loja indisponível: aviso, "Tentar de novo" e volta', (
      tester,
    ) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      iap.available = false;

      await openPlans(tester);

      expect(
        find.textContaining('A App Store não está disponível'),
        findsOneWidget,
      );
      expect(find.text('Indisponível no momento'), findsWidgets);
      expect(find.text('Assinar Plus'), findsNothing);
      expectLegalFooterVisible(tester, height: 1600);

      iap.available = true;
      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsNothing);
      expect(
        find.textContaining('R\$ 12,90', findRichText: true),
        findsOneWidget,
      );
      expect(iap.queryCalls, 1);
    });

    testWidgets('erro ao buscar preços: aviso e "Tentar de novo"', (
      tester,
    ) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      iap.queryError = Exception('storekit');

      await openPlans(tester);

      expect(
        find.textContaining('Não conseguimos carregar os preços'),
        findsOneWidget,
      );
      expect(find.text('Tentar de novo'), findsOneWidget);
      expectLegalFooterVisible(tester, height: 1600);

      iap.queryError = null;
      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Não conseguimos carregar os preços'),
        findsNothing,
      );
      expect(find.text('Assinar Plus'), findsOneWidget);
    });

    testWidgets('plano sem produto na loja fica indisponível', (tester) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      iap.products = [plusProduct]; // o Pro não existe na App Store

      await openPlans(tester);

      expect(find.text('Assinar Plus'), findsOneWidget);
      expect(find.text('Assinar Pro'), findsNothing);
      expect(find.text('Indisponível no momento'), findsOneWidget);
      expect(
        find.text('Este plano ainda não está disponível na App Store.'),
        findsOneWidget,
      );
    });
  });

  group('Planos no iPhone: compra', () {
    testWidgets('abrindo a compra: só o botão do plano gira, o resto trava', (
      tester,
    ) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      iap.onBuy = (_) => const []; // a folha da Apple fica aberta

      await openPlans(tester);
      await tester.tap(find.text('Assinar Plus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Abrindo a compra na Apple…'), findsOneWidget);
      expect(
        tester.widget<LemePrimaryButton>(primary('Assinar Plus')).loading,
        isTrue,
      );
      // O outro plano e o "Restaurar compras" ficam travados.
      expect(canPress(tester, 'Assinar Pro'), isFalse);
      expect(linkEnabled(tester, 'Restaurar compras'), isFalse);
      expect(iap.bought.single.productId, plusProductId);

      // Folha ainda aberta: encerra a compra para o vigia não deixar timer.
      apple.reset();
      await tester.pump();
    });

    testWidgets('confirmando com a Apple, depois sucesso', (tester) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      iap.onBuy = (product) => [purchased(product.id)];
      repository.appleGate = Completer<void>();
      repository.appleResult = Right(appleSub());

      await openPlans(tester);
      await tester.tap(find.text('Assinar Plus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Confirmando sua compra com a Apple…'), findsOneWidget);
      // Só agora o backend passa a ter a assinatura (depois da validação).
      repository.subscriptionResult = Right(appleSub());

      repository.appleGate!.complete();
      await tester.pumpAndSettle();

      expect(find.text('Assinatura ativada. Obrigado!'), findsOneWidget);
      expect(find.text('Confirmando sua compra com a Apple…'), findsNothing);
      expect(iap.completed, hasLength(1));
    });

    testWidgets('cancelada pelo usuário: sem erro e sem aviso', (tester) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      iap.onBuy = (product) => [
        IapPurchase(status: IapPurchaseStatus.canceled, productId: product.id),
      ];

      await openPlans(tester);
      await tester.tap(find.text('Assinar Plus'));
      await tester.pumpAndSettle();

      expect(find.text('Não foi possível concluir'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Abrindo a compra na Apple…'), findsNothing);
      // Dá para tentar de novo.
      expect(canPress(tester, 'Assinar Plus'), isTrue);
    });

    testWidgets('pendente (Pedir para Comprar): aviso e botão aguardando', (
      tester,
    ) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      iap.onBuy = (product) => [
        IapPurchase(status: IapPurchaseStatus.pending, productId: product.id),
      ];

      await openPlans(tester);
      await tester.tap(find.text('Assinar Plus'));
      await tester.pumpAndSettle();

      expect(
        find.text('Aguardando aprovação'),
        findsNWidgets(2),
      ); // aviso + botão
      expect(
        find.textContaining('Compra aguardando aprovação'),
        findsOneWidget,
      );
      expect(canPress(tester, 'Aguardando aprovação'), isFalse);

      // A aprovação chega depois e libera o plano.
      repository.appleResult = Right(appleSub());
      repository.subscriptionResult = Right(appleSub());
      iap.emit(purchased(plusProductId, transactionId: '3001'));
      await tester.pumpAndSettle();
      expect(find.text('Assinatura ativada. Obrigado!'), findsOneWidget);
      expect(find.text('Aguardando aprovação'), findsNothing);
    });

    testWidgets('erro mostra a mensagem do controlador até o usuário fechar', (
      tester,
    ) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      iap.onBuy = (product) => [purchased(product.id)];
      repository.appleResult = const Left(
        ApiFailure('fora do ar', code: 'APPLE_UNAVAILABLE', statusCode: 502),
      );

      await openPlans(tester);
      await tester.tap(find.text('Assinar Plus'));
      await tester.pumpAndSettle();

      expect(find.text('Não foi possível concluir'), findsOneWidget);
      expect(find.textContaining('guardada na Apple'), findsOneWidget);
      // Compra não entregue: aviso discreto depois de fechar o erro.
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      expect(find.text('Não foi possível concluir'), findsNothing);
      expect(
        find.textContaining('Estamos confirmando uma compra sua com a Apple'),
        findsOneWidget,
      );
      expectLegalFooterVisible(tester, height: 1600);
    });

    testWidgets('erro definitivo manda para o suporte, sem inventar contato', (
      tester,
    ) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      iap.onBuy = (product) => [purchased(product.id, transactionId: '5001')];
      repository.appleResult = const Left(
        ApiFailure(
          'Já existe assinatura',
          code: 'ALREADY_SUBSCRIBED_OTHER_SOURCE',
          statusCode: 409,
        ),
      );

      await openPlans(tester);
      await tester.tap(find.text('Assinar Plus'));
      await tester.pumpAndSettle();

      expect(find.text('Não foi possível concluir'), findsOneWidget);
      expect(find.textContaining('Fale com o suporte do Leme'), findsOneWidget);
      // O app não tem canal de suporte: nada de e-mail ou link inventado.
      for (final text in texts(tester)) {
        expect(text.contains('@'), isFalse, reason: text);
        expect(text.contains('http'), isFalse, reason: text);
      }

      // A compra segue travada: depois de fechar o erro, o aviso fixo continua.
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      expect(find.text('Uma compra sua precisa de ajuda'), findsOneWidget);
      expect(find.textContaining('Fale com o suporte do Leme'), findsOneWidget);
    });
  });

  group('Planos no iPhone: restaurar compras', () {
    testWidgets('restaurando: aviso e link travado, depois restaurado', (
      tester,
    ) async {
      phone(tester);
      register(TargetPlatform.iOS);
      iap.restorable = [purchased(plusProductId, transactionId: '1300')];
      iap.restoreGate = Completer<void>();
      repository.appleResult = Right(appleSub());
      repository.subscriptionResult = Right(appleSub());

      await openPlans(tester);
      await tester.tap(find.text('Restaurar compras'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Restaurando suas compras…'), findsOneWidget);
      expect(linkEnabled(tester, 'Restaurar compras'), isFalse);

      iap.restoreGate!.complete();
      await tester.pumpAndSettle();

      expect(find.text('Compras restauradas.'), findsOneWidget);
      expect(find.text('Restaurando suas compras…'), findsNothing);
    });

    testWidgets('nada para restaurar: aviso, sem erro', (tester) async {
      phone(tester);
      register(TargetPlatform.iOS);
      iap.restorable = [];

      await openPlans(tester);
      await tester.tap(find.text('Restaurar compras'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Não encontramos assinaturas para restaurar'),
        findsOneWidget,
      );
      expect(find.text('Não foi possível concluir'), findsNothing);
    });

    testWidgets('falha ao restaurar mostra o erro', (tester) async {
      phone(tester);
      register(TargetPlatform.iOS);
      iap.restoreError = const IapException('x');

      await openPlans(tester);
      await tester.tap(find.text('Restaurar compras'));
      await tester.pumpAndSettle();

      expect(find.text('Não foi possível concluir'), findsOneWidget);
      expect(
        find.textContaining('Não foi possível restaurar as compras'),
        findsOneWidget,
      );
    });
  });

  group('Planos no iPhone: links legais', () {
    testWidgets('Termos de Uso e Privacidade abrem as páginas do Leme', (
      tester,
    ) async {
      phone(tester);
      register(TargetPlatform.iOS);

      await openPlans(tester);
      await tester.tap(find.text('Termos de Uso'));
      await tester.pump();
      await tester.tap(find.text('Política de Privacidade'));
      await tester.pump();

      expect(opened, [
        Uri.parse('https://leme.uno/termos-de-uso'),
        Uri.parse('https://leme.uno/politica-de-privacidade'),
      ]);
    });

    testWidgets('se o link não abre, avisa em vez de falhar calado', (
      tester,
    ) async {
      phone(tester);
      register(TargetPlatform.iOS);
      openLinkResult = false;

      await openPlans(tester);
      await tester.tap(find.text('Termos de Uso'));
      await tester.pump();

      expect(find.text('Não foi possível abrir o link.'), findsOneWidget);
    });
  });

  group('Planos no iPhone: o que cada plano faz', () {
    testWidgets('assinante Apple: atual, Free gerencia, outro muda', (
      tester,
    ) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      planRepository.userPlan = plusPlanApple;
      repository.subscriptionResult = Right(appleSub());

      await openPlans(tester);

      expect(find.text('Seu plano atual'), findsOneWidget);
      expect(find.text('Mudar para Pro'), findsOneWidget);
      expect(find.text('Assinar Plus'), findsNothing);
      // Free: voltar ao gratuito é desligar a renovação na Apple.
      await tester.tap(find.text('Gerenciar assinatura'));
      await tester.pumpAndSettle();
      expect(launched, [
        Uri.parse('https://apps.apple.com/account/subscriptions'),
      ]);
      expectNoSteering(tester);
    });

    testWidgets('assinatura de outro meio: só estado, nada de comprar', (
      tester,
    ) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      planRepository.userPlan = plusPlanApple;
      repository.subscriptionResult = Right(
        buildSubscription(plan: plusPlanApple),
      );

      await openPlans(tester);

      expect(find.textContaining('Assinar'), findsNothing);
      expect(find.textContaining('Mudar para'), findsNothing);
      expect(find.text('Ver minha assinatura'), findsWidgets);
      expect(find.text('Restaurar compras'), findsOneWidget);
      expect(find.textContaining('9,90', findRichText: true), findsNothing);
      expectNoSteering(tester);
    });

    testWidgets('assinatura de outro meio com pendência: texto neutro', (
      tester,
    ) async {
      phone(tester, height: 1600);
      register(TargetPlatform.iOS);
      planRepository.userPlan = plusPlanApple;
      repository.subscriptionResult = Right(
        buildSubscription(
          plan: plusPlanApple,
          status: SubscriptionStatus.pastDue,
        ),
      );

      await openPlans(tester);

      expect(
        find.text(
          'Há uma pendência nesta assinatura. Veja os detalhes em Minha '
          'assinatura.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Assinar'), findsNothing);
      expectNoSteering(tester);
    });
  });

  group('Planos no iPhone: fonte grande e tela pequena', () {
    for (final scale in [1.0, 1.6, 2.4]) {
      testWidgets('sem estouro com fonte x$scale em 320x568', (tester) async {
        phone(tester, width: 320, height: 568);
        register(TargetPlatform.iOS);

        await openPlans(tester, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text('Restaurar compras'), findsOneWidget);

        // Compra em andamento também cabe.
        iap.onBuy = (_) => const [];
        await tester.scrollUntilVisible(
          find.text('Assinar Plus'),
          150,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(find.text('Assinar Plus'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('carregando também cabe com fonte grande', (tester) async {
      phone(tester, width: 320, height: 568);
      register(TargetPlatform.iOS);
      iap.queryGate = Completer<void>();

      await openPlans(tester, settle: false, textScale: 2.4);

      expect(tester.takeException(), isNull);
      expect(find.text('Restaurar compras'), findsOneWidget);
    });
  });

  group('Planos fora do iPhone', () {
    testWidgets(
      'Android segue com cartão: sem links, restaurar nem renovação',
      (tester) async {
        phone(tester, height: 1600);
        register(TargetPlatform.android);

        await tester.pumpWidget(_app(PlansPage(openLink: openLink)));
        await tester.pumpAndSettle();

        expect(find.text('Restaurar compras'), findsNothing);
        expect(find.text('Termos de Uso'), findsNothing);
        expect(find.text(appleRenewalText), findsNothing);
        expect(
          find.textContaining('R\$\u00A09,90', findRichText: true),
          findsWidgets,
        );
        expect(iap.queryCalls, 0);
      },
    );
  });

  group('Minha assinatura no iPhone', () {
    Future<void> openSubscription(
      WidgetTester tester, {
      bool settle = true,
    }) async {
      await tester.pumpWidget(_app(const MySubscriptionPage()));
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('Apple: plano, valor da App Store, renovação e gerenciar', (
      tester,
    ) async {
      phone(tester, height: 1200);
      register(TargetPlatform.iOS);
      repository.subscriptionResult = Right(appleSub());

      await openSubscription(tester);

      expect(find.text('Plano Plus'), findsOneWidget);
      expect(
        find.textContaining('R\$ 12,90', findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('9,90', findRichText: true), findsNothing);
      expect(find.text('Renova em'), findsOneWidget);
      expect(find.text('26/11/2026'), findsOneWidget);
      expect(find.text('Conta Apple'), findsOneWidget);
      expect(
        find.textContaining('Renovação automática todo mês'),
        findsOneWidget,
      );
      expect(find.textContaining('24 horas'), findsOneWidget);
      expect(find.text('Gerenciar assinatura'), findsOneWidget);
      expect(find.text('Cancelar assinatura'), findsNothing);
      expectNoSteering(tester);

      await tester.tap(find.text('Gerenciar assinatura'));
      await tester.pump();
      expect(launched, [
        Uri.parse('https://apps.apple.com/account/subscriptions'),
      ]);
    });

    testWidgets('Apple: o valor mostra esqueleto enquanto a loja responde', (
      tester,
    ) async {
      phone(tester, height: 1200);
      register(TargetPlatform.iOS);
      iap.queryGate = Completer<void>();
      repository.subscriptionResult = Right(appleSub());

      await openSubscription(tester, settle: false);

      expect(find.byType(AppleSkeletonBar), findsOneWidget);
      expect(
        find.textContaining('R\$ 12,90', findRichText: true),
        findsNothing,
      );
      expect(find.text('Gerenciar assinatura'), findsOneWidget);

      iap.queryGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppleSkeletonBar), findsNothing);
      expect(
        find.textContaining('R\$ 12,90', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('Apple cancelada: acesso até a data e como reativar', (
      tester,
    ) async {
      phone(tester, height: 1200);
      register(TargetPlatform.iOS);
      repository.subscriptionResult = Right(
        appleSub(status: SubscriptionStatus.canceled),
      );

      await openSubscription(tester);

      expect(find.text('Acesso até'), findsOneWidget);
      expect(
        find.textContaining('A renovação automática está desligada'),
        findsOneWidget,
      );
      expect(find.text('Gerenciar assinatura'), findsOneWidget);
      expect(find.text('Reativar assinatura'), findsNothing);
    });

    testWidgets('Apple que a Apple não conseguiu renovar: só gerenciar', (
      tester,
    ) async {
      phone(tester, height: 1200);
      register(TargetPlatform.iOS);
      repository.subscriptionResult = Right(
        buildSubscription(
          plan: plusPlanApple,
          status: SubscriptionStatus.pastDue,
          source: SubscriptionSource.apple,
          graceUntil: DateTime(2026, 11, 30),
          manageUrl: 'https://apps.apple.com/account/subscriptions',
        ),
      );

      await openSubscription(tester);

      expect(find.text('A Apple não conseguiu renovar'), findsOneWidget);
      expect(find.text('Gerenciar assinatura'), findsOneWidget);
      expect(find.text('Tentar cobrar de novo'), findsNothing);
      expect(find.text('Atualizar cartão'), findsNothing);
      expectNoSteering(tester);
    });

    testWidgets('outro meio: estado e cancelar, sem valor nem cartão', (
      tester,
    ) async {
      phone(tester, height: 1200);
      register(TargetPlatform.iOS);
      repository.subscriptionResult = Right(buildSubscription());

      await openSubscription(tester);

      expect(find.text('Plano Plus'), findsOneWidget);
      expect(find.text('Próxima renovação'), findsOneWidget);
      expect(find.textContaining('R\$', findRichText: true), findsNothing);
      expect(find.text('Cancelar assinatura'), findsOneWidget);
      for (final text in [
        'Gerenciar assinatura',
        'Mudar de plano',
        'Formas de pagamento',
        'Atualizar cartão',
        'Tentar cobrar de novo',
        'Reativar assinatura',
      ]) {
        expect(find.text(text), findsNothing, reason: text);
      }
      expectNoSteering(tester);
    });

    testWidgets('outro meio pendente: texto neutro, sem banco', (tester) async {
      phone(tester, height: 1200);
      register(TargetPlatform.iOS);
      repository.subscriptionResult = Right(
        buildSubscription(status: SubscriptionStatus.pending, hasAccess: false),
      );

      await openSubscription(tester);

      expect(find.text('Estamos confirmando sua assinatura.'), findsOneWidget);
      expect(find.textContaining('banco'), findsNothing);
      expect(find.text('Tentar cobrar de novo'), findsNothing);
      expectNoSteering(tester);
    });

    testWidgets('outro meio em atraso: só o estado, nada para pagar', (
      tester,
    ) async {
      phone(tester, height: 1200);
      register(TargetPlatform.iOS);
      repository.subscriptionResult = Right(
        buildSubscription(
          status: SubscriptionStatus.pastDue,
          graceUntil: DateTime(2026, 11, 30),
          openPayment: buildPayment(
            status: PaymentStatus.pending,
            invoiceUrl: 'https://example.com/fatura',
          ),
        ),
      );

      await openSubscription(tester);

      expect(find.text('Assinatura com pendência'), findsOneWidget);
      expect(
        find.textContaining('Seu acesso ao Plus continua até 30/11/2026'),
        findsOneWidget,
      );
      expect(find.text('Valor em aberto'), findsNothing);
      expect(find.text('Venceu em'), findsNothing);
      expect(find.text('Tentar cobrar de novo'), findsNothing);
      expect(find.text('Atualizar cartão'), findsNothing);
      expect(find.textContaining('R\$', findRichText: true), findsNothing);
      expectNoSteering(tester);
    });

    testWidgets('sem estouro com fonte grande em tela pequena', (tester) async {
      phone(tester, width: 320, height: 568);
      register(TargetPlatform.iOS);
      repository.subscriptionResult = Right(appleSub());

      await tester.pumpWidget(_app(const MySubscriptionPage(), textScale: 2.4));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Gerenciar assinatura'), findsOneWidget);
    });
  });

  group('Minha assinatura fora do iPhone', () {
    testWidgets('Android com cartão segue igual, sem preço da loja', (
      tester,
    ) async {
      phone(tester, height: 1200);
      register(TargetPlatform.android);
      repository.subscriptionResult = Right(buildSubscription());

      await tester.pumpWidget(_app(const MySubscriptionPage()));
      await tester.pumpAndSettle();

      expect(find.text('Visa •••• 4242'), findsOneWidget);
      expect(find.text('R\$ 9,90/mês'), findsOneWidget);
      expect(find.text('Próxima cobrança'), findsOneWidget);
      expect(find.text('Mudar de plano'), findsOneWidget);
      expect(find.text('Formas de pagamento'), findsOneWidget);
      expect(find.text('Gerenciar assinatura'), findsNothing);
      expect(find.byType(AppleSkeletonBar), findsNothing);
      expect(iap.queryCalls, 0);
    });
  });

  // ---------------------------------------------------------------------------
  // Prints das telas (só roda com IAP_PRINTS_DIR definido). Serve de prova
  // visual sem iPhone: o modo Apple vem do resolvedor falso do teste, nunca de
  // código do app. Usa a fonte do tema (Hanken Grotesk) carregada do projeto.
  // ---------------------------------------------------------------------------
  final printsDir = Platform.environment['IAP_PRINTS_DIR'];
  group(
    'Prints das telas',
    () {
      final boundary = GlobalKey();

      setUpAll(() async {
        final hanken = FontLoader('HankenGrotesk');
        for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
          hanken.addFont(
            File(
              'assets/fonts/HankenGrotesk-$weight.ttf',
            ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
          );
        }
        await hanken.load();
        final root = Platform.environment['FLUTTER_ROOT'];
        if (root != null) {
          final icons = File(
            '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          );
          if (icons.existsSync()) {
            final loader = FontLoader('MaterialIcons')
              ..addFont(
                icons.readAsBytes().then((b) => ByteData.sublistView(b)),
              );
            await loader.load();
          }
        }
        Directory(printsDir!).createSync(recursive: true);
      });

      Future<void> shoot(WidgetTester tester, String name) async {
        await tester.runAsync(() async {
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await render.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$printsDir/$name.png',
          ).writeAsBytes(data!.buffer.asUint8List());
        });
      }

      Future<void> show(
        WidgetTester tester,
        Widget page,
        String name, {
        bool settle = true,
        double height = 844,
        double textScale = 1,
      }) async {
        phone(tester, height: height);
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: _app(
              KeyedSubtree(key: UniqueKey(), child: page),
              textScale: textScale,
            ),
          ),
        );
        if (settle) {
          await tester.pumpAndSettle();
        } else {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
        }
        await shoot(tester, name);
      }

      Widget plans() => PlansPage(openLink: openLink);
      const sub = MySubscriptionPage();

      testWidgets('planos', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        await show(tester, plans(), 'iphone-planos-01-pronto');
        await show(
          tester,
          plans(),
          'iphone-planos-01b-pronto-completo',
          height: 1700,
        );
        await show(
          tester,
          plans(),
          'iphone-planos-01c-fonte-grande',
          textScale: 1.6,
        );
      });

      testWidgets('planos carregando preços', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        iap.queryGate = Completer<void>();
        await show(
          tester,
          plans(),
          'iphone-planos-02-carregando-precos',
          settle: false,
        );
      });

      testWidgets('planos loja indisponível', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        iap.available = false;
        await show(tester, plans(), 'iphone-planos-03-loja-indisponivel');
      });

      testWidgets('planos erro nos preços', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        iap.queryError = Exception('x');
        await show(tester, plans(), 'iphone-planos-04-erro-precos');
      });

      testWidgets('planos plano indisponível', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        iap.products = [plusProduct];
        await show(
          tester,
          plans(),
          'iphone-planos-05-plano-indisponivel',
          height: 1700,
        );
      });

      testWidgets('planos abrindo a compra', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        iap.onBuy = (_) => const [];
        await show(tester, plans(), 'iphone-planos-06-abrindo-compra');
        await tester.tap(find.text('Assinar Plus'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await shoot(tester, 'iphone-planos-06-abrindo-compra');
      });

      testWidgets('planos confirmando e sucesso', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        iap.onBuy = (p) => [purchased(p.id)];
        repository.appleGate = Completer<void>();
        repository.appleResult = Right(appleSub());
        await show(tester, plans(), 'iphone-planos-07-confirmando');
        await tester.tap(find.text('Assinar Plus'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await shoot(tester, 'iphone-planos-07-confirmando');
        repository.subscriptionResult = Right(appleSub());
        repository.appleGate!.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        await shoot(tester, 'iphone-planos-08-sucesso');
      });

      testWidgets('planos pendente', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        iap.onBuy = (p) => [
          IapPurchase(status: IapPurchaseStatus.pending, productId: p.id),
        ];
        await show(tester, plans(), 'iphone-planos-09-pendente');
        await tester.tap(find.text('Assinar Plus'));
        await tester.pumpAndSettle();
        await shoot(tester, 'iphone-planos-09-pendente');
      });

      testWidgets('planos erros', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        iap.onBuy = (p) => [purchased(p.id, transactionId: '5001')];
        repository.appleResult = const Left(
          ApiFailure(
            'x',
            code: 'ALREADY_SUBSCRIBED_OTHER_SOURCE',
            statusCode: 409,
          ),
        );
        await show(tester, plans(), 'iphone-planos-10-erro-suporte');
        await tester.tap(find.text('Assinar Plus'));
        await tester.pumpAndSettle();
        await shoot(tester, 'iphone-planos-10-erro-suporte');
        await tester.tap(find.text('Entendi'));
        await tester.pumpAndSettle();
        await shoot(tester, 'iphone-planos-11-compra-travada');
      });

      testWidgets('planos compra não confirmada', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        iap.onBuy = (p) => [purchased(p.id)];
        repository.appleResult = const Left(
          ApiFailure('x', code: 'APPLE_UNAVAILABLE', statusCode: 502),
        );
        await show(tester, plans(), 'iphone-planos-12-nao-confirmada');
        await tester.tap(find.text('Assinar Plus'));
        await tester.pumpAndSettle();
        await shoot(tester, 'iphone-planos-12-erro-guardado');
        await tester.tap(find.text('Entendi'));
        await tester.pumpAndSettle();
        await shoot(tester, 'iphone-planos-12-nao-confirmada');
      });

      testWidgets('planos restaurando', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        iap.restoreGate = Completer<void>();
        await show(tester, plans(), 'iphone-planos-13-restaurando');
        await tester.tap(find.text('Restaurar compras'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await shoot(tester, 'iphone-planos-13-restaurando');
        iap.restoreGate!.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        await shoot(tester, 'iphone-planos-14-nada-para-restaurar');
      });

      testWidgets('planos assinante da Apple', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        planRepository.userPlan = plusPlanApple;
        repository.subscriptionResult = Right(appleSub());
        await show(
          tester,
          plans(),
          'iphone-planos-15-assinante-apple',
          height: 1700,
        );
      });

      testWidgets('planos assinatura de outro meio', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        planRepository.userPlan = plusPlanApple;
        repository.subscriptionResult = Right(
          buildSubscription(plan: plusPlanApple),
        );
        await show(
          tester,
          plans(),
          'iphone-planos-16-outro-meio-ativa',
          height: 1700,
        );
      });

      testWidgets('planos outro meio com pendência', (tester) async {
        register(TargetPlatform.iOS);
        await apple.start();
        planRepository.userPlan = plusPlanApple;
        repository.subscriptionResult = Right(
          buildSubscription(
            plan: plusPlanApple,
            status: SubscriptionStatus.pastDue,
          ),
        );
        await show(
          tester,
          plans(),
          'iphone-planos-17-outro-meio-pendencia',
          height: 1700,
        );
      });

      testWidgets('planos Android (sem mudança)', (tester) async {
        register(TargetPlatform.android);
        await show(tester, plans(), 'android-planos-sem-mudanca', height: 1700);
      });

      testWidgets('minha assinatura', (tester) async {
        register(TargetPlatform.iOS);
        repository.subscriptionResult = Right(appleSub());
        await show(tester, sub, 'iphone-assinatura-01-apple-ativa');
        repository.subscriptionResult = Right(
          appleSub(status: SubscriptionStatus.canceled),
        );
        await show(tester, sub, 'iphone-assinatura-02-apple-cancelada');
        repository.subscriptionResult = Right(
          buildSubscription(
            plan: plusPlanApple,
            status: SubscriptionStatus.pastDue,
            source: SubscriptionSource.apple,
            graceUntil: DateTime(2026, 11, 30),
            manageUrl: 'https://apps.apple.com/account/subscriptions',
          ),
        );
        await show(tester, sub, 'iphone-assinatura-03-apple-sem-renovar');
        repository.subscriptionResult = Right(buildSubscription());
        await show(tester, sub, 'iphone-assinatura-04-outro-meio-ativa');
        repository.subscriptionResult = Right(
          buildSubscription(
            status: SubscriptionStatus.pending,
            hasAccess: false,
          ),
        );
        await show(tester, sub, 'iphone-assinatura-05-outro-meio-pendente');
        repository.subscriptionResult = Right(
          buildSubscription(
            status: SubscriptionStatus.pastDue,
            graceUntil: DateTime(2026, 11, 30),
            openPayment: buildPayment(status: PaymentStatus.pending),
          ),
        );
        await show(tester, sub, 'iphone-assinatura-06-outro-meio-pendencia');
      });

      testWidgets('minha assinatura carregando valor', (tester) async {
        register(TargetPlatform.iOS);
        iap.queryGate = Completer<void>();
        repository.subscriptionResult = Right(appleSub());
        await show(
          tester,
          sub,
          'iphone-assinatura-07-carregando-valor',
          settle: false,
        );
      });

      testWidgets('minha assinatura Android (sem mudança)', (tester) async {
        register(TargetPlatform.android);
        repository.subscriptionResult = Right(buildSubscription());
        await show(tester, sub, 'android-assinatura-sem-mudanca');
      });
    },
    skip: printsDir == null
        ? 'defina IAP_PRINTS_DIR para gerar os prints'
        : false,
  );
}
