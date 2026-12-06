#!/usr/bin/env bash
# test.sh – alle Prüfungen mit einem Befehl. Läuft lokal und in GitHub Actions.
#
#   ./test.sh          schnelle Tests: shellcheck + Updater-Tests (ohne Internet)
#   ./test.sh --full   zusätzlich: verifizierter Build aus Anthropics .deb
#                      und Start-Test des fertigen AppImages (braucht xvfb-run, xdotool)
#
# Ein Release entsteht in GitHub nur, wenn ./test.sh --full komplett grün ist.
set -euo pipefail
[[ -n ${GITHUB_ACTIONS:-} ]] && trap 'echo "::error::${BASH_SOURCE[0]##*/} Zeile $LINENO: $BASH_COMMAND"' ERR
cd "$(dirname "$0")"

full=false
[[ ${1:-} == --full ]] && full=true

step() { echo; echo "=== $* ==="; }

step '1/4 Skripte prüfen (shellcheck)'
if command -v shellcheck >/dev/null; then
	shellcheck build.sh AppRun test.sh tests/*.sh
	echo 'ok'
else
	echo 'shellcheck nicht installiert – übersprungen'
	[[ -n ${GITHUB_ACTIONS:-} ]] && { echo '::error::shellcheck fehlt'; exit 1; }
fi

step '2/4 Updater- und Integrationstests'
bash tests/test-updater.sh

if ! $full; then
	echo
	echo 'Schnelle Tests bestanden. Mit --full auch bauen und das AppImage starten.'
	exit 0
fi

step '3/4 Aus offiziellem Anthropic-.deb bauen'
./build.sh dist

step '4/4 Start-Test des AppImages'
bash tests/smoke-test.sh dist/Lakuen-Claude-x86_64.AppImage

echo
echo "Alle Tests bestanden: $(cat dist/release-tag)"
