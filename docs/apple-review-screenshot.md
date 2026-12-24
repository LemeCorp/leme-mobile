# Captura de tela para revisão das assinaturas (App Store Connect)

A Apple pede, em cada assinatura (Leme Plus e Leme Pro), um print da tela de
compra no iPhone. Isso fica automatizado em um comando:

```bash
export APPSTORE_KEY_ID=...        # mesma chave da pipeline
export APPSTORE_ISSUER_ID=...
export APPSTORE_KEY_PATH=/caminho/AuthKey_XXXX.p8   # ou APPSTORE_KEY_BASE64
scripts/apple_review_screenshot.sh
```

O que ele faz:

1. Liga um simulador de iPhone (ou usa o que já estiver ligado; escolha outro
   com `SIM_UDID=...`), com a barra de status limpa (9:41, bateria cheia).
2. Abre a tela real de planos em modo Apple
   (`integration_test/apple_review_screenshot_test.dart`), com o catálogo e os
   preços da App Store (R$ 5,90 e R$ 9,90). Não precisa de login nem de servidor.
3. Tira um print com o card do Plus e outro com o card do Pro em
   `build/apple_review/`.
4. Envia cada print para a sua assinatura, trocando o que já estava lá, e
   mostra o status final (o esperado é `READY_TO_SUBMIT`).

Só os prints, sem enviar: `scripts/apple_review_screenshot.sh --no-upload`.

Mudou preço ou Product ID? Passe `PLUS_PRICE`, `PRO_PRICE`, `PLUS_PRODUCT_ID`
ou `PRO_PRODUCT_ID` (padrões no topo do script). Mudou plano ou feature no ADM?
Atualize `test/features/plans/catalog_snapshot.dart`.
