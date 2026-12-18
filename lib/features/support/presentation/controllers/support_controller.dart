import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/support_conversation.dart';
import '../../domain/entities/support_message.dart';
import '../../domain/entities/support_send_result.dart';
import '../../domain/usecases/support_usecases.dart';

enum SupportStatus { idle, loading, ready, error }

/// Estado do chat de suporte: conversa, envio, leitura e atualização periódica.
///
/// O acesso é decidido pelo backend: `403 SUPPORT_REQUIRES_PAID_PLAN` vira
/// [requiresPaidPlan] para a tela mostrar o estado de plano gratuito.
class SupportController extends ChangeNotifier {
  static const int maxMessageLength = 2000;
  static const String paidPlanRequiredCode = 'SUPPORT_REQUIRES_PAID_PLAN';
  static const Duration defaultPollInterval = Duration(seconds: 8);

  final GetSupportConversationUseCase _getConversation;
  final SendSupportMessageUseCase _sendMessage;
  final MarkSupportReadUseCase _markRead;
  final Duration pollInterval;

  SupportController(
    this._getConversation,
    this._sendMessage,
    this._markRead, {
    this.pollInterval = defaultPollInterval,
  });

  SupportStatus _status = SupportStatus.idle;
  SupportConversation? _conversation;
  String? _errorMessage;
  bool _requiresPaidPlan = false;
  bool _sending = false;
  String? _sendError;
  bool _polling = false;
  bool _pollInFlight = false;
  Timer? _timer;
  int _generation = 0;
  int _mutation = 0;
  bool _disposed = false;

  SupportStatus get status => _status;
  SupportConversation? get conversation => _conversation;
  List<SupportMessage> get messages =>
      _conversation?.messages ?? const <SupportMessage>[];
  String? get errorMessage => _errorMessage;
  bool get requiresPaidPlan => _requiresPaidPlan;
  bool get sending => _sending;
  String? get sendError => _sendError;
  bool get isEmpty => messages.isEmpty;
  bool get isClosed => _conversation?.isClosed ?? false;
  bool get polling => _polling;

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool _isPaidPlanRequired(ApiFailure failure) =>
      failure.code == paidPlanRequiredCode || failure.statusCode == 403;

  /// Limpa o estado (logout, troca de usuário, fim de sessão).
  void reset() {
    _generation++;
    _mutation++;
    _timer?.cancel();
    _timer = null;
    _polling = false;
    _pollInFlight = false;
    _status = SupportStatus.idle;
    _conversation = null;
    _errorMessage = null;
    _requiresPaidPlan = false;
    _sending = false;
    _sendError = null;
    _notify();
  }

  void clearSendError() {
    if (_sendError == null) return;
    _sendError = null;
    _notify();
  }

  /// Carrega a conversa do usuário.
  ///
  /// Sem dados na tela vai para [SupportStatus.loading] e, em falha, para
  /// [SupportStatus.error]. Com dados já carregados (refresh, pull-to-refresh
  /// ou retorno à tela) atualiza em silêncio e mantém o que está visível se a
  /// leitura falhar. Devolve `true` quando a leitura deu certo.
  Future<bool> load({bool refresh = false}) async {
    final generation = _generation;
    final initial = !refresh && _status != SupportStatus.ready;
    if (initial) {
      _status = SupportStatus.loading;
      _errorMessage = null;
      _notify();
    }
    final mutation = _mutation;
    final result = await _getConversation.execute();
    if (_disposed || generation != _generation) return false;
    // Um envio começou durante a leitura: a resposta pode ser anterior à
    // mensagem enviada e não pode sobrescrevê-la.
    if (mutation != _mutation) return true;

    return result.fold(
      (failure) {
        if (_isPaidPlanRequired(failure)) {
          _requiresPaidPlan = true;
          _conversation = null;
          _errorMessage = null;
          _status = SupportStatus.ready;
          _restartTimer();
          _notify();
          return true;
        }
        if (_status == SupportStatus.ready && !initial) return false;
        _status = SupportStatus.error;
        _errorMessage = failure.message;
        _restartTimer();
        _notify();
        return false;
      },
      (conversation) {
        _requiresPaidPlan = false;
        _errorMessage = null;
        _conversation = conversation;
        _status = SupportStatus.ready;
        _restartTimer();
        _notify();
        if (conversation != null && conversation.unreadCount > 0) {
          unawaited(_markConversationRead(generation));
        }
        return true;
      },
    );
  }

