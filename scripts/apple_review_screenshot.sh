#!/usr/bin/env bash
# Tira os prints da tela de planos no simulador do iPhone e envia como
# "Captura de tela para revisão" das assinaturas Leme Plus e Leme Pro.
#
#   scripts/apple_review_screenshot.sh             # prints + envio
#   scripts/apple_review_screenshot.sh --no-upload # só os prints
#
# Precisa de: Xcode com um simulador de iPhone, Flutter e Ruby.
# Para enviar, a chave da API da App Store Connect (mesmos nomes da pipeline):
#   APPSTORE_KEY_ID, APPSTORE_ISSUER_ID e APPSTORE_KEY_PATH (arquivo .p8)
#   ou APPSTORE_KEY_BASE64.
#
# Opcionais:
#   SIM_UDID          simulador a usar (padrão: o iPhone ligado, ou liga um)
#   FLUTTER           comando do Flutter (padrão: flutter)
#   PLUS_PRODUCT_ID   padrão onKminYao7zCt1     PLUS_PRICE  padrão 5,90
#   PRO_PRODUCT_ID    padrão 9wUzJikfCUw2N6     PRO_PRICE   padrão 9,90
#   OUT_DIR           pasta dos prints (padrão: build/apple_review)
set -euo pipefail

cd "$(dirname "$0")/.."

UPLOAD=1
[[ "${1:-}" == "--no-upload" ]] && UPLOAD=0

FLUTTER="${FLUTTER:-flutter}"
PLUS_PRODUCT_ID="${PLUS_PRODUCT_ID:-onKminYao7zCt1}"
PRO_PRODUCT_ID="${PRO_PRODUCT_ID:-9wUzJikfCUw2N6}"
PLUS_PRICE="${PLUS_PRICE:-5,90}"
PRO_PRICE="${PRO_PRICE:-9,90}"
OUT_DIR="${OUT_DIR:-build/apple_review}"
LOG="$OUT_DIR/flutter_test.log"

if [[ $UPLOAD == 1 ]]; then
  for var in APPSTORE_KEY_ID APPSTORE_ISSUER_ID; do
    [[ -n "${!var:-}" ]] || { echo "ERRO: defina $var (ou use --no-upload)"; exit 1; }
  done
  [[ -n "${APPSTORE_KEY_PATH:-}${APPSTORE_KEY_BASE64:-}" ]] ||
    { echo "ERRO: defina APPSTORE_KEY_PATH ou APPSTORE_KEY_BASE64 (ou use --no-upload)"; exit 1; }
fi

# 1. Simulador: o escolhido, o iPhone já ligado ou o primeiro iPhone disponível.
if [[ -z "${SIM_UDID:-}" ]]; then
  SIM_UDID=$(xcrun simctl list devices booted | grep -E 'iPhone' | head -1 | grep -oE '[0-9A-F-]{36}' || true)
fi
if [[ -z "${SIM_UDID:-}" ]]; then
  SIM_UDID=$(xcrun simctl list devices available | grep -E 'iPhone .*Pro Max|iPhone .*Pro' | head -1 | grep -oE '[0-9A-F-]{36}' || true)
fi
[[ -n "${SIM_UDID:-}" ]] || { echo "ERRO: nenhum simulador de iPhone encontrado"; exit 1; }
echo "Simulador: $(xcrun simctl list devices | grep "$SIM_UDID" | sed -E 's/^ +//')"
xcrun simctl boot "$SIM_UDID" 2>/dev/null || true
xcrun simctl bootstatus "$SIM_UDID" -b >/dev/null

# Barra de status limpa (9:41, bateria e sinal cheios), como a Apple usa.
xcrun simctl status_bar "$SIM_UDID" override --time "9:41" --batteryState charged \
  --batteryLevel 100 --cellularMode active --cellularBars 4 --wifiBars 3 \
  --dataNetwork wifi >/dev/null 2>&1 || true
xcrun simctl ui "$SIM_UDID" appearance dark >/dev/null 2>&1 || true

mkdir -p "$OUT_DIR"
rm -f "$OUT_DIR"/plus.png "$OUT_DIR"/pro.png "$LOG"

# 2. Abre a tela de planos no simulador (compila o app em modo de teste).
echo "Abrindo a tela de planos no simulador (a primeira vez leva alguns minutos)..."
"$FLUTTER" test integration_test/apple_review_screenshot_test.dart -d "$SIM_UDID" \
  --dart-define=PLUS_PRODUCT_ID="$PLUS_PRODUCT_ID" \
  --dart-define=PRO_PRODUCT_ID="$PRO_PRODUCT_ID" \
  --dart-define=PLUS_PRICE="$PLUS_PRICE" \
  --dart-define=PRO_PRICE="$PRO_PRICE" >"$LOG" 2>&1 &
TEST_PID=$!
trap 'kill $TEST_PID 2>/dev/null || true' EXIT

# 3. Um print por plano, quando o teste avisa que ele está na tela.
shoot() {
  local name=$1
  local waited=0
  until grep -q "LEME_SHOT_READY:$name" "$LOG" 2>/dev/null; do
    if ! kill -0 $TEST_PID 2>/dev/null; then
      echo "ERRO: o teste terminou antes do print '$name'. Veja $LOG"
      tail -30 "$LOG"
      exit 1
    fi
    sleep 1
    waited=$((waited + 1))
    if (( waited > 900 )); then echo "ERRO: tempo esgotado esperando '$name'"; exit 1; fi
  done
  sleep 1
  xcrun simctl io "$SIM_UDID" screenshot --type=png "$OUT_DIR/$name.png" >/dev/null 2>&1
  echo "Print: $OUT_DIR/$name.png"
}
shoot plus
shoot pro

if ! wait $TEST_PID; then
  echo "ERRO: o teste da tela de planos falhou. Veja $LOG"
  tail -30 "$LOG"
  exit 1
fi
trap - EXIT
xcrun simctl status_bar "$SIM_UDID" clear >/dev/null 2>&1 || true

# 4. Envio para a App Store Connect.
if [[ $UPLOAD == 1 ]]; then
  echo "Enviando para a App Store Connect..."
  ruby scripts/apple_review_screenshot_upload.rb \
    "$PLUS_PRODUCT_ID=$OUT_DIR/plus.png" \
    "$PRO_PRODUCT_ID=$OUT_DIR/pro.png"
fi
echo "Pronto."
