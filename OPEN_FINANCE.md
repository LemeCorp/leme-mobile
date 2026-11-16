# Open Finance no Leme

Como o Leme lê as contas do usuário no Pluggy e transforma os gastos do mês
em despesas, com foco na fatura do cartão de crédito, que precisa sair igual
à fatura atual do app do banco.

> Código em `lib/features/open_finance/`. A importação das despesas termina
> na API do Leme (`leme-web-service`), em `POST /users/{userId}/expenses/import`.

---

## 1. Visão geral

```
 Login (Client ID + Secret)          Bancos vinculados (IDs de item)
            │                                   │
            ▼                                   ▼
   POST /auth → apiKey (2 h)  ───►  GET /items/{id}, GET /accounts
                                                │
                     Sincronização ligada por conta (toggle na tela da conta)
                                                │
              ┌─────────────────────────────────┴──────────────────────┐
              ▼                                                        ▼
      Conta corrente                                          Cartão de crédito
  saídas do ciclo do usuário                     fatura do mês, como o banco monta
  (GET /v2/transactions)                (GET /bills + GET /v2/transactions)
              │                                                        │
              └────────────► regras de despesa (o que entra, valor, ◄──┘
                              categoria, forma de pagamento, cartão)
                                                │
                                                ▼
                       POST /users/{userId}/expenses/import (lotes de 50)
                         a API não importa a mesma transação duas vezes
                                                │
                                                ▼
                                 "Gastos do mês" na Home
```

A sincronização roda:

