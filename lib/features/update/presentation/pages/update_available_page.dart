import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateAvailablePage extends StatelessWidget {
  const UpdateAvailablePage({Key? key}) : super(key: key);

  Future<void> _launchUrl() async {
    // Em um cenário real, você teria uma URL específica para a loja de aplicativos
    // Por enquanto, vamos usar uma URL genérica ou configurável
    final String? appStoreUrl = dotenv.env['APP_STORE_URL'];
    final String? playStoreUrl = dotenv.env['PLAY_STORE_URL'];
    
    // Tentar obter a URL apropriada baseado na plataforma
    // Para simplificação, vamos usar uma das URLs ou uma padrão
    final String storeUrl = appStoreUrl ?? playStoreUrl ?? 'https://example.com/app';
    
    if (!await launchUrl(Uri.parse(storeUrl))) {
      throw 'Could not launch $storeUrl';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.secondary,
            ],
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.update,
                  size: 80,
                  color: Colors.white,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Nova atualização disponível!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Uma nova versão do aplicativo está disponível. '
                  'Por favor, atualize para continuar usando todos os recursos.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: _launchUrl,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Atualizar Agora'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}