#!/bin/bash
set -euo pipefail

[ "$1" = --root ]
components=$(mktemp)
trap 'rm -f "$components"' EXIT

/usr/bin/pkgbuild --analyze --root "$2" "$components"
if grep -q BundleIsRelocatable "$components"; then
  plutil -replace 0.BundleIsRelocatable -bool NO "$components"
fi
/usr/bin/pkgbuild --component-plist "$components" "$@"
