import 'package:finance_app_mobile/di/injector.dart';
import 'package:finance_app_mobile/features/account_deletion/presentation/controllers/account_deletion_controller.dart';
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

  test('cada abertura da tela recebe um controller novo', () {
    // O token de exclusão não pode sobreviver à tela nem ao logout.
    expect(
      injector<AccountDeletionController>(),
      isNot(same(injector<AccountDeletionController>())),
    );
  });
}
