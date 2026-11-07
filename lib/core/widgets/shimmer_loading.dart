import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Aplica o brilho de carregamento sobre os blocos de [child].
class ShimmerLoading extends StatefulWidget {
  final Widget child;

  const ShimmerLoading({super.key, required this.child});

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carregando',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _animation,
          builder: (_, child) => ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) {
              final w = bounds.width;
              final dx = _animation.value * w;
              final s0 = ((dx - 120) / w).clamp(0.0, 1.0);
              final s1 = (dx / w).clamp(0.0, 1.0);
              final s2 = ((dx + 120) / w).clamp(0.0, 1.0);
              return LinearGradient(
                colors: [
                  LiquidGlass.adapt(AppColors.superficie),
                  LiquidGlass.adapt(AppColors.elevado),
                  LiquidGlass.adapt(AppColors.superficie),
                ],
                stops: [s0, s1, s2],
              ).createShader(bounds);
            },
            child: child!,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Bloco do esqueleto. A cor é só a máscara do brilho.
class SkeletonBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const SkeletonBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.marfim,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Esqueleto de uma linha de lista (ícone, título, valor).
class SkeletonListRow extends StatelessWidget {
  const SkeletonListRow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          SkeletonBox(width: 40, height: 40, borderRadius: 12),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 120, height: 13),
                SizedBox(height: 8),
                SkeletonBox(width: 80, height: 10),
              ],
            ),
          ),
          SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SkeletonBox(width: 70, height: 13),
              SizedBox(height: 8),
              SkeletonBox(width: 36, height: 10),
            ],
          ),
        ],
      ),
    );
  }
}

/// Esqueleto da tela inicial: card principal + lista de gastos.
class SkeletonScreen extends StatelessWidget {
  const SkeletonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: double.infinity, height: 268, borderRadius: 24),
          SizedBox(height: 24),
          SkeletonBox(width: 130, height: 17),
          SizedBox(height: 6),
          SkeletonListRow(),
          SkeletonListRow(),
          SkeletonListRow(),
          SkeletonListRow(),
        ],
      ),
    );
  }
}

/// Esqueleto genérico: um card de resumo e uma lista de cards.
class SkeletonCardList extends StatelessWidget {
  final double headerHeight;
  final double itemHeight;
  final int count;

  const SkeletonCardList({
    super.key,
    this.headerHeight = 140,
    this.itemHeight = 120,
    this.count = 3,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        children: [
          if (headerHeight > 0) ...[
            SkeletonBox(width: double.infinity, height: headerHeight, borderRadius: 24),
            const SizedBox(height: 20),
          ],
          for (var i = 0; i < count; i++) ...[
            SkeletonBox(width: double.infinity, height: itemHeight, borderRadius: 20),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
