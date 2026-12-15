# Travas de plano

Referência para manter as travas do app alinhadas aos planos do ADM. Sempre que
um plano for criado, excluído ou alterado, ou uma feature for ligada, desligada,
criada ou removida, siga o [roteiro de mudanças](#6-roteiro-de-mudanças).

## 1. Como funciona

```
ADM (leme-adm) ─▶ finance-app-ws ─▶ GET /plans           catálogo: planos ativos e suas features
                                  └▶ GET /users/:id/plan  plano efetivo do usuário (sem assinatura = FREE)
                                              │
                                              ▼
                                 PlanAccessController  (singleton, carrega os dois)
                                              │
        ┌─────────────────────────────────────┼──────────────────────────────────┐
        ▼                                     ▼                                  ▼
 ensurePlanAccess(ctx, gate)       ensurePlanLimit(ctx, code, used:)     PlanLockPill / canUse(gate)
 antes de abrir um recurso         antes de cadastrar mais um item       marcações visuais
        │                                     │
        └──── bloqueado ─▶ showPlanUpgradeSheet ─▶ "Ver planos" ─▶ tela de planos ─▶ recarrega
```

- **Feature**: item do catálogo do ADM (`code`, `name`, `description`).
- **Ligação plano ↔ feature**: o que muda de plano para plano: `included` (bool)
  e `limit` (int ou `null`).
- **Trava (`PlanGate`)**: recurso do app que depende do plano, com a lista de
  feature codes que o liberam. Basta uma delas para liberar.
- **Limite**: feature de quantidade. Hoje só existe `MAX_CARDS`. O
  `AI_ASSISTANT` (Timão Agente) também tem `limit` (mensagens por mês), mas a
  cota é contada e imposta pelo servidor (veja a seção 3).

## 2. Regras

1. **Trava liberada** se o plano efetivo tem *alguma* feature de
   `PlanGate.unlockedBy` **ligada e com `included: true`**. Feature ligada com
   `included: false`, ou não ligada, mantém a trava fechada.
2. **Limite** é o `limit` da ligação; `null` = ilimitado. Se a feature não
   estiver ligada ao plano, também é ilimitado, e `included` não conta. É a
   mesma regra do backend (`card.service.ts`). Para bloquear de vez, use
   `limit: 0`.
3. **Nunca trave por tipo ou nome de plano** (`isPro`, `type == 'PLUS'`). Os
   tipos são livres no ADM, e só `FREE` é reservado. Trave sempre pelo `code`
   da feature.
4. **Code que o app não conhece** (fora de `PlanFeatureCode`) vira `unknown`,
   não libera nada e só aparece na vitrine de planos.
5. **Se o plano não carregar, tudo fica liberado** (falha de rede antes da
   primeira carga). Quem paga não pode ser barrado por instabilidade, e os
   recursos travados dependem da API de qualquer forma. Se der erro depois de
   já ter carregado, vale o último plano conhecido.
6. **Quando recarrega**: ao abrir a Home; ao voltar para ela de qualquer tela ou
   sheet (`didPopNext`); quando uma trava barra; e na volta de "Ver planos".
   Quando a trava barra, o convite abre **na hora** com o plano em memória e
   a recarga roda em paralelo (o usuário pode ter acabado de assinar). Se ela
   liberar o recurso, o convite fecha sozinho e a ação segue. Só a primeira
   carga (nenhum plano em memória) espera a rede antes de decidir.
7. **Convite**: sugere o plano mais barato do catálogo (só ativos) que libera a
   trava. O nome do recurso vem do catálogo (`feature.name`), e
   `PlanGate.label` é usado se ele faltar.
8. **O que já existe continua acessível**: editar e excluir despesas, cartões
   etc. segue liberado depois de um downgrade. A trava só barra criar ou abrir.

## 3. O que o backend valida

| Trava | App | Backend |
|---|---|---|
| `MAX_CARDS` | `ensurePlanLimit` | `card.service.ts` → `403 PLAN_LIMIT_REACHED` |
| `AI_INSIGHTS` | `ensurePlanAccess` | `POST /ai/generate` → `403 FEATURE_NOT_IN_PLAN`. O Analista trata esse código com o convite padrão de plano |
| `AI_ASSISTANT` | `ensurePlanAccess` ao abrir o Timão | Todas as rotas `/users/:id/assistant/*` → `403 FEATURE_NOT_IN_PLAN`; cota mensal (`limit` da ligação) → `429 QUOTA_EXCEEDED`. **O servidor decide**: o app só antecipa a UI |
| Demais travas | Sim | **Não.** Relatórios e patrimônio não conferem o plano. A sugestão do planejamento (`POST /users/:id/budget/suggestion`) só tem o limite de 10 usos por ciclo (`429 AI_LIMIT_REACHED`) |

As travas que só existem no app podem ser contornadas por quem chamar a API
direto. Para fechar de verdade, replique a regra no `finance-app-ws` com
`planRepository.findEffectiveByUserId(userId)` +
`plan.feature(code)?.included`, como o `CardService` faz para `MAX_CARDS`.

## 4. Travas atuais

Registro: [`plan_gate.dart`](../lib/features/plans/domain/entities/plan_gate.dart).

| Trava | Liberada por | Onde é aplicada | Quando bloqueada |
|---|---|---|---|
| `PlanGate.manualExpenses` | `MANUAL_EXPENSES` | `home_page.dart` `_onAddExpense` (+ do início); `fixed_expenses_page.dart` `_onAdd` | Convite ao tocar no + |
| `PlanGate.basicReports` | `BASIC_REPORTS` **ou** `ADVANCED_REPORTS` | `reports_page.dart` `_buildBody` | A aba mostra o estado bloqueado com "Ver planos" e esconde o seletor de ano |
| `PlanGate.advancedReports` | `ADVANCED_REPORTS` | `reports_page.dart`, card "Ciclos salariais" | `LockedReportCard` com selo do plano; o toque abre o convite |
| `PlanGate.aiInsights` | `AI_INSIGHTS` | `reports_page.dart` `_onOpenAi` (Timão); `budget_editor_page.dart` `_onSuggest` ("Sugerir com IA") | Convite ao tocar no botão do Timão; selo com o plano em "Sugerir com IA", e o toque abre o convite. O planejamento manual fica livre em todos os planos |
| `PlanGate.aiAssistant` | `AI_ASSISTANT` | `home_page.dart` `_onAddExpense` / `_ensureModeAccess` (botão +, chave Manual \| Timão); `assistant_add_sheet.dart`; `assistant_chat_host.dart` (cota e plano vindos da API) | O + abre direto na última escolha (Manual na primeira vez). No topo do sheet há uma chave com o ícone do timão e as estrelinhas; com o plano sem o Timão ela mostra um cadeado e o toque abre o convite, sem trocar de lado. Cota esgotada: o chat mostra "Você usou X de X" com **Usar formulário** / **Ver planos**. Se a escolha salva era Timão e a trava fechou, o + abre no formulário. O formulário manual segue pela trava `manualExpenses` |
| `PlanGate.patrimony` | `PATRIMONY_TRACKING` | `settings_page.dart` `_openPatrimony` | Selo com o plano no item; o toque abre o convite |
| Limite de cartões | `MAX_CARDS.limit` | `cards_page.dart` `_openForm` | Convite "Você chegou ao limite do X" |

Features sem trava no app:

| Feature | Motivo |
|---|---|
| `BANK_SYNC` | Ainda não há tela de Open Finance. Ao implementar, crie `PlanGate.bankSync` |
| `PRIORITY_SUPPORT` | Informativa (atendimento), sem tela no app |

> `ADVANCED_REPORTS` também libera `basicReports` porque o Plus e o Pro não têm
> `BASIC_REPORTS` ligado. Sem isso, quem paga perderia a aba de relatórios.

## 5. Catálogo atual

`GET /plans` em **03/11/2026**. O retrato está em
[`test/features/plans/catalog_snapshot.dart`](../test/features/plans/catalog_snapshot.dart).

| Feature (`code`) | Grátis (`FREE`) R$ 0 | Plus (`PLUS`) R$ 5,90 | Pro (`PRO`) R$ 8,50 |
|---|---|---|---|
| `MANUAL_EXPENSES` | ✅ | ✅ | ✅ |
| `MAX_CARDS` | ✅ limite 1 | ✅ limite 3 | ✅ ilimitado |
| `BASIC_REPORTS` | ✅ | — | — |
| `ADVANCED_REPORTS` | — | ✅ | ✅ |
| `BANK_SYNC` | ❌ | ✅ | ✅ |
| `PATRIMONY_TRACKING` | — | ❌ | ✅ |
| `AI_INSIGHTS` | — | ❌ | ✅ |
| `AI_ASSISTANT` | — | — | — |
| `PRIORITY_SUPPORT` | — | — | ✅ |

✅ ligada e incluída · ❌ ligada com `included: false` · — não ligada

> `AI_ASSISTANT` (Timão Agente) já existe no catálogo do ADM, mas ainda **não
> está ligada a nenhum plano** (retrato de 03/11/2026 não a traz). Até o ADM
> ligá-la a um plano, todos veem o Timão bloqueado com o convite. Ao ligar,
> siga o caso C: atualize `catalog_snapshot.dart` e a matriz abaixo.

Travas resultantes (a mesma matriz de
[`plan_gate_test.dart`](../test/features/plans/domain/plan_gate_test.dart)):

| Trava | Grátis | Plus | Pro |
|---|---|---|---|
| `manualExpenses` | ✅ | ✅ | ✅ |
| `basicReports` | ✅ | ✅ | ✅ |
| `advancedReports` | 🔒 | ✅ | ✅ |
| `aiInsights` | 🔒 | 🔒 | ✅ |
| `aiAssistant` | 🔒 | 🔒 | 🔒 |
| `patrimony` | 🔒 | 🔒 | ✅ |
| Cartões | até 1 | até 3 | ilimitado |

## 6. Roteiro de mudanças

**Primeiro passo, sempre:** busque o catálogo e compare com a seção 5.

```bash
set -a; source .env; set +a
curl -s -H "X-API-Key: $X_API_KEY" "$API_URL/plans" | python3 -m json.tool
```

Depois identifique o caso abaixo. Em todos eles, termine com o
[checklist](#7-checklist).

### A. Criou um plano

Nenhum código muda se o plano só usa features que o app já conhece. As travas
e o convite se ajustam sozinhos.

- Adicione o plano em `catalog_snapshot.dart` e a coluna dele em
  `plan_gate_test.dart` e na seção 5.
- Se o plano usa um `code` novo, siga também o caso D, E ou H.

### B. Excluiu ou desativou um plano

Nenhum código muda (`/plans` só traz planos ativos).

- Tire o plano de `catalog_snapshot.dart`, de `plan_gate_test.dart` e da
  seção 5.
- Confira se alguma trava ficou sem plano que a libere. Nesse caso o convite
  passa a dizer "Recurso fora do seu plano". Avise o usuário.
- Se era o `FREE`: o backend não deixa excluir.

### C. Ligou ou desligou uma feature conhecida, ou mudou `included`/`limit`

Nenhum código muda.

- Atualize `catalog_snapshot.dart`, a matriz de `plan_gate_test.dart` e a
  seção 5.
- Se o Plus ou o Pro perder `ADVANCED_REPORTS` sem ganhar `BASIC_REPORTS`, o
  plano perde a aba de relatórios. Confirme com o usuário se é isso mesmo.

### D. Feature nova que deve travar um recurso do app

1. Em [`plan_feature.dart`](../lib/features/plans/domain/entities/plan_feature.dart),
   adicione o valor em `PlanFeatureCode` com o `code` **exato** do ADM.
2. Em [`plan_gate.dart`](../lib/features/plans/domain/entities/plan_gate.dart),
   adicione o `PlanGate` com `label` (nome de reserva) e `unlockedBy`. Exemplo
   real: `PlanGate.aiAssistant` (`AI_ASSISTANT`, Timão Agente).
3. Aplique a trava na UI:
   - **Ação** (abrir tela, sheet, botão):
     ```dart
     if (!await ensurePlanAccess(context, PlanGate.novaTrava)) return;
     if (!mounted) return;
     // segue com a ação
     ```
   - **Item de lista ou menu**: `trailing: const PlanLockPill(gate: PlanGate.novaTrava)`.
   - **Seção inteira** (como a aba Relatórios): ouça o
     `PlanAccessController` e troque o conteúdo por um estado bloqueado quando
     `!canUse(gate)`.
   - **Card dentro de uma tela**: `LockedReportCard`, ou algo no mesmo padrão.
4. Cubra cada ponto de entrada do recurso (`grep` pela rota ou pelo sheet).
   Uma trava só no menu deixa as outras entradas abertas.
5. Atualize os testes, a seção 4 e a seção 5.
6. Pergunte se é para replicar no backend (seção 3).

### E. Feature nova de limite (quantidade)

1. Adicione o valor em `PlanFeatureCode`.
2. Antes de criar o item:
   ```dart
   final allowed = await ensurePlanLimit(
     context,
     PlanFeatureCode.novoLimite,
     used: _controller.items.length,
     message: (plan, limit) => 'No plano ${plan.name} você cadastra até $limit …',
   );
   if (!allowed || !mounted) return;
   ```
   Para um limite imposto só pelo servidor (como a cota do Timão), o app não
   conta o uso: ele lê `GET /users/:id/assistant/quota` e trata o
   `429 QUOTA_EXCEEDED` na própria tela, sem `ensurePlanLimit`.
3. Se a comparação de planos deve mostrar ganho ou perda desse limite, ajuste
   [`plan_comparison.dart`](../lib/features/plans/domain/entities/plan_comparison.dart),
   que hoje trata só `MAX_CARDS`.
4. Replique no backend, que é quem garante o limite (como o `CardService`).
5. Atualize os testes e as seções 4 e 5.

### F. Removeu uma feature do catálogo ou trocou o `code`

**Atenção:** se a feature libera uma trava e some de todos os planos, o recurso
fica **bloqueado para todo mundo**.

- Se o recurso deve ficar livre para todos: remova o `PlanGate` e as chamadas
  de `ensurePlanAccess`/`PlanLockPill` dele.
- Se o recurso passa a depender de outra feature: troque o `unlockedBy` (caso G).
- Se o `code` mudou: atualize o valor em `PlanFeatureCode` para o novo `code`.
- Remova de `PlanFeatureCode` os valores que não existem mais e não são usados.
- Atualize os testes e as seções 4 e 5.

### G. Mudou qual feature libera um recurso

Basta mudar o `unlockedBy` do `PlanGate` em `plan_gate.dart`. Depois atualize
a matriz de `plan_gate_test.dart` e as seções 4 e 5.

### H. Feature só informativa (sem recurso no app)

Nenhuma trava. Se o `code` for novo, não precisa entrar em `PlanFeatureCode`,
porque a vitrine mostra `feature.name` de qualquer jeito. Registre-a na tabela
"Features sem trava no app" (seção 4).

## 7. Checklist

- [ ] `catalog_snapshot.dart` igual ao `/plans` atual
- [ ] Matriz de `plan_gate_test.dart` atualizada
- [ ] Seções 4 e 5 deste documento atualizadas (inclusive a data do retrato)
- [ ] Todos os pontos de entrada do recurso cobertos pela trava
- [ ] `flutter analyze` e `flutter test` sem erros
- [ ] Backend: replicar a regra ou deixar registrado que ficou só no app

## 8. Arquivos

| Arquivo | Papel |
|---|---|
| `lib/features/plans/domain/entities/plan_feature.dart` | `PlanFeatureCode`: codes conhecidos pelo app |
| `lib/features/plans/domain/entities/plan_gate.dart` | `PlanGate`: registro de travas |
| `lib/features/plans/domain/entities/plan.dart` | `includes`, `unlocks`, `limitOf`: regras de leitura |
| `lib/features/plans/presentation/controllers/plan_access_controller.dart` | Plano efetivo e catálogo em memória; `canUse`, `limitOf`, `cheapestPlanUnlocking` |
| `lib/features/plans/presentation/plan_access.dart` | `ensurePlanAccess`, `ensurePlanLimit`, `openPlansPage` |
| `lib/features/plans/presentation/widgets/plan_upgrade_sheet.dart` | Convite para assinar (tela 01) |
| `lib/features/plans/presentation/widgets/plan_lock_pill.dart` | Selo com cadeado e o plano que libera |
| `lib/features/reports/presentation/widgets/locked_report_card.dart` | Card de relatório bloqueado |
| `lib/features/assistant/` | Timão Agente: cliente da API, controller do chat, cota e preferência do + |
| `test/features/assistant/` | Cliente, casos de uso, controller, formulário em modo rascunho, preferência, chave Manual \| Timão e o sheet do + |
| `lib/features/plans/domain/entities/plan_comparison.dart` | Ganhos e perdas na troca de plano (usa `limitOf`) |
| `test/features/plans/catalog_snapshot.dart` | Retrato do `/plans` |
| `test/features/plans/domain/plan_gate_test.dart` | Matriz de travas e regras de leitura |
| `test/features/plans/presentation/controllers/plan_access_controller_test.dart` | Carga, falha e plano sugerido |
| `test/features/plans/presentation/plan_access_test.dart` | Convite, limite e selo (widgets) |
