#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")/.."

env LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 flutter build ios --simulator --debug

echo ""
echo "Build iOS simulador generada en:"
echo "build/ios/iphonesimulator/Runner.app"
