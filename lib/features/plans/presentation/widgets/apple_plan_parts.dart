// O aviso de `material.dart` obsoleto vale para o app inteiro (ainda não há
// `material_ui` no projeto); aqui ele só repetiria o ruído do analyze.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/constants/legal_links.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';
import '../../domain/entities/plan.dart';
import '../controllers/apple_purchase_controller.dart';
import 'subscription_layout.dart';

/// Texto de renovação que a Apple exige perto do botão de compra de uma
/// assinatura com renovação automática. Vale só no iPhone.
const appleRenewalText =
    'Assinatura mensal com renovação automática. O valor é cobrado na sua '
    'conta Apple (Apple ID) quando você confirma a compra. A assinatura '
    'renova todo mês, a menos que seja cancelada pelo menos 24 horas antes '
    'do fim do período. Você gerencia ou cancela em Ajustes do iPhone > seu '
    'nome > Assinaturas.';

/// Aviso do iPhone: card com ícone, texto e, se houver, uma ação.
///
/// Sem [tone] é um aviso neutro (informação). Com [tone] ganha a cor do
/// estado (erro, atenção). [loading] troca o ícone pelo timão girando.
class AppleNotice extends StatelessWidget {
  final String message;
  final String? title;
  final IconData icon;
  final LemeTone? tone;
  final bool loading;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppleNotice({
    super.key,
    required this.message,
    this.title,
    this.icon = Icons.info_outline_rounded,
    this.tone,
    this.loading = false,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final color = tone?.color ?? AppColors.lataoClaro;
    final lead = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: LemeLoader(size: 22, color: color),
          )
        : Icon(icon, size: 22, color: color);

    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        lead,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) ...[
                Text(title!, style: AppTextStyles.cardTitle),
                const SizedBox(height: 4),
              ],
              Text(
                message,
                style: const TextStyle(
                  color: AppColors.textoSuave,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Quem usa leitor de tela ouve o aviso assim que ele aparece.
        Semantics(liveRegion: true, container: true, child: body),
        if (actionLabel != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 30),
              child: SubscriptionLink(label: actionLabel!, onPressed: onAction),
            ),
          ),
      ],
    );

    if (tone == null) {
      return LemeCard(padding: const EdgeInsets.all(16), child: content);
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: content,
    );
  }
}

/// Preço do plano na App Store em destaque. O texto vem pronto da Apple.
class _PriceBlock extends StatelessWidget {
  final String? price;
  final bool loading;

  const _PriceBlock({required this.price, required this.loading});

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (price != null) {
      child = Semantics(
        label: 'Preço: $price por mês',
        excludeSemantics: true,
        // O número grande não cresce sem limite com a fonte do sistema.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Text.rich(
            TextSpan(
              text: price,
              children: const [
                TextSpan(
                  text: ' /mês',
                  style: TextStyle(
                    color: AppColors.cinza,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
            style: const TextStyle(
              color: AppColors.marfim,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
            ),
          ),
        ),
      );
    } else if (loading) {
      child = Semantics(
        label: 'Carregando preço',
        excludeSemantics: true,
        child: const AppleSkeletonBar(width: 132, height: 30),
      );
    } else {
      child = const Text(
        'Preço indisponível',
        style: TextStyle(color: AppColors.cinza, fontSize: 16),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.lataoClaro.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lataoClaro.withValues(alpha: 0.25)),
      ),
      // Wrap, não Row: com fonte grande a etiqueta desce em vez de estourar.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          child,
          const FittedBox(
            fit: BoxFit.scaleDown,
            child: LemePill(label: 'Mensal', tone: LemeTone.brand),
          ),
        ],
      ),
    );
  }
}

/// Card de um plano na tela de planos do iPhone.
///
/// O que o botão faz vem de `ApplePurchaseController.actionFor` (decidido
/// pela tela). Aqui só se desenha.
class ApplePlanCard extends StatelessWidget {
  final Plan plan;
  final bool isCurrent;

  /// Preço pronto da App Store (nulo = ainda carregando ou sem produto).
  final String? price;
  final bool priceLoading;
  final ApplePlanAction action;

  /// O catálogo da App Store não respondeu (indisponível ou erro).
  final bool catalogDown;

  /// Texto do botão de compra ("Assinar Plus" ou "Mudar para Plus").
  final String buyLabel;
  final bool canBuy;

  /// Esta compra está rodando agora (botão com o timão girando).
  final bool buying;

  /// Esta compra espera a aprovação da Apple (Pedir para Comprar).
  final bool awaitingApproval;
  final bool locked;
  final VoidCallback onBuy;
  final VoidCallback onManage;
  final VoidCallback onOpenSubscription;

  const ApplePlanCard({
    super.key,
    required this.plan,
    required this.isCurrent,
    required this.price,
    required this.priceLoading,
    required this.action,
    required this.catalogDown,
    required this.buyLabel,
    required this.canBuy,
    required this.buying,
    required this.awaitingApproval,
    required this.locked,
    required this.onBuy,
    required this.onManage,
    required this.onOpenSubscription,
  });

