import 'package:equatable/equatable.dart';

import '../../domain/entities/budget_suggestion.dart';

class BudgetSuggestionItemModel extends Equatable {
  final String category;
  final double amount;
  final String? reason;

  const BudgetSuggestionItemModel({
    required this.category,
    required this.amount,
    this.reason,
  });

  factory BudgetSuggestionItemModel.fromJson(Map<String, dynamic> json) {
    return BudgetSuggestionItemModel(
      category: json['category'] as String,
      amount: (json['amount'] as num).toDouble(),
      reason: json['reason'] as String?,
    );
  }

  BudgetSuggestionItem toEntity() =>
      BudgetSuggestionItem(category: category, amount: amount, reason: reason);

  @override
  List<Object?> get props => [category, amount, reason];
}

class BudgetSuggestionModel extends Equatable {
  final String origin;
  final String summary;
  final double distributable;
  final int suggestionsLeft;
  final List<BudgetSuggestionItemModel> items;

  const BudgetSuggestionModel({
    required this.origin,
    required this.summary,
    required this.distributable,
    required this.suggestionsLeft,
    required this.items,
  });

  factory BudgetSuggestionModel.fromJson(Map<String, dynamic> json) {
    return BudgetSuggestionModel(
      origin: json['origin'] as String,
      summary: json['summary'] as String? ?? '',
      distributable: (json['distributable'] as num).toDouble(),
      suggestionsLeft: json['suggestionsLeft'] as int,
      items: (json['items'] as List<dynamic>)
          .map(
            (e) =>
                BudgetSuggestionItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  BudgetSuggestion toEntity() {
    return BudgetSuggestion(
      isFromAi: origin == 'AI',
      summary: summary,
      distributable: distributable,
      suggestionsLeft: suggestionsLeft,
      items: items.map((item) => item.toEntity()).toList(),
    );
  }

  @override
  List<Object?> get props => [
    origin,
    summary,
    distributable,
    suggestionsLeft,
    items,
  ];
}
