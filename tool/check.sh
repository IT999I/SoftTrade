#!/usr/bin/env bash
# Проверка app.zip: распаковывает его в Flutter-проект (как workflow), запускает анализатор и тесты.
# Использование: tool/check.sh [WORK_DIR]   (нужен flutter в PATH)
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
W="${1:-${CHECK_WORK_DIR:-/tmp/crypto_signals_check}}"

if [ ! -f "$W/pubspec.yaml" ]; then
  flutter create --platforms=android --org com.example --project-name crypto_signals "$W" >/dev/null
  (cd "$W" && flutter pub add http web_socket_channel shared_preferences flutter_local_notifications:^19.0.0 >/dev/null)
fi

rm -rf "$W/lib" "$W/test"
mkdir -p "$W/lib"
unzip -o -q "$REPO/app.zip" -d "$W/lib"
cp -r "$REPO/test" "$W/test"

cd "$W"
flutter analyze lib test > analyze.log 2>&1 || true
if grep -q "error •" analyze.log; then
  grep "error •" analyze.log
  echo "ANALYZE: errors found"
  exit 1
fi
echo "ANALYZE: no errors ($(grep -cE '(warning|info) •' analyze.log || true) warnings/infos)"
flutter test
