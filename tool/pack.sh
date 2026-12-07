#!/usr/bin/env bash
# Упаковывает распакованные исходники (папка с main.dart, core.dart, smc/, smc_indicators/...) обратно в app.zip.
# Использование: tool/pack.sh SRC_DIR
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$(cd "$1" && pwd)"
rm -f "$REPO/app.zip"
(cd "$SRC" && zip -q -r -X "$REPO/app.zip" main.dart core.dart signal_notifier.dart patch_android.py $(ls *.dart | grep -vE '^(main|core|signal_notifier)\.dart$' || true) smc smc_indicators)
unzip -l "$REPO/app.zip" | tail -1
