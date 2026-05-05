#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")/.."

FREE_GB=$(df -g . | awk 'NR==2 {print $4}')

if [[ "${FREE_GB}" -lt 8 ]]; then
  echo "Advertencia: hay menos de 8 GB libres. La build Android puede fallar por espacio."
fi

flutter build appbundle --release

echo ""
echo "AAB generada en:"
echo "build/app/outputs/bundle/release/app-release.aab"
