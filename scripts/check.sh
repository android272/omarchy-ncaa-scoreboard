#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

node --test tests/*.test.js
omarchy plugin validate .

qml_lint="${QMLLINT:-}"
if [[ -z "$qml_lint" ]]; then
  qml_lint="$(command -v qmllint || true)"
fi
if [[ -z "$qml_lint" && -x /usr/lib/qt6/bin/qmllint ]]; then
  qml_lint="/usr/lib/qt6/bin/qmllint"
fi
if [[ -n "$qml_lint" ]]; then
  omarchy_root="${OMARCHY_PATH:-/usr/share/omarchy}"
  "$qml_lint" -W 0 \
    --signal-handler-parameters disable \
    --missing-property disable \
    --unqualified disable \
    --unused-imports warning \
    --block-scope-var-declaration disable \
    -i "$omarchy_root/shell/Commons/qmldir" \
    -i "$omarchy_root/shell/Ui/qmldir" \
    Football.qml BarWidget.qml Panel.qml
else
  echo "qmllint was not found; skipped"
fi

stage=$(mktemp -d "${TMPDIR:-/tmp}/ncaa-scoreboard-qml.XXXXXX")
cleanup() { rm -rf "$stage"; }
trap cleanup EXIT
cp -a . "$stage/repo"
cp tests/qml/NormalizeSmoke.qml "$stage/repo/shell.qml"
sed -i -e 's#import "../../#import "./#g' "$stage/repo/shell.qml"
log="$stage/smoke.log"
if ! timeout 30s env -u DISPLAY -u WAYLAND_DISPLAY \
  QT_QPA_PLATFORM=minimal \
  QT_QUICK_BACKEND=software \
  QT_QPA_PLATFORMTHEME= \
  qs --no-color -p "$stage/repo/shell.qml" >"$log" 2>&1; then
  sed -n '1,200p' "$log" >&2
  echo "quickshell smoke failed" >&2
  exit 1
fi
if ! grep -Fq "NormalizeSmoke: OK" "$log"; then
  sed -n '1,200p' "$log" >&2
  echo "quickshell smoke did not pass" >&2
  exit 1
fi
if grep -E -q "Cannot assign|Failed to load|is not a type" "$log"; then
  sed -n '1,200p' "$log" >&2
  echo "quickshell smoke reported an error" >&2
  exit 1
fi
echo "quickshell: NormalizeSmoke OK"
