import 'package:flutter/material.dart';

import '../../domain/entities/card.dart';
import '../../domain/usecases/create_card_usecase.dart';
import '../../domain/usecases/delete_card_usecase.dart';
import '../../domain/usecases/get_cards_usecase.dart';
import '../../domain/usecases/update_card_usecase.dart';
import '../../../plans/domain/entities/plan.dart';
import '../../../plans/domain/usecases/get_user_plan_usecase.dart';

enum CardsStatus { initial, loading, success, error }

class CardsController extends ChangeNotifier {
  final GetCardsUseCase _getCardsUseCase;
  final CreateCardUseCase _createCardUseCase;
  final UpdateCardUseCase _updateCardUseCase;
  final DeleteCardUseCase _deleteCardUseCase;
  final GetUserPlanUseCase _getUserPlanUseCase;

  CardsStatus _status = CardsStatus.initial;
  List<CreditCard> _cards = [];
  String? _errorMessage;

  CardsController(
    this._getCardsUseCase,
    this._createCardUseCase,
    this._updateCardUseCase,
    this._deleteCardUseCase,
    this._getUserPlanUseCase,
  );

  CardsStatus get status => _status;
  List<CreditCard> get cards => _cards;
  String? get errorMessage => _errorMessage;

  /// Plano efetivo quando o usuário já atingiu o limite de cartões dele
  /// (`null` se ainda pode cadastrar ou se não deu para consultar o plano).
  Future<Plan?> planAtCardLimit() async {
    final result = await _getUserPlanUseCase();
    final plan = result.getOrElse((_) => null);
    final limit = plan?.maxCardsLimit;
    if (plan == null || limit == null) return null;
    return _cards.length >= limit ? plan : null;
  }

  Future<void> loadCards() async {
    _status = CardsStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final result = await _getCardsUseCase.execute();

    result.fold(
      (error) {
        _status = CardsStatus.error;
        _errorMessage = error;
        notifyListeners();
      },
      (cards) {
        _cards = cards;
        _status = CardsStatus.success;
        notifyListeners();
      },
    );
  }

  Future<bool> createCard({
    required String nome,
    required String emissora,
    required String bandeira,
    required String finalNumero,
    required String nomeTitular,
    required int diaVencimento,
    required int diaFechamento,
    required double limiteDisponivel,
    required String cor,
    required String icone,
  }) async {
    final result = await _createCardUseCase.execute(
      nome: nome,
      emissora: emissora,
      bandeira: bandeira,
      finalNumero: finalNumero,
      nomeTitular: nomeTitular,
      diaVencimento: diaVencimento,
      diaFechamento: diaFechamento,
      limiteDisponivel: limiteDisponivel,
      cor: cor,
      icone: icone,
    );

    return result.fold(
      (error) {
        _errorMessage = error;
        notifyListeners();
        return false;
      },
      (_) {
        loadCards();
        return true;
      },
    );
  }

  Future<bool> updateCard({
    required String id,
    required String nome,
    required String emissora,
    required String bandeira,
    required String finalNumero,
    required String nomeTitular,
    required int diaVencimento,
    required int diaFechamento,
    required double limiteDisponivel,
    required String cor,
    required String icone,
  }) async {
    final result = await _updateCardUseCase.execute(
      id: id,
      nome: nome,
      emissora: emissora,
      bandeira: bandeira,
      finalNumero: finalNumero,
      nomeTitular: nomeTitular,
      diaVencimento: diaVencimento,
      diaFechamento: diaFechamento,
      limiteDisponivel: limiteDisponivel,
      cor: cor,
      icone: icone,
    );

    return result.fold(
      (error) {
        _errorMessage = error;
        notifyListeners();
        return false;
      },
      (_) {
        loadCards();
        return true;
      },
    );
  }

  Future<bool> deleteCard({required String id}) async {
    final result = await _deleteCardUseCase.execute(id: id);

    return result.fold(
      (error) {
        _errorMessage = error;
        notifyListeners();
        return false;
      },
      (_) {
        loadCards();
        return true;
      },
    );
  }
}