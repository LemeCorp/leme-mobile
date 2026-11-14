import 'package:flutter/material.dart';

import '../../../../core/widgets/leme/leme.dart';
import '../../../../di/injector.dart';
import '../controllers/open_finance_login_controller.dart';
import 'open_finance_accounts_page.dart';
import 'open_finance_login_page.dart';

/// Entrada do Open Finance: com login guardado, abre direto nas contas; sem
/// ele, mostra o login. A troca acontece na própria rota, sem uma segunda
/// transição de tela.
class OpenFinanceEntryPage extends StatefulWidget {
  const OpenFinanceEntryPage({super.key});

  @override
  State<OpenFinanceEntryPage> createState() => _OpenFinanceEntryPageState();
}

class _OpenFinanceEntryPageState extends State<OpenFinanceEntryPage> {
  final _controller = injector<OpenFinanceLoginController>();

  @override
  void initState() {
    super.initState();
    _controller.restoreSession();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => switch (_controller.status) {
        OpenFinanceLoginStatus.restoring => Scaffold(
          appBar: AppBar(title: const Text('Open Finance')),
          body: const Center(child: LemeLoader()),
        ),
        OpenFinanceLoginStatus.success => OpenFinanceAccountsPage(
          credentials: _controller.credentials!,
        ),
        _ => const OpenFinanceLoginPage(),
      },
    );
  }
}
