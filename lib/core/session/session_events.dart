/// Avisos de sessão do app: quem guarda estado por usuário (ex.: compra
/// pendente da Apple) escuta aqui para não vazar de uma conta para outra.
///
/// Quem manda os avisos é só o armazenamento da sessão:
/// - [notifyStarted]: depois de gravar um login novo (senha, biometria,
///   renovação) ou ao restaurar a sessão que já estava guardada.
/// - [notifyEnded]: quando a sessão é apagada (sair da conta, sessão
///   expirada sem biometria).
///
/// Um ouvinte com a mesma `key` substitui o anterior (o registro no injetor
/// pode rodar mais de uma vez). Erro de ouvinte nunca derruba o login.
abstract final class SessionEvents {
  static final _started = <String, Future<void> Function(String? userId)>{};
  static final _ended = <String, Future<void> Function()>{};

  static void listen(
    String key, {
    Future<void> Function(String? userId)? onStarted,
    Future<void> Function()? onEnded,
  }) {
    if (onStarted != null) _started[key] = onStarted;
    if (onEnded != null) _ended[key] = onEnded;
  }

  static void notifyStarted(String? userId) {
    for (final listener in _started.values.toList()) {
      _run(() => listener(userId));
    }
  }

  static void notifyEnded() {
    for (final listener in _ended.values.toList()) {
      _run(listener);
    }
  }

  /// Só para testes.
  static void clearListeners() {
    _started.clear();
    _ended.clear();
  }

  static void _run(Future<void> Function() call) {
    try {
      call().catchError((_) {});
    } catch (_) {
      // Um ouvinte com defeito não pode atrapalhar a sessão.
    }
  }
}
