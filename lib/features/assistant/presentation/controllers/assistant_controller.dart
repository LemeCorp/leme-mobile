import 'package:flutter/foundation.dart';

import '../../../cards/domain/usecases/get_cards_usecase.dart';
import '../../domain/entities/assistant_draft.dart';
import '../../domain/entities/assistant_failure.dart';
import '../../domain/entities/assistant_history_entry.dart';
import '../../domain/entities/assistant_pending_action.dart';
import '../../domain/entities/assistant_quota.dart';
import '../../domain/usecases/assistant_usecases.dart';
import '../widgets/assistant_view_models.dart';

/// Estado da conversa com o Timão Agente.
///
/// Guarda o que o chat mostra ([items], [quota], [error]) e fala com a API. O
/// servidor não guarda a conversa: a cada mensagem seguem as últimas 10 falas.
/// Toda gravação passa por um cartão de confirmação: só o `confirm` cria a
/// despesa, e sempre para o `actionId` da última proposta.
class AssistantController extends ChangeNotifier {
  final SendAssistantMessageUseCase _send;
  final ConfirmAssistantActionUseCase _confirm;
  final CancelAssistantActionUseCase _cancel;
  final GetAssistantQuotaUseCase _getQuota;
  final GetCardsUseCase _getCards;

  AssistantController(
    this._send,
    this._confirm,
    this._cancel,
    this._getQuota,
    this._getCards,
  );

  final List<AssistantChatItem> _items = [];
  final Map<String, AssistantPendingAction> _actions = {};
  final Map<String, AssistantDraft> _edited = {};
  Map<String, String>? _cardLabels;

  String? _conversationId;
  bool _isThinking = false;
  AssistantQuotaView? _quota;
  AssistantErrorView? _error;
  String? _failedMessage;
  int _created = 0;
  int _sequence = 0;
  bool _disposed = false;

  List<AssistantChatItem> get items => List.unmodifiable(_items);
  bool get isThinking => _isThinking;
  AssistantQuotaView? get quota => _quota;
  AssistantErrorView? get error => _error;

  /// Despesas que o Timão criou nesta conversa (a Home recarrega a lista).
  int get createdExpenses => _created;

  /// Últimas falas da conversa, sem as mensagens de erro do app.
  List<AssistantHistoryEntry> get history => [
    for (final item in _items)
      if (item is AssistantMessageItem && !item.isError)
        AssistantHistoryEntry(
          role: item.isUser ? 'user' : 'assistant',
          content: item.text,
        ),
  ];

  /// Rascunho como o usuário o vê agora (com as correções), para pré-preencher
  /// o formulário. `null` se a ação não existe.
  AssistantDraft? draftFor(String actionId) =>
      _edited[actionId] ?? _actions[actionId]?.draft;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// Lê a cota do mês (contador do cabeçalho). Plano sem o Timão (`enabled`
  /// falso ou 403) vira o aviso de plano; qualquer outra falha só deixa o
  /// contador de fora: o servidor decide na hora de enviar.
  Future<void> loadQuota() async {
    final result = await _getQuota();
    result.fold(
      (failure) {
        if (failure.code == AssistantErrorCodes.featureNotInPlan) {
          _error = const AssistantErrorView(
            AssistantErrorKind.featureNotInPlan,
          );
        }
      },
      (quota) {
        if (!quota.enabled) {
          _error = const AssistantErrorView(
            AssistantErrorKind.featureNotInPlan,
          );
        } else {
          _quota = _quotaView(quota);
        }
      },
    );
    notifyListeners();
  }