  @override
  Widget build(BuildContext context) {
    final features = plan.features.where((f) => f.included).toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return Semantics(
      container: true,
      label: 'Plano ${plan.name}',
      child: LemeCard(
        border: isCurrent
            ? const BorderSide(color: AppColors.lataoClaro, width: 1.5)
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wrap, não Row: com fonte grande a etiqueta desce para a linha de
            // baixo em vez de estourar o cartão.
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                Text(
                  plan.name,
                  style: const TextStyle(
                    color: AppColors.marfim,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (isCurrent)
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: LemePill(
                      label: 'Plano atual',
                      tone: LemeTone.neutral,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (plan.isFree)
              const Text(
                'R\$\u00A00,00',
                style: TextStyle(
                  color: AppColors.marfim,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              )
            else
              _PriceBlock(price: price, loading: priceLoading),
            if (features.isNotEmpty) const SizedBox(height: 14),
            for (final feature in features)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: plan.isFree
                    ? Text(
                        feature.name,
                        style: const TextStyle(
                          color: AppColors.cinza,
                          fontSize: 14,
                        ),
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: AppColors.lataoClaro,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              feature.name,
                              style: const TextStyle(
                                color: AppColors.marfim,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            const SizedBox(height: 16),
            _action(),
          ],
        ),
      ),
    );
  }

  Widget _caption(String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: AppTextStyles.caption,
    ),
  );

  Widget _action() {
    switch (action) {
      case ApplePlanAction.current:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _CurrentPlanRow(),
            if (!plan.isFree)
              Align(
                alignment: Alignment.centerLeft,
                child: SubscriptionLink(
                  label: 'Ver minha assinatura',
                  onPressed: onOpenSubscription,
                ),
              ),
          ],
        );
      case ApplePlanAction.manage:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LemeSecondaryButton(
              label: 'Gerenciar assinatura',
              onPressed: locked ? null : onManage,
            ),
            _caption(
              'Para voltar ao plano Free, desligue a renovação nas '
              'assinaturas da Apple.',
            ),
          ],
        );
      case ApplePlanAction.unavailable:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LemePrimaryButton(
              label: 'Indisponível no momento',
              onPressed: null,
            ),
            _caption('Este plano ainda não está disponível na App Store.'),
          ],
        );
      case ApplePlanAction.blocked:
        return LemeSecondaryButton(
          label: 'Ver minha assinatura',
          onPressed: onOpenSubscription,
        );
      case ApplePlanAction.buy:
        final down = catalogDown && price == null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LemePrimaryButton(
              label: awaitingApproval
                  ? 'Aguardando aprovação'
                  : down
                  ? 'Indisponível no momento'
                  : buyLabel,
              loading: buying,
              onPressed: canBuy && !awaitingApproval && !locked ? onBuy : null,
            ),
            if (!down && !awaitingApproval)
              _caption('Renova todo mês até você cancelar.'),
          ],
        );
    }
  }
}

class _CurrentPlanRow extends StatelessWidget {
  const _CurrentPlanRow();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Este é o seu plano atual',
      excludeSemantics: true,
      child: const Row(
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 20,
            color: AppColors.success,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Seu plano atual',
              style: TextStyle(
                color: AppColors.marfim,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra cinza que pulsa enquanto o preço ou o plano carrega.
class AppleSkeletonBar extends StatefulWidget {
  final double width;
  final double height;

  const AppleSkeletonBar({
    super.key,
    required this.width,
    required this.height,
  });

  @override
  State<AppleSkeletonBar> createState() => _AppleSkeletonBarState();
}

class _AppleSkeletonBarState extends State<AppleSkeletonBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Com "reduzir movimento" ligado a barra fica parada.
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 0.9).animate(_pulse),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: AppColors.linha,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

/// Plano "em branco" mostrado enquanto os planos e os preços carregam.
class ApplePlanSkeleton extends StatelessWidget {
  const ApplePlanSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carregando planos',
      excludeSemantics: true,
      child: const LemeCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppleSkeletonBar(width: 110, height: 20),
            SizedBox(height: 14),
            AppleSkeletonBar(width: double.infinity, height: 58),
            SizedBox(height: 16),
            AppleSkeletonBar(width: 220, height: 14),
            SizedBox(height: 10),
            AppleSkeletonBar(width: 180, height: 14),
            SizedBox(height: 18),
            AppleSkeletonBar(width: double.infinity, height: 52),
          ],
        ),
      ),
    );
  }
}

/// Texto de renovação automática. Fica logo abaixo dos cartões de plano, perto
/// dos botões de compra, em qualquer estado da tela.
class AppleRenewalText extends StatelessWidget {
  const AppleRenewalText({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        appleRenewalText,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.cinza, fontSize: 12, height: 1.5),
      ),
    );
  }
}

/// Rodapé fixo da tela de planos do iPhone: links dos Termos e da Privacidade
/// e "Restaurar compras". Não rola com a lista, então está sempre à vista,
/// inclusive durante o carregamento e nos erros.
class AppleLegalFooter extends StatelessWidget {
  final bool restoreEnabled;
  final VoidCallback onRestore;
  final ValueChanged<Uri> onOpenLink;

  const AppleLegalFooter({
    super.key,
    required this.restoreEnabled,
    required this.onRestore,
    required this.onOpenLink,
  });

  @override
  Widget build(BuildContext context) {
    // Com fonte muito grande o rodapé rola dentro de um teto, em vez de comer
    // a lista de planos.
    final maxHeight = MediaQuery.sizeOf(context).height * 0.3;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Divider(height: 1, color: AppColors.linha),
              const SizedBox(height: 4),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                children: [
                  SubscriptionLink(
                    label: 'Termos de Uso',
                    fontSize: 13,
                    onPressed: () => onOpenLink(termsOfUseUrl),
                  ),
                  SubscriptionLink(
                    label: 'Política de Privacidade',
                    fontSize: 13,
                    onPressed: () => onOpenLink(privacyPolicyUrl),
                  ),
                ],
              ),
              Center(
                child: SubscriptionLink(
                  label: 'Restaurar compras',
                  onPressed: restoreEnabled ? onRestore : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
