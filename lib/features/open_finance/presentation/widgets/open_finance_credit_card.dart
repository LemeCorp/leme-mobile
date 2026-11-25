import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../plans/presentation/widgets/card_widgets.dart';
import '../../domain/entities/open_finance_account.dart';
import '../../domain/entities/open_finance_bank.dart';
import 'open_finance_style.dart';

/// O cartão de crédito desenhado na cor do banco: nível, chip, final do
/// número, titular e bandeira.
class OpenFinanceCreditCard extends StatelessWidget {
  final OpenFinanceBank bank;
  final OpenFinanceAccount account;

  const OpenFinanceCreditCard({
    super.key,
    required this.bank,
    required this.account,
  });

  @override
  Widget build(BuildContext context) {
    final accent = bank.accent;
    final credit = account.creditData;
    final brand = credit?.brand;
    final brandName = brand == null ? null : cardBrandName(brand);
    final level = credit?.level?.trim() ?? '';
    final owner = account.owner?.trim() ?? '';
    final faded = AppColors.marfim.withValues(alpha: 0.72);

    return Semantics(
      container: true,
      label:
          'Cartão ${brandName ?? ''} ${bank.name}, final ${account.lastDigits}',
      child: ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: 1.586,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(accent, AppColors.background, 0.3)!,
                  Color.lerp(accent, AppColors.background, 0.82)!,
                ],
              ),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.22),
                  blurRadius: 32,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Stack(
              children: [
                _Orb(right: -50, top: -70, size: 220, alpha: 0.07),
                _Orb(left: -60, bottom: -110, size: 260, alpha: 0.05),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              bank.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.cardTitle,
                            ),
                          ),
                          if (level.isNotEmpty)
                            Text(
                              level.toUpperCase(),
                              style: TextStyle(
                                color: faded,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.6,
                              ),
                            ),
                        ],
                      ),
                      Row(
                        children: [
                          const _Chip(),
                          const SizedBox(width: 12),
                          Icon(
                            Icons.contactless_outlined,
                            size: 24,
                            color: faded,
                          ),
                        ],
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '••••  ••••  ••••  ${account.lastDigits.isEmpty ? '••••' : account.lastDigits}',
                          style: const TextStyle(
                            color: AppColors.marfim,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              owner.isEmpty
                                  ? account.title
                                  : owner.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: faded,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          if (brandName != null)
                            Text(
                              brandName,
                              style: const TextStyle(
                                color: AppColors.marfim,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 32,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.lataoClaro, AppColors.latao],
        ),
      ),
      child: CustomPaint(painter: _ChipLinesPainter()),
    );
  }
}

/// Os contatos do chip: duas linhas e um contorno central.
class _ChipLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.background.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final third = size.height / 3;
    canvas
      ..drawLine(Offset(0, third), Offset(size.width, third), paint)
      ..drawLine(Offset(0, third * 2), Offset(size.width, third * 2), paint)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: size.center(Offset.zero),
            width: size.width * 0.34,
            height: size.height * 0.5,
          ),
          const Radius.circular(3),
        ),
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Orb extends StatelessWidget {
  final double? left;
  final double? top;
  final double? right;
  final double? bottom;
  final double size;
  final double alpha;

  const _Orb({
    this.left,
    this.top,
    this.right,
    this.bottom,
    required this.size,
    required this.alpha,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.marfim.withValues(alpha: alpha),
        ),
      ),
    );
  }
}