  /// Depois de ver os planos: o aviso de cota ou de plano pode ter caído.
  Future<void> reloadAccess() async {
    final kind = _error?.kind;
    if (kind == AssistantErrorKind.quotaExceeded ||
        kind == AssistantErrorKind.featureNotInPlan) {
      _error = null;
      _quota = null;
    }
    await loadQuota();
  }

  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || _isThinking) return;

    final previous = history;
    _error = null;
    _failedMessage = null;
    _items.add(
      AssistantMessageItem(id: _nextId(), text: message, isUser: true),
    );
    _isThinking = true;
    notifyListeners();

    final result = await _send(
      message: message,
      history: previous,
      conversationId: _conversationId,
    );
    _isThinking = false;

    await result.fold(
      (failure) async {
        _failedMessage = message;
        _applyFailure(failure);
      },
      (reply) async {
        _conversationId = reply.conversationId.isEmpty
            ? _conversationId
            : reply.conversationId;
        if (reply.quota case final quota?) _quota = _quotaView(quota);
        if (reply.reply.isNotEmpty) {
          _items.add(
            AssistantMessageItem(
              id: _nextId(),
              text: reply.reply,
              isUser: false,
            ),
          );
        }
        if (reply.pendingAction case final action?) {
          await _addProposal(action);
        }
      },
    );
    notifyListeners();
  }

  /// Manda de novo a última mensagem que falhou, sem repetir a bolha dela.
  Future<void> retry() async {
    final message = _failedMessage;
    if (message == null || _isThinking) return;
    if (_items.isNotEmpty) {
      final last = _items.last;
      if (last is AssistantMessageItem && last.isUser && last.text == message) {
        _items.removeLast();
      }
    }
    await send(message);
  }

  /// Confirma a proposta [actionId], com as correções do usuário se houver.
  Future<void> confirm(String actionId) async {
    final proposal = _proposalOf(actionId);
    if (proposal == null || !proposal.canConfirm || proposal.busy) return;

    _setProposal(actionId, proposal.copyWith(busy: true, invalidFields: []));
    final result = await _confirm(actionId, edited: _edited[actionId]);

    result.fold(
      (failure) {
        final current = _proposalOf(actionId) ?? proposal;
        if (failure.isActionGone) {
          _setProposal(
            actionId,
            current.copyWith(
              status: AssistantProposalStatus.expired,
              busy: false,
            ),
          );
        } else if (failure.code == AssistantErrorCodes.invalidDraft) {
          // A ação segue pendente: o usuário corrige e confirma de novo.
          _setProposal(
            actionId,
            current.copyWith(busy: false, invalidFields: failure.fields),
          );
        } else {
          _setProposal(actionId, current.copyWith(busy: false));
          _addFailureMessage(failure, 'Não consegui registrar a despesa.');
        }
      },
      (_) {
        _created++;
        final current = _proposalOf(actionId) ?? proposal;
        _setProposal(
          actionId,
          current.copyWith(
            status: AssistantProposalStatus.confirmed,
            busy: false,
          ),
        );
      },
    );
    notifyListeners();
  }

  /// Descarta a proposta [actionId] (nada é gravado).
  Future<void> cancel(String actionId) async {
    final proposal = _proposalOf(actionId);
    if (proposal == null || !proposal.isPending || proposal.busy) return;

    _setProposal(actionId, proposal.copyWith(busy: true));
    final result = await _cancel(actionId);

    result.fold(
      (failure) {
        final current = _proposalOf(actionId) ?? proposal;
        if (failure.isActionGone) {
          // Já não existe no servidor: para o usuário, está descartada.
          _setProposal(
            actionId,
            current.copyWith(
              status: AssistantProposalStatus.cancelled,
              busy: false,
            ),
          );
        } else {
          _setProposal(actionId, current.copyWith(busy: false));
          _addFailureMessage(failure, 'Não consegui cancelar agora.');
        }
      },
      (_) {
        final current = _proposalOf(actionId) ?? proposal;
        _setProposal(
          actionId,
          current.copyWith(
            status: AssistantProposalStatus.cancelled,
            busy: false,
          ),
        );
      },
    );
    notifyListeners();
  }

  /// O usuário corrigiu a proposta no formulário: o card passa a mostrar os
  /// novos dados e o `confirm` os leva ao servidor. Nada é gravado aqui.
  Future<void> applyEdit(String actionId, AssistantDraft edited) async {
    final proposal = _proposalOf(actionId);
    if (proposal == null || !proposal.isPending) return;
    _edited[actionId] = edited;
    if (edited.cardId != null) await _loadCardLabels();
    _setProposal(
      actionId,
      proposal.copyWith(
        draft: _draftView(edited),
        missingFields: const [],
        invalidFields: const [],
      ),
    );
    notifyListeners();
  }

  String _nextId() => 'message-${_sequence++}';

  AssistantQuotaView _quotaView(AssistantQuota quota) =>
      AssistantQuotaView(used: quota.used, limit: quota.limit);

  /// Só a última proposta vale (o servidor guarda várias, mas o app confirma
  /// sempre a mais recente): as anteriores ainda pendentes ficam vencidas.
  Future<void> _addProposal(AssistantPendingAction action) async {
    if (action.draft.cardId != null) await _loadCardLabels();
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item is AssistantProposalItem && item.proposal.isPending) {
        _items[i] = AssistantProposalItem(
          actionId: item.actionId,
          proposal: item.proposal.copyWith(
            status: AssistantProposalStatus.expired,
            busy: false,
          ),
        );
      }
    }
    _actions[action.actionId] = action;
    _items.add(
      AssistantProposalItem(
        actionId: action.actionId,
        proposal: AssistantProposalView(
          draft: _draftView(action.draft),
          missingFields: action.missingFields,
          duplicate: _duplicateView(action),
        ),
      ),
    );
  }

  AssistantDuplicateView? _duplicateView(AssistantPendingAction action) {
    final warning = action.duplicateWarning;
    if (warning == null) return null;
    return AssistantDuplicateView(
      message: warning.message,
      matches: [
        for (final match in warning.matches)
          AssistantDuplicateMatchView(
            description: match.description,
            value: match.value,
            date: match.date,
            isOpenFinance: match.isOpenFinance,
          ),
      ],
    );
  }

  AssistantExpenseDraftView _draftView(AssistantDraft draft) {
    final cardId = draft.cardId;
    return AssistantExpenseDraftView(
      description: draft.description,
      value: draft.value,
      category: draft.category,
      paymentMethod: draft.paymentMethod,
      cardLabel: cardId == null
          ? null
          : _cardLabels?[cardId] ?? 'Cartão de crédito',
      installments: draft.installments,
      date: draft.date,
    );
  }

  /// Nome do cartão para o card ("Nubank •••• 1234"); sem a lista, o card usa
  /// um texto genérico. Busca uma vez por conversa.
  Future<void> _loadCardLabels() async {
    if (_cardLabels != null) return;
    final labels = <String, String>{};
    try {
      final result = await _getCards.execute();
      result.fold((_) {}, (cards) {
        for (final card in cards) {
          labels[card.id] = '${card.nome} •••• ${card.finalNumero}';
        }
      });
    } catch (_) {}
    _cardLabels = labels;
  }

  AssistantProposalView? _proposalOf(String actionId) {
    for (final item in _items) {
      if (item is AssistantProposalItem && item.actionId == actionId) {
        return item.proposal;
      }
    }
    return null;
  }

  void _setProposal(String actionId, AssistantProposalView proposal) {
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item is AssistantProposalItem && item.actionId == actionId) {
        _items[i] = AssistantProposalItem(
          actionId: actionId,
          proposal: proposal,
        );
        return;
      }
    }
  }

  /// Falha de uma ação da proposta: vira uma fala de erro do Timão.
  void _addFailureMessage(AssistantFailure failure, String fallback) {
    final text = failure.isOffline || failure.isUnavailable
        ? '$fallback Sem conexão com o Timão agora; tente de novo em instantes.'
        : fallback;
    _items.add(
      AssistantMessageItem(
        id: _nextId(),
        text: text,
        isUser: false,
        isError: true,
      ),
    );
  }

  void _applyFailure(AssistantFailure failure) {
    switch (failure.code) {
      case AssistantErrorCodes.quotaExceeded:
        final used = failure.used;
        final limit = failure.limit;
        if (used != null) _quota = AssistantQuotaView(used: used, limit: limit);
        _error = AssistantErrorView(
          AssistantErrorKind.quotaExceeded,
          used: used,
          limit: limit,
        );
      case AssistantErrorCodes.featureNotInPlan:
        _error = const AssistantErrorView(AssistantErrorKind.featureNotInPlan);
      case AssistantErrorCodes.rateLimited:
        _error = AssistantErrorView(
          AssistantErrorKind.rateLimited,
          retryAfterSeconds: failure.retryAfterSeconds,
        );
      default:
        _error = AssistantErrorView(
          failure.isOffline
              ? AssistantErrorKind.offline
              : failure.isUnavailable
              ? AssistantErrorKind.unavailable
              : AssistantErrorKind.generic,
        );
    }
  }
}
