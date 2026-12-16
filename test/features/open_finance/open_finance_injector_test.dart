import 'package:dio/dio.dart';
import 'package:finance_app_mobile/di/injector.dart';
import 'package:finance_app_mobile/features/open_finance/data/datasources/open_finance_remote_datasource.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_accounts_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_auto_sync.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_login_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_sync_controller.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/controllers/open_finance_webhook_controller.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.testLoad(
      fileInput: 'API_URL=http://localhost:3000/api\nX_API_KEY=chave-leme',
    );
    await initializeDependencies();
  });

  tearDown(() => injector.reset());

  test('cada tela recebe um controller novo', () {
    expect(
      injector<OpenFinanceLoginController>(),
      isNot(same(injector<OpenFinanceLoginController>())),
    );
    expect(
      injector<OpenFinanceAccountsController>(),
      isNot(same(injector<OpenFinanceAccountsController>())),
    );
  });

  test('sincronização: controller novo por tela, automática única', () {
    expect(
      injector<OpenFinanceSyncController>(),
      isNot(same(injector<OpenFinanceSyncController>())),
    );
    // Única: guarda quando rodou para não sincronizar a cada volta à Home.
    expect(
      injector<OpenFinanceAutoSync>(),
      same(injector<OpenFinanceAutoSync>()),
    );
  });

  test('as credenciais do webhook têm controller novo por abertura', () {
    expect(
      injector<OpenFinanceWebhookController>(),
      isNot(same(injector<OpenFinanceWebhookController>())),
    );
  });

  test('o Open Finance vai pela API do Leme, no mesmo cliente HTTP', () {
    expect(injector.isRegistered<OpenFinanceRemoteDataSource>(), isTrue);
    expect(injector<Dio>().options.baseUrl, 'http://localhost:3000/api');
    expect(injector<Dio>().options.headers['X-API-Key'], 'chave-leme');
  });
}
