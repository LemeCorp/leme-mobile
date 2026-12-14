# Pipeline do iOS

O `.github/workflows/pipeline.yml` publica o iPhone junto com o Android:

| Branch | Android | iOS |
|---|---|---|
| `development` | Play Store, faixa `alpha` | TestFlight |
| `production` | Play Store, produção | TestFlight, ou revisão da App Store se `IOS_SUBMIT_FOR_REVIEW=true` |

Enquanto as 5 variáveis abaixo não existirem no environment, o job do iOS é pulado e o Android segue normal.

## Cadastro (uma vez só)

### 1. App no App Store Connect

Em [App Store Connect](https://appstoreconnect.apple.com) > Apps, confira se existe um app com o bundle ID `com.chicoski.leme`. Se não existir, crie.

### 2. Chave da API

Usuários e Acesso > Integrações > App Store Connect API > Chaves da equipe > **+**

- Acesso: **App Manager**
- Baixe o arquivo `.p8` (só dá para baixar uma vez)
- Anote o **Key ID** e o **Issuer ID**

Não é a mesma chave `.p8` do push (APNs).

### 3. Certificado de distribuição

1. Xcode > Settings > Accounts > sua equipe > Manage Certificates > **+** > **Apple Distribution**
2. App Acesso às Chaves > Meus Certificados > `Apple Distribution: ...` > botão direito > Exportar > formato `.p12`, com uma senha

### 4. Variáveis no GitHub

No terminal, na pasta do projeto, ajuste as 4 primeiras linhas e cole o bloco inteiro:

```bash
P8=~/Downloads/AuthKey_XXXXXXXXXX.p8
P12=~/Desktop/distribuicao.p12
KEY_ID=XXXXXXXXXX
ISSUER_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
read -s "P12_PASSWORD?Senha do .p12: "; echo

for env in development production; do
  printf %s "$KEY_ID"       | gh variable set APPSTORE_KEY_ID --env $env
  printf %s "$ISSUER_ID"    | gh variable set APPSTORE_ISSUER_ID --env $env
  base64 -i "$P8"           | gh variable set APPSTORE_KEY_BASE64 --env $env
  base64 -i "$P12"          | gh variable set IOS_DIST_CERT_BASE64 --env $env
  printf %s "$P12_PASSWORD" | gh variable set IOS_DIST_CERT_PASSWORD --env $env
done
```

O bloco é para o `zsh` (terminal padrão do Mac). São variáveis, como as do Android, então os valores aparecem nos registros do build para quem tem acesso ao repositório.

### 5. Quem testa

Em App Store Connect > TestFlight > Teste interno, crie um grupo com distribuição automática e adicione seu e-mail.

## Publicar na App Store

- A **primeira versão** é enviada à mão no App Store Connect (textos, fotos das telas, privacidade).
- Depois de aprovada, para a `production` enviar sozinha para revisão:

  ```bash
  gh variable set IOS_SUBMIT_FOR_REVIEW --env production --body true
  ```

- Cada versão nova na App Store precisa de um número maior em `version:` no `pubspec.yaml` (ex.: `1.0.1`). O número do build o pipeline preenche sozinho.

## Custo

O plano gratuito do GitHub inclui US$ 12 por mês. O minuto de Mac custa US$ 0,062 (cerca de 193 minutos por mês), e o mesmo saldo paga os builds do Android. Sem forma de pagamento cadastrada, os builds param quando o saldo acaba.
