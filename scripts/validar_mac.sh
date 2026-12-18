#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if ! command -v xcodebuild >/dev/null; then
  echo "Esta comprobación requiere una Mac con Xcode instalado." >&2
  exit 1
fi
python3 scripts/verificar_proyecto.py
python3 scripts/verificar_vistas.py
xcodebuild -project Tempo.xcodeproj -scheme Tempo -resolvePackageDependencies
xcodebuild -project Tempo.xcodeproj -scheme Tempo -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
if [[ $# -gt 0 ]]; then
  xcodebuild -project Tempo.xcodeproj -scheme Tempo -destination "$1" CODE_SIGNING_ALLOWED=NO test
else
  echo "Build finalizado. Para XCTest: ./scripts/validar_mac.sh 'platform=iOS Simulator,name=iPhone 17 Pro'"
fi
