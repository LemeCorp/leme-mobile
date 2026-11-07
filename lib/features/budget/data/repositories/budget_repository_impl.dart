import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';
import '../../domain/entities/budget_allocation.dart';
import '../../domain/entities/budget_overview.dart';
import '../../domain/entities/budget_plan.dart';
import '../../domain/entities/budget_suggestion.dart';
import '../../domain/repositories/budget_repository.dart';
import '../datasources/budget_remote_datasource.dart';
import '../models/budget_allocation_model.dart';

class BudgetRepositoryImpl implements BudgetRepository {
  final BudgetRemoteDataSource _remoteDataSource;

  BudgetRepositoryImpl(this._remoteDataSource);

  Future<Either<ApiFailure, T>> _run<T>(
    Future<T> Function() action,
    String fallback,
  ) async {
    try {
      return Right(await action());
    } catch (e) {
      return Left(ApiFailure.from(e, fallback: fallback));
    }
  }

  @override
  Future<Either<ApiFailure, BudgetOverview>> getOverview() => _run(
    () async => (await _remoteDataSource.getOverview()).toEntity(),
    'Erro ao carregar o planejamento',
  );

  @override
  Future<Either<ApiFailure, BudgetOverview>> saveBudget({
    required List<BudgetAllocation> items,
    required BudgetSource source,
  }) => _run(
    () async => (await _remoteDataSource.saveBudget(
      items: items.map(BudgetAllocationModel.fromEntity).toList(),
      source: source.value,
    )).toEntity(),
    'Erro ao salvar o planejamento',
  );

  @override
  Future<Either<ApiFailure, BudgetSuggestion>> suggestBudget({
    required List<String> categories,
    String? priority,
  }) => _run(
    () async => (await _remoteDataSource.suggestBudget(
      categories: categories,
      priority: priority,
    )).toEntity(),
    'Erro ao gerar a sugestão',
  );
}
