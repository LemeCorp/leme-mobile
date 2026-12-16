import '../entities/payment_provider.dart';
import '../entities/subscription.dart';

/// Link de gestão de assinaturas da Apple, usado quando o backend não manda
/// `manageUrl`.
const appleManageSubscriptionsUrl = 'https://apps.apple.com/account/subscriptions';

/// O que a assinatura permite fazer, cruzando QUEM cobra ([Subscription.source])
/// com ONDE o app roda ([PaymentProvider]). Telas só perguntam aqui.
///
/// | assinatura | aparelho | resultado                                         |
/// |------------|----------|---------------------------------------------------|
/// | Asaas      | Android  | tudo como sempre (cartão, trocar, reativar...)    |
/// | Asaas      | iOS      | só estado e cancelar; nada de pagar/trocar cartão |
/// | Apple      | qualquer | sem cancelar/reativar/cartão; "Gerenciar" na Apple|
class SubscriptionCapabilities {
  final Subscription? subscription;
  final PaymentProvider provider;

  const SubscriptionCapabilities(this.subscription, this.provider);

  bool get _isApple => subscription?.isApple ?? false;
  bool get _cardsAllowed =>
      provider == PaymentProvider.asaas && !_isApple;

  /// Assinatura cobrada pela Apple: gestão fora do app.
  bool get isAppleManaged => _isApple;

  /// Botão "Gerenciar assinatura" (abre [manageUrl]).
  bool get canManageOnApple => _isApple;

  String get manageUrl {
    final url = subscription?.manageUrl;
    return url == null || url.isEmpty ? appleManageSubscriptionsUrl : url;
  }

  /// Cancelar dentro do app: só assinatura do Asaas (vale também no iOS).
  bool get canCancel => subscription != null && !_isApple;

  bool get canReactivate => _cardsAllowed;
  bool get canRetryPayment => _cardsAllowed;
  bool get canKeepPlan => _cardsAllowed;

  /// "Formas de pagamento", "Atualizar cartão" e dados do cartão.
  bool get canManageCards => _cardsAllowed;

  /// "Mudar de plano" leva à tela de planos: no Asaas com cartão; no iOS só
  /// para assinatura da Apple (a troca é uma nova compra na App Store).
  bool get canChangePlan => subscription == null
      ? false
      : provider == PaymentProvider.asaas
      ? !_isApple
      : _isApple;

  /// Histórico de cobranças do gateway não existe para assinatura da Apple.
  bool get canViewPaymentHistory => !_isApple;

  /// Abrir fatura/comprovante do Asaas (link externo de pagamento). No iOS
  /// nunca: o app não leva ninguém a pagar fora da Apple. Só depende do
  /// aparelho, então vale também sem assinatura carregada.
  bool get canOpenInvoiceLinks => provider == PaymentProvider.asaas;
}
