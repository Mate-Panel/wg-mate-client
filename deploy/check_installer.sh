#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"
mkdir -p check
pkg=$(ls build/Matelink-*-macos-universal.pkg)
app=/Applications/Matelink.app

save_logs() {
  sudo cp /var/log/Matelink/post-install.log check/ 2>/dev/null || true
  sudo launchctl print system/Matelink-service > check/service.txt 2>&1 || true
  cp ~/Library/Logs/DiagnosticReports/Matelink* check/ 2>/dev/null || true
  sudo cp /Library/Logs/DiagnosticReports/Matelink* check/ 2>/dev/null || true
  sudo chown -R "$USER" check
}
trap save_logs EXIT

sudo installer -pkg "$pkg" -target / -verboseR
codesign --verify --deep --strict --verbose=2 "$app"
for tool in Matelink Matelink-service openvpn amneziawg-go; do
  lipo "$app/Contents/MacOS/$tool" -verify_arch arm64 x86_64
done
"$app/Contents/MacOS/openvpn" --version > check/openvpn.txt || true
grep "^OpenVPN 2" check/openvpn.txt
find "$app" -type f -size +1M -exec ls -l {} + | sort -k5 -nr > check/files.txt
du -sh "$app"

sleep 5
pgrep -x Matelink-service
sleep 10
pgrep -x Matelink
test "$(ps -o user= -p "$(pgrep -x Matelink)")" = "$USER"
open -a "$app"
sleep 10
pgrep -x Matelink
screencapture -x check/start.png
open 'matelink://add?url=https%3A%2F%2Fpanel.example.com%2Fsub%2Fabcdefgh12345678'
sleep 5
pgrep -x Matelink
screencapture -x check/link.png
save_logs
trap - EXIT

sudo bash data/macos/post_uninstall.sh
sleep 3
if pgrep -x "Matelink|Matelink-service"; then exit 1; fi
test ! -e "$app"
test ! -e /Library/LaunchDaemons/Matelink.plist
