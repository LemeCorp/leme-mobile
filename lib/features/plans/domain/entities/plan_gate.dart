import 'plan_feature.dart';

/// Travas do app: cada recurso que depende do plano e as features que o
/// liberam (basta uma delas ligada e incluída no plano do usuário).
///
/// Único lugar que liga recurso do app a feature de plano. Ao mudar planos ou
/// features no ADM, siga `docs/travas-de-plano.md`.
enum PlanGate {
  /// Lançar despesas: "+" do início e "+" das despesas fixas.
  manualExpenses(
    'Controle manual de despesas e receitas',
    [PlanFeatureCode.manualExpenses],
  ),

  /// Aba Relatórios. ADVANCED_REPORTS engloba o básico (o Plus e o Pro não
  /// trazem BASIC_REPORTS ligado).
  basicReports(
    'Relatórios de gastos',
    [PlanFeatureCode.basicReports, PlanFeatureCode.advancedReports],
  ),

  /// Card "Ciclos salariais" dos relatórios.
  advancedReports(
    'Relatórios avançados por ciclo',
    [PlanFeatureCode.advancedReports],
  ),

  /// Timão, o assistente com IA dos relatórios, e a sugestão do planejamento.
  aiInsights(
    'Inteligência Financeira com IA',
    [PlanFeatureCode.aiInsights],
  ),

  /// Timão Agente: o assistente do "+" que cadastra e consulta as despesas do
  /// usuário por conversa. A feature tem cota mensal de mensagens (`limit`).
  aiAssistant(
    'Timão Agente',
    [PlanFeatureCode.aiAssistant],
  ),

  /// Tela Patrimônio (entrada em Configurações).
  patrimony(
    'Acompanhamento patrimonial',
    [PlanFeatureCode.patrimonyTracking],
  );

  /// Nome do recurso quando o catálogo não traz a feature para exibir.
  final String label;
  final List<PlanFeatureCode> unlockedBy;

  const PlanGate(this.label, this.unlockedBy);
}
