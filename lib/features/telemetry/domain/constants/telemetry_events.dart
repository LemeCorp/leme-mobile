/// Lista fechada de eventos aceitos pelo backend (`POST /events`). Só entram
/// passos que o backend não enxerga sozinho: o que ele já sabe (despesa criada,
/// cartão, assinatura) sai das tabelas dele.
abstract final class TelemetryEvents {
  /// O app abriu, ou voltou do segundo plano depois de 30 minutos.
  static const appOpen = 'app_open';

  /// Tela aberta: `screen` é a rota; `tab`, a aba da home.
  static const screenView = 'screen_view';

  /// Conta criada neste aparelho.
  static const signupCompleted = 'signup_completed';

  /// Entrou com a senha.
  static const loginCompleted = 'login_completed';

  /// Trava de plano exibida: `feature` é o código do recurso (`MAX_CARDS`).
  static const paywallShown = 'paywall_shown';

  /// Conversa com o Timão Agente aberta. Sem conteúdo: o backend registra os
  /// demais passos do Timão (`assistant_*`) por conta própria e recusa esses
  /// nomes vindos do app.
  static const assistantOpened = 'assistant_opened';
}

/// Abas da home, com o nome que o ADM entende.
abstract final class TelemetryHomeTabs {
  static const inicio = 'inicio';
  static const cartoes = 'cartoes';
  static const fixas = 'fixas';
  static const relatorios = 'relatorios';
}