- ao ligar a sincronização de uma conta (tela da conta → "Sincronizar gastos
  do mês");
- no botão "Sincronizar agora" da mesma tela;
- sozinha, ao abrir ou voltar para a Home, no máximo a cada 15 minutos
  (`OpenFinanceAutoSync`). Erros ficam calados; quando algo entra, a Home
  recarrega e avisa.

---

## 2. Onde está cada coisa

| Camada | Arquivo | Papel |
|---|---|---|
| Dados | `data/datasources/open_finance_remote_datasource.dart` | Chamadas ao Pluggy (`api.pluggy.ai`) |
| Dados | `data/datasources/open_finance_local_datasource.dart` | Login, token, IDs dos bancos e configurações de sincronização no armazenamento seguro |
| Dados | `data/models/*` | JSON do Pluggy → entidades (transação, conta, fatura, item, categoria) |
| Dados | `data/repositories/open_finance_repository_impl.dart` | Sessão (renova o token), cache de categorias, erros |
| Domínio | `domain/usecases/sync_open_finance_expenses_usecase.dart` | A sincronização: busca, regras, cartões, importação |
| Domínio | `domain/usecases/get_open_finance_statement_usecase.dart` | A fatura destrinchada da tela da conta |
| Domínio | `domain/services/open_finance_card_cycle_loader.dart` | Carrega a fatura do cartão: período, busca, conferência |
| Domínio | `domain/services/open_finance_card_cycle.dart` | Períodos das faturas, quais itens são de cada fatura, data no Leme |
| Domínio | `domain/services/open_finance_expense_rules.dart` | O que vira despesa, tipo de cada item, total da fatura, pagamentos |
| Domínio | `domain/services/open_finance_sync_window.dart` | Período da conta corrente e do cartão quando não há histórico de faturas |
| Domínio | `domain/services/open_finance_statement_diagnostics.dart` | Diagnóstico em JSON e a fatura em CSV (formato do Nubank) |
| Tela | `presentation/widgets/open_finance_sync_settings.dart` | Liga/desliga a sincronização, "Sincronizar agora", avisos |
| Tela | `presentation/widgets/open_finance_bill_items.dart` | "Itens da fatura do mês": itens, totais, diagnóstico |
| Tela | `presentation/controllers/open_finance_auto_sync.dart` | Sincronização automática da Home |

---

## 3. Conexão com o Pluggy

### Login e sessão

- O usuário informa o **Client ID** e o **Client Secret** da aplicação no
  Pluggy (`OpenFinanceLoginPage`).
- `POST /auth` devolve um `apiKey` que vale 2 horas. O login e o token ficam
  no armazenamento seguro do aparelho (Keychain/Keystore). Quando o token
  vence, o repositório pede outro sozinho com as credenciais guardadas.
- Se o Pluggy recusar as credenciais, as operações falham com
  `OPEN_FINANCE_SESSION_EXPIRED` e a tela volta para o login.
- O logout do app apaga o cache do Open Finance.

### Bancos vinculados

O Pluggy não lista os itens (bancos) de contas Meu Pluggy. Por isso o
usuário adiciona o **ID do item** à mão (`AddOpenFinanceAccountSheet`), e os
IDs ficam guardados no aparelho **por Client ID**. Com outro Client ID, a
lista de bancos é outra.

### Endpoints usados

| Endpoint | Para quê |
|---|---|
| `POST /auth` | Trocar Client ID/Secret por `apiKey` |
| `GET /items/{itemId}` | Dados do banco vinculado |
| `GET /accounts?itemId=` | Contas do banco. `BANK/CHECKING_ACCOUNT` → conta corrente; `SAVINGS_ACCOUNT` → poupança; `CREDIT` → cartão |
| `GET /v2/transactions?accountId=&dateFrom=&dateTo=` | Transações, de 500 em 500 pelo cursor `after` (até 20 páginas). **Filtra pela `date` da transação** |
| `GET /bills?accountId=` | Faturas fechadas do cartão: vencimento, fechamento (`billClosingDate`), total oficial, encargos |
| `GET /categories` | Categorias (com nome em português); ficam em cache no repositório |

Só a conta corrente e o cartão sincronizam gastos
(`OpenFinanceExpenseRules.canSync`).

---

## 4. A sincronização, passo a passo

`SyncOpenFinanceExpensesUseCase.execute()`:

1. Lê as configurações de sincronização guardadas e fica só com as contas
   ligadas (ou só a conta pedida).
2. Busca os bancos vinculados e as categorias do Pluggy.
3. Para cada conta ligada:
   - **conta corrente** → transações do ciclo do usuário (seção 5);
   - **cartão** → itens da fatura do mês e das que fecharam desde a última
     sincronização, até 3 por vez (seção 6).
4. Aplica as regras de despesa (`OpenFinanceExpenseRules.expensesFrom`).
5. No cartão, liga cada compra a um cartão do Leme pelo final do número
   (seção 6.8), cadastrando o cartão se ele ainda não existir.
6. Importa na API do Leme (seção 7).
7. Guarda na conta: quando sincronizou, quantas despesas mudaram, o período
   buscado e os cartões do Leme ligados.

O resultado (`OpenFinanceAccountSync`) traz:

- `synced`: quantos gastos do período foram enviados (novos ou que já
  estavam lá);
- `imported`: quantos foram criados ou corrigidos nesta rodada;
- `found`: quantas transações do Pluggy caíram no período.

O aviso na tela fica assim: "41 gastos sincronizados · 3 novos ou
atualizados".

---

## 5. Conta corrente

**Período** (`OpenFinanceSyncWindow.of`): do "Fechamento" das configurações
financeiras do usuário até o seguinte (com fechamento 5: de 05/11 a 05/12).
Sem fechamento configurado, vale o mês do calendário. Se a última
sincronização foi antes do período, a busca recua até ela (no máximo um
ciclo), para não perder a virada com o app fechado.

**Vira despesa:** toda saída (valor negativo), menos:

- **tarifas e encargos**: operações `TARIFA`, `PACOTE_TARIFA_SERVICOS`,
  `TARIFA_SERVICOS_AVULSOS` e `ENCARGOS_JUROS_CHEQUE_ESPECIAL`; categoria
  "Bank fees"; descrição com tarifa, anuidade, IOF, juros, encargos, cesta
  de serviços ou pacote de serviços;
- **investimentos**: operações `RESGATE_APLIC_FINANCEIRA` e
  `RENDIMENTO_APLIC_FINANCEIRA`; categoria "Investments" ou as de baixo
  (Fixed income, Variable income…); descrição
  com aplicação, investimento, RDB, CDB, LCI, LCA, Tesouro Direto,
  caixinha, dinheiro guardado, cofrinho ou poupança;
- **pagamento de fatura**: operação `PAGAMENTO_FATURA`, categoria
  "Credit card payment" ou descrição com "fatura";
- **transferência para o mesmo CPF/CNPJ** e "transferência entre contas".

"Taxa" e "multa" **não** contam como tarifa na conta corrente, porque podem
ser gastos de verdade (taxa de condomínio, multa de trânsito).

**Forma de pagamento:** Pix, boleto, cartão de débito, transferência
(TED/DOC/mesma instituição) ou "outros", pela operação.

---

## 6. Cartão de crédito: a fatura do mês

A regra de ouro: **a soma das despesas do cartão no mês é a fatura atual do
app do banco**, sem as tarifas. Os exemplos abaixo usam uma fatura real do
Nubank (vence 04/12/2026), conferida item a item contra o CSV que o app do
banco exporta.

### 6.1 O período da fatura

**Com histórico de faturas** (`OpenFinanceCardCycle.periodsFromBills`),
que é o caminho normal:

- O `GET /bills` traz as faturas fechadas com a data de fechamento real
  (`billClosingDate`). No Nubank, a fatura fecha **7 dias antes do
  vencimento nominal (dia 4)**, então o dia muda de mês a mês: fechou 28/10
  (vence 04/11), fecha 27/11 (vence 04/12), fechou 25/02 (vence 04/03).
- As faturas que ainda não fecharam seguem o padrão do histórico: o dia de
  vencimento mais comum e quantos dias antes dele a fatura fecha.
- Cada fatura vai **do fechamento da anterior até a véspera do dela**. O
  que é lançado no dia do fechamento já é da seguinte: as parcelas lançadas
  em 28/10 são da fatura que vence 04/12.
- A **fatura do mês** é a que fecha no mês de hoje. Em 15/11, é a de 28/10
  a 26/11 (fecha 27/11, vence 04/12).
- Cada período leva o **mês do vencimento** ("2026-12"), que identifica os
  itens dele (seção 6.3).

**Sem histórico** (nenhuma fatura com data de fechamento), o período sai
de um dia de fechamento (`OpenFinanceSyncWindow.card`). A fatura vai do dia
seguinte ao fechamento anterior até o dia do fechamento. O dia vem, nesta
ordem:

1. `balanceCloseDate` da conta;
2. vencimento da conta (`balanceDueDate`) menos 7 dias;
3. vencimento da fatura mais recente menos 7 dias;
4. "Fechamento" do usuário;
5. sem nada disso, o mês do calendário.

### 6.2 A busca

- **Busca curta:** do dia do fechamento anterior ao dia do fechamento desta
  fatura. Para a fatura de 28/10 a 26/11, isso é **27/10 a 27/11**. O dia a
  mais no começo pega compras feitas na véspera e lançadas no dia seguinte:
  uma compra de 27/10 à noite aparece lançada em 28/10.
- **Busca longa:** recua 24 meses (`lookbackMonths`). Só acontece quando a
  curta não basta (seção 6.5). Ela existe para bancos que datam as parcelas
  no dia da compra, meses antes da fatura em que são cobradas, e para Pix
  no Crédito lançados semanas depois (seção 9).

Na fatura real usada de exemplo, a busca curta trouxe 52 transações (uma
requisição); a versão antiga buscava 811.

### 6.3 Quais itens são da fatura

`OpenFinanceCardCycle.inPeriod`:

1. **Pelo mês da fatura que o Pluggy põe em cada item**
   (`creditCardMetadata.billForecastDate`, ex. "2026-12"). Essa é a fonte
   da verdade: a parcela "RCA 10/10", datada em 28/11, vem marcada
   "2027-01" e fica para a próxima fatura.
2. Sem essa marca, **pela data de lançamento** (`billPostDate`) dentro do
   período; sem ela, pela `date`.

Na busca longa sem total oficial e sem o mês da fatura nos itens, entra a
seleção antiga (`OpenFinanceCardCycle.select`), que usa como âncoras as
compras com data na fatura. Pagamentos e estornos **não** são âncoras: o
pagamento é da fatura anterior, e o `billId` dele tiraria desta as parcelas
dela.

### 6.4 O total da fatura atual

É a estratégia do próprio banco:

```
fatura atual = soma de todos os itens da fatura (com sinal)
             − o pagamento que quitou a fatura anterior
```

Exemplo (fatura que vence 04/12):

| | Valor |
|---|---|
| Soma de todos os lançamentos do período | −1.762,52 |
| Pagamento da fatura anterior (devolvido) | +7.169,71 |
| **Fatura atual** | **5.407,19** |

**Pagamentos** (`OpenFinanceExpenseRules.earlyPayments`):

- Os pagamentos do período quitam primeiro a fatura anterior. O total dela
  vem do `GET /bills` (7.169,7065). Sem a fatura anterior no Pluggy, vale o
  maior pagamento do período.
- O que passa do total da anterior é **pagamento antecipado** e abate desta
  fatura, como o banco mostra. No exemplo, os pagamentos de 7.169,71, 95 e
  150 quitam a anterior com o primeiro; 95 e 150 abatem desta.
- Pagamentos do mesmo dia são aplicados do maior para o menor.

### 6.5 A conferência

| Fatura | Conferida com | Se não bater |
|---|---|---|
| Já fechada (está no `/bills`) | Total oficial, com ou sem os encargos (`financeCharges`) | Busca longa; fica a leitura que bate ou a mais perto do total |
| Aberta (ainda não está no `/bills`) | Não há total oficial | A busca curta basta se uma parcela desta fatura (pelo mês dela) veio na busca: o banco data as parcelas na fatura em que as cobra. Senão, busca longa |

- **Folga: R$ 0,10.** O banco pode diferir em centavos da soma dos próprios
  itens. No exemplo, o CSV soma 5.407,19 e o app do Nubank mostra 5.407,21.
- **O `balance` do cartão não é usado na conferência.** No Pluggy, ele é o
  **limite usado** (R$ 9.901,19 no exemplo), não a fatura atual.

Validação com dados reais: cinco faturas fechadas do Nubank, montadas pelo
app, bateram com o total oficial do Pluggy no centavo (7.169,72 / 7.169,7065;
6.584,51 / 6.584,5029; 6.505,29; 5.568,83; 6.458,86).

### 6.6 O que cada item é e o que vira despesa

`OpenFinanceExpenseRules.cardItemKind` classifica pelo tipo da operação,
pela descrição e pela categoria. Sem pista, decide pelo sinal: do lado das
compras é compra; do outro, crédito. O sinal das compras é o da maioria
(`cardPurchaseSign`), porque nem todo conector segue a documentação.

| Tipo | Como é reconhecido | Na fatura atual | Nos gastos do mês |
|---|---|---|---|
| Compra | O resto do lado das compras. No Open Finance, `operationType` `PAGAMENTO` é compra; Pix no Crédito vem como `OPERACOES_CREDITO_CONTRATADAS_CARTAO` | Soma | **Soma** |
| Estorno / cashback | `ESTORNO`, `CASHBACK`, ou "estorno", "cashback", "reembolso" na descrição | Abate | **Abate** (despesa negativa) |
| Crédito sem pista | Do lado dos créditos, sem tipo nem descrição conhecidos | Abate | Fica de fora (pode ser um pagamento com outra descrição) |
| Pagamento antecipado | Pagamento que passa da fatura anterior (seção 6.4) | Abate | **Abate** (despesa negativa) |
| Pagamento da fatura anterior | `PAGAMENTO_FATURA` ou "pagamento recebido/de fatura"; crédito com `PAGAMENTO` | Fica de fora | Fica de fora |
| Tarifa e encargo | `TARIFA` e similares; categoria de tarifa; descrição com tarifa, anuidade, IOF, juros, encargos, taxa, multa | Soma | Fica de fora |
| Tarifa devolvida | Crédito com descrição de tarifa ("IOF de volta", "Estorno de anuidade") | Abate | Fica de fora |

- **No cartão não há investimento.** O Pluggy às vezes classifica uma
  parcela como "Fixed income". Ela entra como compra, na categoria
  "Outros", e nunca em "Investimentos".
- IOF e "IOF de volta" se anulam no Nubank Ultravioleta. Por isso, mesmo
  sem as tarifas, os gastos do mês batem com a fatura nesse caso.

Cada despesa leva:

- **descrição** com a parcela ("MAGALU (2/10)"), sem repetir quando o banco
  já escreve "4/5";
- **valor em reais**, já convertido nas compras internacionais
  (`amountInAccountCurrency`);
- **categoria do Leme** pela do Pluggy (`lemeCategory`), mais o nome da
  categoria do Pluggy em português;
- **forma de pagamento** `CREDIT_CARD` e **parcelas = 1**: cada parcela do
  Pluggy já é a transação do mês.

### 6.7 A data no Leme

A lista do Leme é por mês, e a fatura inteira tem que cair no mês em que
fecha (`OpenFinanceCardCycle.chargeDate`):

- o item fica com a **data de lançamento** (é a data que o app do banco
  mostra) quando ela está no mês do fechamento;
- os outros (compras do fim do mês anterior, parcelas lançadas no primeiro
  dia da fatura) entram no **dia 1** desse mês.

### 6.8 Cartões no Leme

Cada compra vai para o cartão em que foi feita, pelo final do número
(`creditCardMetadata.cardNumber`). O cartão do Leme com o mesmo final é
usado, preferindo um ativo. Se não houver, ele é cadastrado
(`OpenFinanceExpenseRules.cardFor`) com:

- emissora, bandeira, titular, dias de fechamento e vencimento, limite, e a
  cor do Leme mais perto da cor do banco;
- no caso de cartões virtuais e adicionais: "virtual" no nome e limite zero,
  porque dividem o limite do cartão da conta.

---

## 7. Importação na API do Leme

`ExpenseRemoteDataSource.importExpenses` →
`POST /users/{userId}/expenses/import`.

- **Lotes:** 50 despesas por chamada, com 60 s de prazo. A API aceita até
  500 por chamada.
- **Sem duplicar:** cada transação do Pluggy é marcada na tabela
  `ImportedTransaction` (usuário + `externalId`). A mesma transação nunca
  vira duas despesas, **nem depois de a despesa ser excluída**: o que o
  usuário apagar não volta.
- **Correção:** para transações já importadas, a API atualiza **data e
  descrição** quando mudam (por exemplo, quando a regra de qual fatura o
  item pertence muda). O **valor** não é atualizado.
- **Valor negativo** é aceito: estornos e pagamentos antecipados entram
  negativos e abatem a soma do mês. Na Home, aparecem como "+ R$" em verde
  e não abrem o formulário de edição (só podem ser excluídos).
- **Fuso:** a API grava a data só com o dia (`2026-11-01` vira meia-noite
  UTC) e filtra o mês com `new Date(ano, mês, dia)`. Por isso o processo da
  API roda em **UTC** (`process.env.TZ = 'UTC'` no `server.ts`). Fora de
  UTC, tudo o que cai no dia 1 aparece no mês anterior.

A Home ("Gastos do mês") lista **todas** as despesas do mês, sem limite. Embaixo do total
aparece "N sincronizados do Open Finance · R$ X".

---

## 8. Tela "Itens da fatura do mês" e diagnóstico

Na tela de uma conta de cartão (`OpenFinanceBillItemsSection`), a fatura é
montada pelas mesmas regras da sincronização
(`GetOpenFinanceStatementUseCase`):

- cada item com a data, o cartão (físico ou virtual), o tipo e o valor com
  o sinal do banco;
- os totais: compras, tarifas e encargos, estornos e créditos, pagamentos
  antecipados e **Fatura atual (soma dos itens)**;
- quanto vai para os gastos do mês, quando difere da fatura (por causa das
  tarifas);
- o pagamento da fatura anterior, que fica fora do total;
- a diferença para o total que o banco informa, quando há.

Diagnóstico, no fim da seção:

- **Copiar transações para diagnóstico**: JSON com o período, o que foi
  buscado, os totais e as parcelas cruas do Pluggy.
- **Copiar fatura em CSV**: a fatura montada pelo app no mesmo formato do
  CSV que o app do Nubank exporta (`date,title,amount`, com "1.186,29" e
  "- 7.169,71"). Serve para comparar linha a linha com a exportação do
  banco.

---

## 9. O que os dados reais do Pluggy ensinaram (Nubank via Meu Pluggy)

| Campo | O que parece | O que é |
|---|---|---|
| `account.balance` (cartão) | Fatura atual | Limite usado (inclui parcelas futuras) |
| `creditData.balanceDueDate` | Vencimento da fatura atual | Vencimento da fatura **anterior** (04/11 em 15/11) |
| `creditData.balanceCloseDate` | Fechamento | Vem nulo |
| `bills[].billClosingDate` | — | Fechamento real; o dia muda de mês a mês (vencimento nominal − 7) |
| `creditCardMetadata.billForecastDate` | — | Mês do vencimento da fatura do item, em **todas** as transações |
| `creditCardMetadata.billPostDate` | — | Dia do lançamento: é a data do CSV do banco |
| `date` | Dia da compra | Data e hora em UTC; uma compra de 27/10 à noite pode ser lançada em 28/10 |
| Parcelas | — | Datadas no primeiro dia da fatura em que são cobradas |
| Pix no Crédito | — | `OPERACOES_CREDITO_CONTRATADAS_CARTAO`; a `date` é a do Pix, e o lançamento pode vir semanas depois |
| `category` | — | Pode errar: uma parcela de compra veio como "Fixed income" |
| Valores | — | Às vezes 1 centavo acima do CSV do banco (Pix no Crédito) |
| Atualização | — | O item no Meu Pluggy pode estar horas atrás do app do banco: uma parcela de 14/11 ainda não tinha chegado |

---

## 10. Limitações conhecidas

- **Pix no Crédito lançado atrasado na fatura aberta.** Se a data do Pix
  for anterior à busca curta e a fatura ainda não fechou, o item só entra
  depois do fechamento, quando o total oficial acusa a falta e a busca
  longa o encontra.
- **Tarifas.** Elas ficam fora dos gastos do mês. Numa fatura com IOF sem
  devolução, anuidade ou juros, a soma dos gastos fica abaixo da fatura por
  esse valor; a tela da fatura mostra a diferença.
- **"Fatura atual" no detalhe da conta.** O destaque da conta e a
  comparação da tela da fatura (quando a fatura ainda não fechou) usam o
  `balance`, que no Nubank é o limite usado, não a fatura.
- **O que foi importado antes continua.** Despesas que versões antigas das
  regras importaram (tarifas, por exemplo) só saem se o usuário excluir. O
  valor de uma despesa já importada não é corrigido. Parcelas importadas no
  mês errado mudam de mês quando a sincronização seguinte as reenvia.
- **Excluir é para sempre.** Uma despesa do Open Finance excluída não volta
  em nenhuma sincronização.
- **Defasagem do Pluggy.** O Leme mostra o que o Pluggy tem. Se o item não
  foi atualizado, faltam os lançamentos mais recentes.

---

## 11. Testes

Ficam em `test/features/open_finance/`.

| Arquivo | Cobre |
|---|---|
| `domain/open_finance_card_cycle_test.dart` | Períodos pelo histórico (padrão do Nubank), itens pelo mês da fatura e pelo lançamento, seleção, data no Leme |
| `domain/open_finance_expense_rules_test.dart` | O que vira despesa no cartão e na conta corrente, tarifas, investimentos, estornos, categorias, cartões |
| `domain/nubank_bill_reconciliation_test.dart` | De-para do CSV do Nubank: tipos, pagamentos antecipados, fatura atual e gastos do mês = 5.407,19 |
| `domain/sync_open_finance_expenses_usecase_test.dart` | A sincronização de ponta a ponta, inclusive a fatura real do Nubank com os campos que o Pluggy manda |
| `domain/get_open_finance_statement_usecase_test.dart` | A fatura destrinchada da tela |
| `domain/open_finance_statement_diagnostics_test.dart` | JSON de diagnóstico e CSV no formato do Nubank |
| `nubank_bill_fixture.dart` | Os 53 lançamentos do CSV da fatura de 04/12, no formato do Pluggy (nomes trocados) |

```bash
flutter test test/features/open_finance
```

Para conferir com uma fatura real:

1. Exporte o CSV da fatura no app do banco.
2. Na tela da conta de cartão, use **Copiar fatura em CSV**.
3. Compare os dois arquivos linha a linha. A linha que sobra ou falta
   explica a diferença.
