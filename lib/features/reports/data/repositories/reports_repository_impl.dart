import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/api_failure.dart';

import '../../../home/domain/entities/salary_cycle.dart';
import '../../domain/entities/chart_category.dart';
import '../../domain/entities/chart_fixed_vs_variable.dart';
import '../../domain/entities/chart_highest_month.dart';
import '../../domain/entities/chart_monthly_trend.dart';
import '../../domain/entities/chart_payment_method.dart';
import '../../domain/entities/chart_top_expense.dart';
import '../../domain/repositories/reports_repository.dart';
import '../datasources/reports_remote_datasource.dart';

class ReportsRepositoryImpl implements ReportsRepository {
  final ReportsRemoteDataSource _dataSource;

  ReportsRepositoryImpl(this._dataSource);

  @override
  Future<Either<String, List<ChartPaymentMethod>>> getPaymentMethods({int? year, int? month}) async {
    try {
      final models = await _dataSource.getPaymentMethods(year: year, month: month);
      return Right(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left('Erro ao carregar métodos de pagamento: $e');
    }
  }

  @override
  Future<Either<String, List<ChartCategory>>> getCategories({int? year, int? month}) async {
    try {
      final models = await _dataSource.getCategories(year: year, month: month);
      return Right(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left('Erro ao carregar categorias: $e');
    }
  }

  @override
  Future<Either<String, ChartHighestMonth>> getHighestMonth({int? year}) async {
    try {
      final model = await _dataSource.getHighestMonth(year: year);
      return Right(model.toEntity());
    } catch (e) {
      return Left('Erro ao carregar mês de maior gasto: $e');
    }
  }

  @override
  Future<Either<String, List<ChartMonthlyTrend>>> getMonthlyTrend({int? year}) async {
    try {
      final models = await _dataSource.getMonthlyTrend(year: year);
      return Right(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left('Erro ao carregar evolução mensal: $e');
    }
  }

  @override
  Future<Either<String, ChartFixedVsVariable>> getFixedVsVariable({int? year, int? month}) async {
    try {
      final model = await _dataSource.getFixedVsVariable(year: year, month: month);
      return Right(model.toEntity());
    } catch (e) {
      return Left('Erro ao carregar despesas fixas vs variáveis: $e');
    }
  }

  @override
  Future<Either<String, List<ChartTopExpense>>> getTopExpenses({int? year, int? month}) async {
    try {
      final models = await _dataSource.getTopExpenses(year: year, month: month);
      return Right(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left('Erro ao carregar maiores despesas: $e');
    }
  }

  @override
  Future<Either<String, Map<String, double>>> getMonthlySummary({int? month, int? year}) async {
    try {
      final model = await _dataSource.getMonthlySummary(month: month, year: year);
      return Right({
        'monthlyIncome': model.monthlyIncome,
        'totalExpenses': model.totalExpenses,
        'totalFixedExpenses': model.totalFixedExpenses,
        'remaining': model.remaining,
        'savingsGoalMonthly': model.savingsGoalMonthly,
        'spendingLimitMonthly': model.spendingLimitMonthly,
      });
    } catch (e) {
      return Left('Erro ao carregar resumo mensal: $e');
    }
  }

  @override
  Future<Either<String, String>> generateAi({required String prompt}) async {
    try {
      final response = await _dataSource.generateAi(prompt: prompt);
      return Right(response);
    } catch (e) {
      if (e is DioException &&
          e.response?.statusCode == 403 &&
          ApiFailure.from(e).code == 'FEATURE_NOT_IN_PLAN') {
        return const Left(aiFeatureNotInPlanMessage);
      }
      return Left('Erro ao gerar resposta: $e');
    }
  }

  @override
  Future<Either<String, List<SalaryCycle>>> getSalaryCycleHistory({int? limit}) async {
    try {
      final models = await _dataSource.getSalaryCycleHistory(limit: limit);
      return Right(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left('Erro ao carregar histórico de ciclos salariais: $e');
    }
  }
}
