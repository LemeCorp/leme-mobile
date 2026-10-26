import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme/leme.dart';

/// Botão de voltar 44×44 com contorno, como nas telas de assinatura.
class SubscriptionBackButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const SubscriptionBackButton({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return LemeOutlineIconButton(
      icon: Icons.chevron_left_rounded,
      tooltip: 'Voltar',
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}

/// Voltar + título alinhado à esquerda (telas 09 a 15).
class SubscriptionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;

  const SubscriptionHeader({super.key, required this.title, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SubscriptionBackButton(onPressed: onBack),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: AppTextStyles.sheetTitle),
          ),
        ),
      ],
    );
  }
}

/// Voltar, "Passo N de 3" e a barra de progresso das etapas (telas 03 a 05).
class CheckoutStepHeader extends StatelessWidget {
  final int step;
  final int total;

  const CheckoutStepHeader({super.key, required this.step, this.total = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SubscriptionBackButton(),
            const Spacer(),
            Text('Passo $step de $total', style: AppTextStyles.label),
          ],
        ),
        const SizedBox(height: 18),
        Semantics(
          label: 'Passo $step de $total',
          excludeSemantics: true,
          child: Row(
            children: [
              for (var i = 1; i <= total; i++) ...[
                if (i > 1) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= step ? AppColors.lataoClaro : AppColors.linha,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Título 24/600 das etapas da contratação, com descrição opcional.
class CheckoutStepTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const CheckoutStepTitle({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.marfim,
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(subtitle!, style: AppTextStyles.body.copyWith(fontSize: 14)),
        ],
      ],
    );
  }
}

/// Estrutura das telas do fluxo: cabeçalho, conteúdo rolável e rodapé fixo.
class SubscriptionScaffold extends StatelessWidget {
  final Widget header;
  final List<Widget> children;
  final Widget? footer;
  final double gap;
  final bool canPop;

  const SubscriptionScaffold({
    super.key,
    required this.header,
    required this.children,
    this.footer,
    this.gap = 20,
    this.canPop = true,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: canPop,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    SizedBox(height: gap),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 16),
                        children: [
                          for (var i = 0; i < children.length; i++) ...[
                            if (i > 0) SizedBox(height: gap),
                            children[i],
                          ],
                        ],
                      ),
                    ),
                    ?footer,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Linha "rótulo ........ valor" dos resumos de cobrança.
class SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const SummaryRow({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.cinza, fontSize: 15),
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: AppTextStyles.rowValue),
        ],
      ),
    );
  }
}

/// Card com um rótulo pequeno no topo ("Como fica a cobrança").
class SummaryCard extends StatelessWidget {
  final String? label;
  final List<Widget> rows;
  final String? note;

  const SummaryCard({super.key, this.label, required this.rows, this.note});

  @override
  Widget build(BuildContext context) {
    return LemeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label != null) ...[
            Text(label!, style: AppTextStyles.label),
            const SizedBox(height: 12),
          ],
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            rows[i],
          ],
          if (note != null) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.linha),
            const SizedBox(height: 12),
            Text(
              note!,
              style: const TextStyle(
                color: AppColors.cinza,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Aviso em vermelho com ação ("Não conseguimos cobrar seu cartão").
class SubscriptionAlert extends StatelessWidget {
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SubscriptionAlert({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 22,
                  color: AppColors.error,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTextStyles.cardTitle),
                      const SizedBox(height: 4),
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
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lista em destaque dourado ("Você vai perder", "No Free").
class HighlightList extends StatelessWidget {
  final String title;
  final List<String> items;

  const HighlightList({super.key, required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        color: AppColors.lataoClaro.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lataoClaro.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.lataoClaro,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final item in items) ...[
            const SizedBox(height: 8),
            Text(
              item,
              style: const TextStyle(color: AppColors.marfim, fontSize: 14),
            ),
          ],
        ],
      ),
    );
  }
}

/// Ícone em círculo das telas de resultado (sucesso e recusa).
class ResultBadge extends StatelessWidget {
  final IconData icon;
  final Color color;

  const ResultBadge({super.key, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 40, color: color),
    );
  }
}

/// Link em latão (Trocar, Alterar, Ver comprovante).
class SubscriptionLink extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final double fontSize;

  const SubscriptionLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.lataoClaro,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        textStyle: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Text(label),
    );
  }
}

/// Botão com contorno vermelho ("Confirmar cancelamento").
class DestructiveOutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  const DestructiveOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: BorderSide(color: AppColors.error.withValues(alpha: 0.45)),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.error,
                ),
              )
            : Text(label),
      ),
    );
  }
}
