import 'dart:math' as math;

/// Modelos de visualização do Timão Agente: dados simples, sem API, que os
/// widgets desta pasta recebem por parâmetro. Quem integra (controller) converte
/// a resposta da API nestes tipos.

/// Como o usuário lança uma despesa pelo botão "+".
enum AssistantEntryMode { manual, assistant }

/// Cota de mensagens do mês. [limit] nulo = ilimitado (nenhum contador).
class AssistantQuotaView {
  final int used;
  final int? limit;

  const AssistantQuotaView({required this.used, this.limit});

  bool get unlimited => limit == null;

  /// Mensagens que ainda restam; 0 para ilimitado (não use: veja [unlimited]).
  int get remaining => limit == null ? 0 : math.max(0, limit! - used);

  bool get exhausted => limit != null && used >= limit!;
}

/// Rascunho de despesa proposto pelo Timão. Campos podem faltar enquanto
/// [AssistantProposalView.missingFields] não estiver vazio.
class AssistantExpenseDraftView {
  final String? description;
  final double? value;

  /// Valor da API: `FOOD`, `HOUSING`… (veja `expense_options.dart`).
  final String? category;

  /// Valor da API: `PIX`, `CREDIT_CARD`…
  final String? paymentMethod;

  /// Nome legível do cartão ("Nubank •••• 1234"); o app resolve o `cardId`.
  final String? cardLabel;

  /// Só vale para `CREDIT_CARD`.
  final int? installments;

  /// `YYYY-MM-DD`.
  final String? date;

  const AssistantExpenseDraftView({
    this.description,
    this.value,
    this.category,
    this.paymentMethod,
    this.cardLabel,
    this.installments,
    this.date,
  });
}

/// Despesa parecida que já existe.
class AssistantDuplicateMatchView {
  final String description;
  final double value;

  /// `YYYY-MM-DD` (aceita ISO completo).
  final String date;

  /// `true` = veio do Open Finance; `false` = lançada à mão.
  final bool isOpenFinance;

  const AssistantDuplicateMatchView({
    required this.description,
    required this.value,
    required this.date,
    this.isOpenFinance = false,
  });
}

class AssistantDuplicateView {
  final String message;
  final List<AssistantDuplicateMatchView> matches;

  const AssistantDuplicateView({
    required this.message,
    this.matches = const [],
  });
}

enum AssistantProposalStatus { pending, confirmed, cancelled, expired }

/// Proposta de despesa que espera (ou já teve) a decisão do usuário.
class AssistantProposalView {
  final AssistantExpenseDraftView draft;

  /// Nomes dos campos do rascunho que o Timão ainda precisa (`value`,
  /// `category`, `paymentMethod`, `cardId`, `installments`, `date`,
  /// `description`). Não vazio = não dá para confirmar.
  final List<String> missingFields;
  final AssistantDuplicateView? duplicate;
  final AssistantProposalStatus status;

  /// Confirmando/cancelando: o card mostra carregando e desliga os botões.
  final bool busy;

  /// Campos que a API recusou (`INVALID_DRAFT`): o card pede para revisar.
  final List<String> invalidFields;

  const AssistantProposalView({
    required this.draft,
    this.missingFields = const [],
    this.duplicate,
    this.status = AssistantProposalStatus.pending,
    this.busy = false,
    this.invalidFields = const [],
  });

  bool get isPending => status == AssistantProposalStatus.pending;

  /// Só dá para confirmar uma proposta pendente e completa.
  bool get canConfirm => isPending && missingFields.isEmpty;

  AssistantProposalView copyWith({
    AssistantExpenseDraftView? draft,
    List<String>? missingFields,
    AssistantDuplicateView? duplicate,
    AssistantProposalStatus? status,
    bool? busy,
    List<String>? invalidFields,
  }) {
    return AssistantProposalView(
      draft: draft ?? this.draft,
      missingFields: missingFields ?? this.missingFields,
      duplicate: duplicate ?? this.duplicate,
      status: status ?? this.status,
      busy: busy ?? this.busy,
      invalidFields: invalidFields ?? this.invalidFields,
    );
  }
}

/// Item da conversa: mensagem de texto ou proposta de despesa.
sealed class AssistantChatItem {
  /// Estável entre reconstruções (chave do item na lista).
  final String id;

  const AssistantChatItem(this.id);
}

class AssistantMessageItem extends AssistantChatItem {
  final String text;
  final bool isUser;

  /// Mensagem de falha mostrada como resposta do Timão (contorno de erro).
  final bool isError;

  const AssistantMessageItem({
    required String id,
    required this.text,
    required this.isUser,
    this.isError = false,
  }) : super(id);
}

class AssistantProposalItem extends AssistantChatItem {
  final AssistantProposalView proposal;

  const AssistantProposalItem({
    required String actionId,
    required this.proposal,
  }) : super(actionId);

  /// Id da ação no servidor (é também o [id] do item).
  String get actionId => id;
}

/// Situação que o chat não resolve sozinho.
enum AssistantErrorKind {
  /// `QUOTA_EXCEEDED`: usou todas as mensagens do mês.
  quotaExceeded,

  /// `RATE_LIMITED`: muitas mensagens por minuto.
  rateLimited,

  /// `ASSISTANT_UNAVAILABLE` (a cota não é gasta).
  unavailable,

  /// Sem internet.
  offline,

  /// `FEATURE_NOT_IN_PLAN`.
  featureNotInPlan,

  /// Qualquer outra falha.
  generic,
}

class AssistantErrorView {
  final AssistantErrorKind kind;

  /// `quotaExceeded`: mensagens usadas e limite do mês.
  final int? used;
  final int? limit;

  /// `rateLimited`: segundos até poder enviar de novo.
  final int? retryAfterSeconds;

  const AssistantErrorView(
    this.kind, {
    this.used,
    this.limit,
    this.retryAfterSeconds,
  });

  /// Erros que impedem de continuar: o campo de texto some.
  bool get blocksInput =>
      kind == AssistantErrorKind.quotaExceeded ||
      kind == AssistantErrorKind.featureNotInPlan;
}

/// Nome em português de um campo do rascunho (`missingFields`/`fields`).
String assistantFieldLabel(String field) {
  switch (field) {
    case 'description':
      return 'Descrição';
    case 'value':
      return 'Valor';
    case 'category':
      return 'Categoria';
    case 'paymentMethod':
      return 'Forma de pagamento';
    case 'cardId':
      return 'Cartão';
    case 'installments':
      return 'Parcelas';
    case 'date':
      return 'Data';
    default:
      return field;
  }
}

/// "Valor, Categoria e Data".
String assistantFieldList(List<String> fields) {
  final labels = fields.map(assistantFieldLabel).toList();
  if (labels.length <= 1) return labels.join();
  return '${labels.sublist(0, labels.length - 1).join(', ')} e ${labels.last}';
}
