# Open Finance no Leme (app)

O app **não fala com o Pluggy**. Tudo passa pela API do Leme:
**Mobile → API → Pluggy**. A API guarda o login do Pluggy, os bancos
vinculados e a sincronização de cada conta, aplica as regras de despesa,
monta a fatura do cartão e importa os gastos. O app chama as rotas
`/users/{userId}/open-finance/...` e mostra o que elas devolvem.

> A documentação completa (regras de despesa, fatura do cartão, conferência
> com o banco, o que os dados reais do Pluggy ensinaram) fica na API:
> [`leme-web-service/feature/OPEN_FINANCE.md`](../leme-web-service/feature/OPEN_FINANCE.md).

---

## Onde está cada coisa

Código em `lib/features/open_finance/`.

| Camada | Arquivo | Papel |
|---|---|---|
| Dados | `data/datasources/open_finance_remote_datasource.dart` | Chamadas às rotas do Open Finance da API do Leme (mesmo `Dio` do app: token do usuário e `X-API-Key`) |
| Dados | `data/models/*` | Respostas da API → entidades (banco, conta, sessão, configuração, resultado da sincronização, fatura) |
| Dados | `data/repositories/open_finance_repository_impl.dart` | Erros da API (`message` e `code`) → `ApiFailure` |
| Domínio | `domain/usecases/*` | Um caso de uso por operação; a sincronização e a fatura só chamam a API |
| Tela | `presentation/pages/open_finance_login_page.dart` | Client ID e Client Secret |
| Tela | `presentation/pages/open_finance_accounts_page.dart` | Bancos vinculados; adicionar pelo ID do item |
| Tela | `presentation/widgets/open_finance_sync_settings.dart` | Liga/desliga a sincronização, "Sincronizar agora", avisos |
| Tela | `presentation/widgets/open_finance_bill_items.dart` | "Itens da fatura do mês": itens, totais, diagnóstico |
| Tela | `presentation/controllers/open_finance_auto_sync.dart` | Sincronização automática da Home, no máximo a cada 15 minutos |

## Rotas usadas

| Rota | Tela |
|---|---|
| `POST /users/{userId}/open-finance/session` | Entrar / editar login |
| `GET /users/{userId}/open-finance/session` | Entrada do Open Finance: com login guardado, pula o login |
| `GET /users/{userId}/open-finance/banks` | Lista de bancos |
| `POST /users/{userId}/open-finance/banks` | Adicionar banco (`{ itemId }`) |
| `DELETE /users/{userId}/open-finance/banks/{itemId}` | Remover banco |
| `GET`/`PUT /users/{userId}/open-finance/accounts/{accountId}/sync-settings` | Configurações da conta |
| `GET /users/{userId}/open-finance/accounts/{accountId}/statement` | Itens da fatura do mês |
| `POST /users/{userId}/open-finance/sync` | Sincronizar (conta ou todas) |

A fatura e a sincronização têm prazo de 3 minutos: a API pode buscar 24
meses de transações no Pluggy. Login e bancos, 60 segundos.

## Sessão

- O login fica na API, por usuário: vale em qualquer aparelho e não sai no
  logout do app.
- O Client Secret não volta para o app. Ao editar o login, o Client ID vem
  preenchido e o Client Secret é informado de novo.
- Quando o Pluggy recusa o login, a API responde com
  `code: OPEN_FINANCE_SESSION_EXPIRED` (HTTP 403) e a tela volta para o
  login.

## Push de gastos novos

Quando o Pluggy avisa a API que chegaram transações novas, ela sincroniza a
conta e manda um push ("Novo gasto no Open Finance · IFOOD · R$ 42,90").

- `lib/features/push_notifications/`: depois do login (ao abrir a Home), o
  app pede a permissão, registra no Firebase Cloud Messaging e manda o
  Firebase Installation ID para `POST /users/{userId}/devices`. Ao sair do
  app, o aparelho sai da API.
- Com o app aberto, o push recarrega os gastos da Home e o contador de
  notificações; com ele fechado, o sistema mostra o push.
- A configuração do Firebase vem do `.env`: `FIREBASE_PROJECT_ID`,
  `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_API_KEY_ANDROID`,
  `FIREBASE_APP_ID_ANDROID`, `FIREBASE_API_KEY_IOS`, `FIREBASE_APP_ID_IOS` e
  `FIREBASE_IOS_BUNDLE_ID`. Sem elas, o app funciona igual, só sem push.
- O registro por FID precisa ser ligado no nativo, senão o `register()` falha:
  `firebase_messaging_installation_id_enabled` no `AndroidManifest.xml` e
  `FirebaseMessagingInstallationIdEnabled` no `Info.plist`.
- No iOS: capability **Push Notifications** (`ios/Runner/Runner.entitlements`)
  e a chave de APNs (.p8) no Firebase.

## Testes

```bash
flutter test test/features/open_finance test/features/push_notifications
```

As regras de despesa, a fatura do cartão e a sincronização são testadas na
API (`npm test` no `leme-web-service`).
