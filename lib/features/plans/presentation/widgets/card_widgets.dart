import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/payment_method.dart';

/// Nome da bandeira para texto corrido ("Visa", "Mastercard").
String cardBrandName(String brand) => switch (brand.toUpperCase()) {
  'VISA' => 'Visa',
  'MASTERCARD' => 'Mastercard',
  'ELO' => 'Elo',
  'AMEX' => 'Amex',
  'HIPERCARD' => 'Hipercard',
  'DINERS' => 'Diners',
  'DISCOVER' => 'Discover',
  'JCB' => 'JCB',
  '' || 'UNKNOWN' => 'Cartão',
  final other => '${other[0]}${other.substring(1).toLowerCase()}',
};

/// "Visa •••• 4242".
String cardLabel(PaymentMethod method) =>
    '${cardBrandName(method.brand)} ${method.maskedNumber}';

String _brandShort(String brand) => switch (brand.toUpperCase()) {
  'MASTERCARD' => 'MC',
  'HIPERCARD' => 'HIPER',
  '' || 'UNKNOWN' => '••',
  final other => other.length > 5 ? other.substring(0, 5) : other,
};

/// Bandeira pelos primeiros dígitos, só para a prévia do cartão.
String detectCardBrand(String digits) {
  if (RegExp(
    r'^(4011|4312|4389|4514|4576|5041|5066|5067|509|6277|6362|6363|650|6516|6550)',
  ).hasMatch(digits)) {
    return 'ELO';
  }
  if (RegExp(r'^(606282|3841)').hasMatch(digits)) return 'HIPERCARD';
  if (digits.startsWith('4')) return 'VISA';
  if (RegExp(r'^(5[1-5]|2[2-7])').hasMatch(digits)) return 'MASTERCARD';
  if (RegExp(r'^3[47]').hasMatch(digits)) return 'AMEX';
  return '';
}

/// Selo 44×30 com a bandeira (VISA, MC…).
class CardBrandBadge extends StatelessWidget {
  final String brand;
  final bool muted;

  const CardBrandBadge({super.key, required this.brand, this.muted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 30,
      decoration: BoxDecoration(
        color: LiquidGlass.adapt(AppColors.elevado),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: LiquidGlass.adapt(AppColors.linha)),
      ),
      alignment: Alignment.center,
      child: Text(
        _brandShort(brand),
        style: TextStyle(
          color: muted ? AppColors.cinza : AppColors.marfim,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Bandeira + "•••• 4242" + validade, usado nas listas de cartões.
class PaymentMethodSummary extends StatelessWidget {
  final PaymentMethod method;

  const PaymentMethodSummary({super.key, required this.method});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CardBrandBadge(brand: method.brand, muted: method.expired),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                method.maskedNumber,
                semanticsLabel:
                    '${cardBrandName(method.brand)} final ${method.last4}',
                style: AppTextStyles.rowTitle.copyWith(
                  color: method.expired
                      ? AppColors.textoSuave
                      : AppColors.marfim,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                method.expired
                    ? 'Vencido em ${method.expiry}'
                    : 'Validade ${method.expiry}',
                style: AppTextStyles.caption.copyWith(
                  color: method.expired ? AppColors.error : AppColors.cinza,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Prévia do cartão sendo digitado (tela 04).
class CardPreview extends StatelessWidget {
  final String digits;
  final String holderName;
  final String expiry;

  const CardPreview({
    super.key,
    required this.digits,
    required this.holderName,
    required this.expiry,
  });

  String get _number {
    final padded = digits.padRight(16, '•');
    final groups = <String>[];
    for (var i = 0; i < padded.length; i += 4) {
      final end = i + 4 > padded.length ? padded.length : i + 4;
      groups.add(padded.substring(i, end));
    }
    return groups.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final brand = detectCardBrand(digits);
    return ExcludeSemantics(
      child: Container(
        height: 168,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: LiquidGlass.adapt(AppColors.elevado),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LiquidGlass.adapt(AppColors.linha)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 40,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.latao,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                Text(
                  brand.isEmpty ? 'BANDEIRA' : brand,
                  style: const TextStyle(
                    color: AppColors.cinza,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
            FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                _number,
                style: const TextStyle(
                  color: AppColors.marfim,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2.4,
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    holderName.isEmpty
                        ? 'NOME IMPRESSO'
                        : holderName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
                ),
                Text(
                  expiry.isEmpty ? 'MM/AA' : expiry,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
