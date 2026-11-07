import 'package:finance_app_mobile/di/injector.dart';
import 'package:finance_app_mobile/features/budget/presentation/controllers/budget_controller.dart';
import 'package:finance_app_mobile/features/budget/presentation/controllers/budget_editor_controller.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.testLoad(fileInput: 'API_URL=http://localhost:3000/api');
    await initializeDependencies();
  });

  tearDown(() => injector.reset());

  test('cada tela recebe um controller novo', () {
    // Dados do usuário não podem sobreviver à tela nem ao logout.
    expect(
      injector<BudgetController>(),
      isNot(same(injector<BudgetController>())),
    );
    expect(
      injector<BudgetEditorController>(),
      isNot(same(injector<BudgetEditorController>())),
    );
  });
}
