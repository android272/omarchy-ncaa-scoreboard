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
    Field.qml FieldBall.qml KickerMark.qml Football.qml LogoBadge.qml ScheduleRow.qml ScheduleView.qml RankingRow.qml RankingsView.qml ViewTabs.qml DrawerChevron.qml GameDrawer.qml BarWidget.qml
else
  echo "qmllint was not found; skipped"
fi

stage=$(mktemp -d "${TMPDIR:-/tmp}/ncaa-scoreboard-qml.XXXXXX")
cleanup() { rm -rf "$stage"; }
trap cleanup EXIT
cp -a . "$stage/repo"
cp -a tests/qml/stubs "$stage/imports"
cp tests/qml/NormalizeSmoke.qml "$stage/repo/shell.qml"
cp tests/qml/FieldSmoke.qml "$stage/repo/field-shell.qml"
cp tests/qml/ScheduleSmoke.qml "$stage/repo/schedule-shell.qml"
cp tests/qml/TabsSmoke.qml "$stage/repo/tabs-shell.qml"
cp tests/qml/RankingsSmoke.qml "$stage/repo/rankings-shell.qml"
cp tests/qml/DrawerSmoke.qml "$stage/repo/drawer-shell.qml"
sed -i -e 's#import "../../#import "./#g' "$stage/repo/shell.qml"

run_smoke() {
  local config="$1"
  local log="$2"
  shift 2
  if ! timeout 30s env -u DISPLAY -u WAYLAND_DISPLAY \
    QT_QPA_PLATFORM=minimal \
    QT_QUICK_BACKEND=software \
    QT_QPA_PLATFORMTHEME= \
    "$@" \
    qs --no-color -p "$config" >"$log" 2>&1; then
    sed -n '1,200p' "$log" >&2
    echo "quickshell smoke failed: $config" >&2
    exit 1
  fi
  if grep -E -q "Cannot assign|Failed to load|is not a type" "$log"; then
    sed -n '1,200p' "$log" >&2
    echo "quickshell smoke reported an error: $config" >&2
    exit 1
  fi
}

log="$stage/smoke.log"
run_smoke "$stage/repo/shell.qml" "$log"
if ! grep -Fq "NormalizeSmoke: OK" "$log"; then
  sed -n '1,200p' "$log" >&2
  echo "quickshell smoke did not pass" >&2
  exit 1
fi
echo "quickshell: NormalizeSmoke OK"

field_log="$stage/field-smoke.log"
run_smoke "$stage/repo/field-shell.qml" "$field_log" QML_IMPORT_PATH="$stage/imports"
if ! grep -Fq "FieldSmoke: OK" "$field_log"; then
  sed -n '1,200p' "$field_log" >&2
  echo "quickshell field smoke did not pass" >&2
  exit 1
fi
echo "quickshell: FieldSmoke OK"

schedule_log="$stage/schedule-smoke.log"
run_smoke "$stage/repo/schedule-shell.qml" "$schedule_log" QML_IMPORT_PATH="$stage/imports"
if ! grep -Fq "ScheduleSmoke: OK" "$schedule_log"; then
  sed -n '1,200p' "$schedule_log" >&2
  echo "quickshell schedule smoke did not pass" >&2
  exit 1
fi
echo "quickshell: ScheduleSmoke OK"

tabs_log="$stage/tabs-smoke.log"
run_smoke "$stage/repo/tabs-shell.qml" "$tabs_log" QML_IMPORT_PATH="$stage/imports"
if ! grep -Fq "TabsSmoke: OK" "$tabs_log"; then
  sed -n '1,200p' "$tabs_log" >&2
  echo "quickshell tabs smoke did not pass" >&2
  exit 1
fi
echo "quickshell: TabsSmoke OK"

rankings_log="$stage/rankings-smoke.log"
run_smoke "$stage/repo/rankings-shell.qml" "$rankings_log" QML_IMPORT_PATH="$stage/imports"
if ! grep -Fq "RankingsSmoke: OK" "$rankings_log"; then
  sed -n '1,200p' "$rankings_log" >&2
  echo "quickshell rankings smoke did not pass" >&2
  exit 1
fi
echo "quickshell: RankingsSmoke OK"

drawer_log="$stage/drawer-smoke.log"
run_smoke "$stage/repo/drawer-shell.qml" "$drawer_log" QML_IMPORT_PATH="$stage/imports"
if ! grep -Fq "DrawerSmoke: OK" "$drawer_log"; then
  sed -n '1,200p' "$drawer_log" >&2
  echo "quickshell drawer smoke did not pass" >&2
  exit 1
fi
echo "quickshell: DrawerSmoke OK"
