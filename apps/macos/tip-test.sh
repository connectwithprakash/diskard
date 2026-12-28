#!/bin/bash
set -euo pipefail
[[ "${RUNNER_ENVIRONMENT:-}" == github-hosted && "${RUNNER_OS:-}" == macOS ]] || exit 2
cd "$(dirname "$0")/TipTests"
command -v xcodegen || brew install xcodegen
xcodegen generate
xcodebuild -scheme TipHost -destination 'platform=macOS' -derivedDataPath "$RUNNER_TEMP/tip-derived" test
