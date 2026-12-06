#!/usr/bin/env bash
# Prüft ein fertig gebautes AppImage: Aufbau, Version und ob die App wirklich startet.
# Aufruf: tests/smoke-test.sh dist/Lakuen-Claude-x86_64.AppImage
set -euo pipefail

APPIMAGE_FILE=$(readlink -f "$1")
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export APPIMAGE_EXTRACT_AND_RUN=1   # CI hat kein FUSE
fail() { echo "::error::$*"; exit 1; }

echo '--> Version'
ver=$("$APPIMAGE_FILE" --version)
echo "    $ver"
[[ $ver =~ ^Lakuen\ Claude\ v[0-9A-Za-z.+~-]+-r[0-9]+$ ]] || fail "Unerwartete Version: $ver"

echo '--> Aufbau'
(cd "$T" && "$APPIMAGE_FILE" --appimage-extract >/dev/null)
R="$T/squashfs-root"
for f in AppRun lakuen-release lakuen-wmclass lakuen-claude.desktop lakuen-claude.png \
	usr/lib/claude-desktop/claude-desktop usr/lib/claude-desktop/resources/app.asar; do
	[[ -e $R/$f ]] || fail "fehlt im AppImage: $f"
done
cmp -s "$R/AppRun" "$(dirname "$0")/../AppRun" || fail 'AppRun im Image weicht vom Repo ab'
[[ -z $(find "$R" -perm -4000) ]] || fail 'SUID-Datei im Image'
echo '    ok'

echo '--> Startet die App? (25 s unter virtuellem Bildschirm)'
mkdir -p "$T/home"
set +e
HOME="$T/home" LAKUEN_NO_UPDATE=1 timeout 25 \
	xvfb-run -a -s '-screen 0 1280x800x24' "$APPIMAGE_FILE" >"$T/app.log" 2>&1
rc=$?
set -e
echo "    Exit-Code: $rc (124 = lief bis zum Timeout = gut)"
if [[ $rc -ne 124 ]]; then
	tail -n 40 "$T/app.log" | sed 's/^/    /'
	fail "App hat sich nach weniger als 25 s beendet (Exit $rc). Log: $(tail -n 5 "$T/app.log" | tr '\n' ' ')"
fi
[[ -f $T/home/.local/share/applications/lakuen-claude.desktop ]] || fail 'Startmenü-Eintrag wurde nicht angelegt'
echo '    ok'
echo 'Smoke-Test bestanden.'
