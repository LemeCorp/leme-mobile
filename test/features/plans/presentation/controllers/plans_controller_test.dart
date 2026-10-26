import 'package:finance_app_mobile/features/plans/domain/entities/plan.dart';
import 'package:finance_app_mobile/features/plans/domain/repositories/plan_repository.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_plans_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/get_user_plan_usecase.dart';
import 'package:finance_app_mobile/features/plans/domain/usecases/subscription_usecases.dart';
import 'package:finance_app_mobile/features/plans/presentation/controllers/plans_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../fakes.dart';

class FakePlanRepository implements PlanRepository {
  Plan? userPlan;
  bool shouldFail = false;

  @override
  Future<Either<String, List<Plan>>> getPlans() async {
    if (shouldFail) return const Left('Erro ao buscar planos');
    return Right([freePlan, plusPlan, proPlan]);
  }

  @override
  Future<Either<String, Plan?>> getUserPlan() async {
    if (shouldFail) return const Left('Erro ao buscar plano');
    return Right(userPlan);
  }
}

void main() {
  late FakePlanRepository planRepository;
  late FakeSubscriptionRepository subscriptionRepository;
  late PlansController controller;

  setUp(() {
    planRepository = FakePlanRepository();
    subscriptionRepository = FakeSubscriptionRepository();
    controller = PlansController(
      GetPlansUseCase(planRepository),
      GetUserPlanUseCase(planRepository),
      GetSubscriptionUseCase(subscriptionRepository),
    );
  });

  test('sem plano informado o usuário fica no Free', () async {
    await controller.loadPlans();

    expect(controller.status, PlansStatus.success);
    expect(controller.plans, hasLength(3));
    expect(controller.currentPlan, freePlan);
    expect(controller.subscription, isNull);
    expect(controller.isCurrent(freePlan), isTrue);
  });

  test('carrega o plano efetivo e a assinatura', () async {
    planRepository.userPlan = plusPlan;
    subscriptionRepository.subscriptionResult = Right(buildSubscription());

    await controller.loadPlans();

    expect(controller.currentPlan, plusPlan);
    expect(controller.subscription?.isActive, isTrue);
  });

  test('erro ao carregar planos', () async {
    planRepository.shouldFail = true;

    await controller.loadPlans();

    expect(controller.status, PlansStatus.error);
    expect(controller.errorMessage, isNotNull);
  });
}