  /// Atualização manual (pull-to-refresh), sem trocar a tela para carregando.
  Future<bool> refresh() => load(refresh: true);

  /// Envia uma mensagem. Devolve `true` quando o backend gravou.
  Future<bool> send(String rawText) async {
    if (_sending) return false;
    final text = rawText.trim();
    if (text.isEmpty) {
      _sendError = 'Escreva uma mensagem antes de enviar.';
      _notify();
      return false;
    }
    if (text.length > maxMessageLength) {
      _sendError =
          'A mensagem pode ter até $maxMessageLength caracteres.';
      _notify();
      return false;
    }

    final generation = _generation;
    _mutation++;
    final mutation = _mutation;
    _sending = true;
    _sendError = null;
    _notify();

    final result = await _sendMessage.execute(text);
    if (_disposed || generation != _generation) return false;
    if (mutation != _mutation) return false;

    final ok = result.fold(
      (failure) {
        if (_isPaidPlanRequired(failure)) {
          _requiresPaidPlan = true;
          _conversation = null;
          _errorMessage = null;
          _status = SupportStatus.ready;
          _restartTimer();
        } else {
          _sendError = failure.message;
        }
        return false;
      },
      (result) {
        _requiresPaidPlan = false;
        _sendError = null;
        _appendSent(result);
        _status = SupportStatus.ready;
        return true;
      },
    );

    _sending = false;
    _notify();
    return ok;
  }

  void _appendSent(SupportSendResult result) {
    final message = result.message;
    final current = _conversation;
    if (current == null) {
      _conversation = SupportConversation(
        id: result.conversationId,
        status: result.conversationStatus,
        lastMessageAt: message.createdAt,
        unreadCount: 0,
        messages: [message],
      );
      return;
    }
    final messages = [
      ...current.messages.where((item) => item.id != message.id),
      message,
    ];
    _conversation = current.copyWith(
      status: result.conversationStatus,
      lastMessageAt: message.createdAt,
      unreadCount: current.unreadCount,
      messages: messages,
    );
  }

  /// Começa a consultar o backend a cada [_pollInterval] (chamar com a tela
  /// visível; [stopPolling] ao sair).
  void startPolling() {
    if (_disposed) return;
    _polling = true;
    _restartTimer();
  }

  void stopPolling() {
    _polling = false;
    _timer?.cancel();
    _timer = null;
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = null;
    if (_disposed || !_polling) return;
    if (_requiresPaidPlan || _status != SupportStatus.ready) return;
    _timer = Timer.periodic(pollInterval, (_) => _poll());
  }

  Future<void> _poll() async {
    if (_disposed || !_polling || _pollInFlight || _sending) return;
    if (_status != SupportStatus.ready || _requiresPaidPlan) return;

    _pollInFlight = true;
    final generation = _generation;
    final mutation = _mutation;
    final result = await _getConversation.execute();
    _pollInFlight = false;
    if (_disposed || generation != _generation) return;
    if (mutation != _mutation) return;

    result.fold(
      (_) {
        // Falha passageira no polling: mantém a conversa e tenta no próximo ciclo.
      },
      (conversation) {
        if (conversation == null) {
          if (_conversation != null) {
            _conversation = null;
            _notify();
          }
          return;
        }
        final previous = _conversation;
        final changed =
            previous == null ||
            previous.id != conversation.id ||
            previous.status != conversation.status ||
            previous.messages.length != conversation.messages.length ||
            (previous.messages.isNotEmpty &&
                conversation.messages.isNotEmpty &&
                previous.messages.last.id != conversation.messages.last.id);
        if (changed) {
          _conversation = conversation;
          _notify();
        }
        if (conversation.unreadCount > 0) {
          unawaited(_markConversationRead(generation));
        }
      },
    );
  }

  Future<void> _markConversationRead(int generation) async {
    final result = await _markRead.execute();
    if (_disposed || generation != _generation) return;
    result.fold(
      (_) {
        // Na próxima leitura o contador do backend continua > 0 e tenta de novo.
      },
      (_) {
        final current = _conversation;
        if (current == null || current.unreadCount == 0) return;
        _conversation = current.copyWith(unreadCount: 0);
        _notify();
      },
    );
  }
}
