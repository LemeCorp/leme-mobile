import 'package:flutter/foundation.dart';

import '../entities/payment_provider.dart';

/// ÚNICO ponto que decide quem cobra a assinatura no aparelho.
///
/// Nenhuma tela ou controller deve olhar `Platform.isIOS` ou
/// `defaultTargetPlatform` para isso: pergunte aqui. A plataforma é lida a
/// cada chamada (e pode ser trocada nos testes via [platform]).
class PaymentProviderResolver {
  final TargetPlatform Function() _platform;
  final bool Function() _isWeb;

  PaymentProviderResolver({
    TargetPlatform Function()? platform,
    bool Function()? isWeb,
  }) : _platform = platform ?? (() => defaultTargetPlatform),
       _isWeb = isWeb ?? (() => kIsWeb);

  PaymentProvider get provider =>
      !_isWeb() && _platform() == TargetPlatform.iOS
      ? PaymentProvider.apple
      : PaymentProvider.asaas;

  /// iOS: compra, preço e gestão passam pela Apple.
  bool get usesApple => provider == PaymentProvider.apple;

  /// Android e web: checkout com cartão (titular, cartão, revisão, cobrança).
  bool get usesCardCheckout => provider == PaymentProvider.asaas;
}
