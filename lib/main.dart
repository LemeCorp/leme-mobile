import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'core/theme/app_theme.dart';
import 'di/injector.dart';
import 'features/telemetry/presentation/telemetry.dart';
import 'features/telemetry/presentation/telemetry_route_observer.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';

final RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

Future<bool> _checkForUpdates() async {
  try {
    final PackageInfo info = await PackageInfo.fromPlatform();
    // Versão atual do app
    final String currentVersion = info.version;
    
    // TODO: Implementar a lógica real de verificação de atualização
    // Por exemplo, consultando uma API ou o Firebase Remote Config
    // Por enquanto, vamos apenas retornar false (sem atualização)
    // Em um cenário real, você compararia currentVersion com a versão mais recente disponível
    
    // Para demonstração, vamos imprimir a versão atual
    debugPrint('Versão atual do app: $currentVersion');
    
    // Aqui você faria a comparação real com a versão do servidor
    // return hasUpdate;
    return false;
  } catch (e) {
    debugPrint('Erro ao verificar atualizações: $e');
    return false;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load();
  await initializeDependencies();
  Telemetry.start();

  // Verifica atualizações antes de iniciar o app
  bool hasUpdate = await _checkForUpdates();
  
  runApp(FinanceApp(hasUpdate: hasUpdate));
}

class FinanceApp extends StatelessWidget {
  final bool hasUpdate;

  const FinanceApp({super.key, this.hasUpdate = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Leme',
      debugShowCheckedModeBanner: false,
      theme: LiquidGlass.enabled ? AppTheme.glass : AppTheme.dark,
      initialRoute: hasUpdate ? AppRoutes.updateAvailable : AppRoutes.splash,
      routes: AppPages.routes,
      navigatorObservers: [routeObserver, TelemetryRouteObserver()],
    );
  }
}
